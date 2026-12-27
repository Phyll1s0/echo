/* Replay, trim and cancel a sealed echo through the exported game's real UI. */
const { chromium, webkit } = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const controls = file => JSON.parse(fs.readFileSync(`builds/${file}-controls.json`, 'utf8'));
const timeline = controls('timeline');
const game = controls('web');
const address = new URL(process.env.ECHO_URL || 'http://127.0.0.1:8789/');
address.searchParams.set('room', '01');

async function readProgress() {
  const request = r => new Promise((resolve, reject) => {
    r.onsuccess = () => resolve(r.result);
    r.onerror = () => reject(r.error);
  });
  for (const info of await indexedDB.databases()) {
    const db = await request(indexedDB.open(info.name));
    try {
      for (const name of db.objectStoreNames) {
        const store = () => db.transaction(name, 'readonly').objectStore(name);
        const keys = await request(store().getAllKeys());
        const key = keys.find(k => typeof k === 'string' && k.endsWith('/echo/progress.json'));
        if (!key) continue;
        const file = await request(store().get(key));
        return JSON.parse(new TextDecoder().decode(file.contents));
      }
    } finally { db.close(); }
  }
  return null;
}

async function check(browser, kind, mobile) {
  const viewport = mobile ? {width: 390, height: 664} : {width: 1280, height: 820};
  const size = `${viewport.width}x${viewport.height}`;
  const page = await browser.newPage({viewport, hasTouch: mobile, isMobile: mobile});
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => { if (m.text().includes('ERROR:')) errors.push(m.text()); });
  async function ready() {
    await page.waitForFunction(() => !document.querySelector('#status'), null, {timeout: 120000});
    await page.waitForTimeout(1800);
    assert.equal(await page.evaluate(() => echoViewport.touch), mobile);
  }
  async function action(control, key) {
    if (key && (!mobile || !control)) await page.keyboard.press(key);
    else {
      const p = timeline[size][control] || game[size][control];
      assert(p, `Missing ${size} geometry for ${control}`);
      const r = await page.locator('#canvas').boundingBox();
      if (mobile) await page.touchscreen.tap(r.x + p.x, r.y + p.y);
      else await page.mouse.click(r.x + p.x, r.y + p.y);
    }
    await page.waitForTimeout(400);
  }
  async function saved(input) {
    let data;
    for (let i = 0; i < 40; i++) {
      data = await page.evaluate(readProgress);
      if (data?.session?.draft_inputs === input) break;
      await page.waitForTimeout(125);
    }
    assert.equal(data?.session?.draft_inputs, input, `${size} saved draft`);
    assert.equal(data.session.level_id, '01');
    assert.deepEqual(data.campaign_sessions['01'], data.session);
    const mirror = await page.evaluate(() => JSON.parse(localStorage.getItem('echo.progress.v1.01')));
    assert.deepEqual(mirror?.draft, data.session, 'Web mirror matches the saved file');
    return data;
  }
  await page.goto(address.href, {waitUntil: 'domcontentloaded'});
  await ready();
  await action('up', 'ArrowUp');
  await action('up', 'ArrowUp');
  await action('echo', 'Enter');
  await action('right', 'ArrowRight');
  const original = await saved('R');
  assert.deepEqual(original.session.echo_inputs, ['UU']);

  await action('open', 'Space');
  await action('next', 'ArrowRight');
  await action('close');
  assert.deepEqual(await saved('R'), original, 'Preview leaves progress untouched');
  await action('open', 'Space');
  await action('echo1beat1');
  await action('edit');
  await action('confirm');
  const edited = await saved('U');
  assert.deepEqual(edited.session.echo_inputs, []);
  assert.deepEqual(edited.session.edit_origin, original.session, 'Trim keeps the original route');

  await page.reload({waitUntil: 'domcontentloaded'});
  await ready();
  assert.deepEqual((await saved('U')).session, edited.session, 'Reload preserves the edit');
  await action(null, 'Escape');
  await action('cancel');
  assert.deepEqual((await saved('R')).session, original.session, 'Cancel restores the whole route');
  assert.deepEqual(errors, [], 'No engine or browser errors');
  await page.close();
  console.log(`${kind} ${size}: preview, echo trim, reload and cancel verified.`);
}

(async () => {
  const kind = process.env.BROWSER || 'chromium';
  const options = {headless: true};
  if (process.env.BROWSER_EXECUTABLE) options.executablePath = process.env.BROWSER_EXECUTABLE;
  if (process.env.ECHO_PROXY) options.proxy = {server: process.env.ECHO_PROXY};
  const browser = await ({chromium, webkit}[kind]).launch(options);
  try {
    for (const mobile of [true, false]) await check(browser, kind, mobile);
  } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
