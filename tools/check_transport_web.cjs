/* Exercise exported transport rules through real browser input and saved state.
 * For X06 and X08, tests/test_entrances.gd supplies the replay button positions.
 */
const { chromium, webkit } = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const catalog = JSON.parse(fs.readFileSync('data/levels.json', 'utf8'));
const ids = process.env.ECHO_ROOMS?.split(',').map(id => id.trim());
function selectRooms() {
 if (!ids) return catalog.filter(r => r.chapter === 'Slipstream' || ['30','31','32','33'].includes(r.id));
 const extra = JSON.parse(fs.readFileSync('data/extra.json', 'utf8'));
 const byId = new Map([...catalog, ...extra].map(room => [room.id, room]));
 assert.equal(new Set(ids).size, ids.length, 'Duplicate room selection');
 return ids.map(id => {
  assert(byId.has(id), `Unknown room: ${id}`);
  return byId.get(id);
 });
}
const rooms = selectRooms();
assert(rooms.length, 'Empty room selection');
const geometry = JSON.parse(fs.readFileSync('builds/web-controls.json', 'utf8'))['390x664'];
const keys = {U:'ArrowUp',D:'ArrowDown',L:'ArrowLeft',R:'ArrowRight',seal:'Enter',undo:'z'};
const directions = {U:'up',D:'down',L:'left',R:'right',seal:'echo',undo:'undo'};
const readProgress = async () => {
 const request = r => new Promise((resolve,reject) => {r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(r.error)});
 for (const info of await indexedDB.databases()) {
  const db = await request(indexedDB.open(info.name));
  try {
   for (const name of db.objectStoreNames) {
    const store=db.transaction(name,'readonly').objectStore(name);
    const [keys,values]=await Promise.all([request(store.getAllKeys()),request(store.getAll())]);
    for(let i=0;i<keys.length;i++) if(typeof keys[i]==='string' && keys[i].endsWith('/echo/progress.json'))
     return JSON.parse(new TextDecoder().decode(values[i].contents));
   }
  } finally {db.close()}
 }
 return null;
};
(async()=>{
 const kind=process.env.BROWSER || 'chromium';
 const options={headless:true};
 if(process.env.BROWSER_EXECUTABLE) options.executablePath=process.env.BROWSER_EXECUTABLE;
 if(process.env.ECHO_PROXY) options.proxy={server:process.env.ECHO_PROXY};
 const browser=await ({chromium,webkit}[kind]).launch(options);
 const errors=[];
 try {
  for (const mobile of [true,false]) {
   const context=await browser.newContext(mobile ? {viewport:{width:390,height:664},isMobile:true,hasTouch:true} : {viewport:{width:1280,height:820}});
   const page=await context.newPage();
   page.on('pageerror',e=>errors.push(e.message));
   page.on('console',m=>{if(m.text().includes('ERROR:'))errors.push(m.text())});
   await page.addInitScript({content:`window.readProgress=${readProgress};`});
   for(const room of mobile || ids ? rooms : rooms.slice(-1)) {
    const extra = room.chapter === 'Extra';
    const sessions = extra ? 'extra_sessions' : 'campaign_sessions';
    const completed = extra ? 'extra_completed' : 'completed';
    const address=new URL(process.env.ECHO_URL || 'http://127.0.0.1:8789/');
    address.searchParams.set('room',room.id);
    await page.goto(address.href,{waitUntil:'domcontentloaded'});
    await page.waitForFunction(()=>!document.querySelector('#status'),null,{timeout:120000});
    await page.waitForTimeout(1800);
    assert.equal(await page.evaluate(()=>echoViewport.touch),mobile);
    async function action(command) {
     if(mobile){
      const p=geometry[directions[command]];
      const r=await page.locator('#canvas').boundingBox();
      await page.touchscreen.tap(r.x+p.x,r.y+p.y);
     } else await page.keyboard.press(keys[command]);
     await page.waitForTimeout(430);
    }
    async function savedRoute(draft) {
     await page.waitForFunction(async ({sessions,id,draft,count})=>{
      const plan=(await readProgress())?.[sessions]?.[id];
      return plan?.draft_inputs===draft && plan.echo_inputs.length===count;
     },{sessions,id:room.id,draft,count:room.recordings.length},{timeout:10000,polling:125});
     const data=await page.evaluate(()=>readProgress());
     const plan=data[sessions][room.id];
     assert.equal(plan.level_id,room.id);
     assert.deepEqual(plan.echo_inputs,room.recordings,`${room.id} sealed inputs`);
     assert.deepEqual(plan.echoes.map(path=>path.length),room.recordings.map(tape=>tape.length+1));
     assert.equal(plan.draft_inputs,draft);
     assert.equal(plan.draft.length,draft.length+1);
     if(extra) assert.notEqual(data.session?.level_id,room.id,'Extra leaves campaign resume separate');
     else assert.deepEqual(data.session,plan,'Campaign resume points to this draft');
     return plan;
    }
    for (const tape of room.recordings) {
     for(const letter of tape) await action(letter);
     await action('seal');
    }
    const sealed=await savedRoute('');
    const first=room.final[0];
    await action(first);
    const before=await savedRoute(first);
    await action('undo');
    assert.deepEqual(await savedRoute(''),sealed,'Undo restores the sealed routes');
    await action(first);
    assert.deepEqual(await savedRoute(first),before,'Repeating a move restores its exact landing');
    await page.reload({waitUntil:'domcontentloaded'});
    await page.waitForFunction(()=>!document.querySelector('#status'),null,{timeout:120000});
    await page.waitForTimeout(1800);
    assert.deepEqual(await savedRoute(first),before,'Reload retains inputs, echoes and landing positions');
    for(const letter of room.final.slice(1)) await action(letter);
    await page.waitForFunction(async ({completed,id})=>(await readProgress())?.[completed]?.[id]!=null,{completed,id:room.id},{timeout:10000,polling:125});
    const progress=await page.evaluate(()=>readProgress());
    assert.deepEqual(progress[completed][room.id],{echoes:room.recordings.length,beats:room.final.length});
    assert.equal(progress[sessions][room.id],undefined,'Completion clears the saved draft');
    assert.equal(progress[extra ? 'completed' : 'extra_completed'][room.id],undefined,'Completion stays in its own catalog');
    await page.screenshot({path:`builds/transport-${kind}-${mobile?'phone':'desktop'}-${room.id}.png`,scale:'css'});
    console.log(`${kind} ${mobile?'touch':'keyboard'}: ${room.id} ${room.title} completed, undo and reload verified.`);
    if(room.alternate) {
     assert.deepEqual(progress.entrances[room.id],[room.entrance]);
     const buttons=JSON.parse(fs.readFileSync('builds/entrance-controls.json','utf8'));
     const p=buttons[mobile?'en-390':'en-1280'][room.id];
     const r=await page.locator('#canvas').boundingBox();
     if(mobile) await page.touchscreen.tap(r.x+p.x,r.y+p.y);
     else await page.mouse.click(r.x+p.x,r.y+p.y);
     // A click is dispatched before Godot handles the new frame. Wait for
     // the room to reopen before sending the first key, including on WebKit.
     const waitForStart=()=>page.waitForFunction(id=>{
      const {draft}=JSON.parse(localStorage.getItem('echo.progress.v1.'+id));
      return draft?.draft_inputs==='' && draft?.echo_inputs.length===0;
     },room.id,{timeout:10000,polling:75});
     await waitForStart();
     for(const tape of room.alternate.recordings) {
      for(const letter of tape) await action(letter);
      await action('seal');
     }
     const attempt=await page.evaluate(id=>JSON.parse(localStorage.getItem('echo.progress.v1.'+id)),room.id);
     assert.deepEqual(attempt.draft.echo_inputs,room.alternate.recordings,'Every recording was played exactly');
     for(const letter of room.alternate.final) await action(letter);
     await page.waitForFunction(async id=>(await readProgress())?.entrances[id]?.length===2,room.id,{timeout:10000,polling:125});
     const seen=[room.entrance,room.alternate.entrance].sort();
     const mirror=await page.evaluate(id=>JSON.parse(localStorage.getItem('echo.progress.v1.'+id)),room.id);
     assert.deepEqual(mirror.entrances.sort(),seen,'Both approaches are in the per-room mirror');
     assert.equal(mirror.draft,null);
     await page.reload({waitUntil:'domcontentloaded'});
     await page.waitForFunction(()=>!document.querySelector('#status'),null,{timeout:120000});
     await waitForStart();
     await page.waitForFunction(async id=>(await readProgress())?.extra_sessions[id]?.draft_inputs==='',room.id,{timeout:10000,polling:125});
     const restored=await page.evaluate(()=>readProgress());
     assert.deepEqual(restored.entrances[room.id].sort(),seen,'Both entrances survive a reload');
     assert.deepEqual(restored[completed][room.id],progress[completed][room.id],'Replay does not add another win');
     console.log(`${kind} ${room.id} both entrances saved after reload.`);
    }
   }
   await context.close();
  }
  assert.deepEqual(errors,[],'No engine or browser errors');
 } finally {await browser.close()}
})().catch(error=>{console.error(error);process.exitCode=1});
