/* Run with Playwright installed (or NODE_PATH pointing at its package directory).
 * Generate builds/web-controls.json with tests/test_mobile.gd before this check.
 */
const {chromium, webkit}=require('playwright');
const fs=require('node:fs');
const assert=require('node:assert/strict');
const geometry=JSON.parse(fs.readFileSync('builds/web-controls.json','utf8'));
const readProgress=async()=>{
 const request=r=>new Promise((resolve,reject)=>{r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(r.error)});
 for(const info of await indexedDB.databases()){
  const db=await request(indexedDB.open(info.name));
  try{
   for(const name of db.objectStoreNames){
    const store=db.transaction(name,'readonly').objectStore(name);
    const [keys,values]=await Promise.all([request(store.getAllKeys()),request(store.getAll())]);
    for(let i=0;i<keys.length;i++) if(typeof keys[i]==='string' && keys[i].endsWith('/echo/progress.json'))
     return JSON.parse(new TextDecoder().decode(values[i].contents));
   }
  }finally{db.close()}
 }
 return null;
};
(async()=>{
const kind=process.env.BROWSER||'chromium';
const url=process.env.ECHO_URL||'http://127.0.0.1:8789/';
const options={headless:true};
if(kind==='chromium')options.args=['--autoplay-policy=user-gesture-required'];
if(process.env.BROWSER_EXECUTABLE)options.executablePath=process.env.BROWSER_EXECUTABLE;
const browser=await ({chromium,webkit}[kind]).launch(options);
const errors=[];
function observe(page){
 page.on('pageerror',error=>errors.push(error.message));
 page.on('console',message=>{if(message.text().includes('ERROR:'))errors.push(message.text())});
 page.on('dialog',async dialog=>{errors.push(dialog.message());await dialog.dismiss()});
}
async function ready(page){await page.waitForFunction(()=>!document.querySelector('#status'),null,{timeout:120000});await page.waitForTimeout(700);await page.evaluate(`window.readProgress=${readProgress}`)}
async function saved(page,test){await page.waitForFunction(test,null,{timeout:10000,polling:125});}
async function checkShell(){
 // Before Godot boots the shell can only consult browser and saved preferences.
 for(const [locale,language,code] of [['zh-CN',null,'zh-CN'],['en-US','zh_CN','zh-CN'],['zh-CN','en','en']]){
  const failure=await browser.newPage({locale});
  if(language)await failure.addInitScript(value=>localStorage.setItem('echo.progress.v1.language',JSON.stringify(value)),language);
  await failure.route('**/index.js*',route=>route.abort());
  await failure.goto(url);
  assert.equal(await failure.locator('html').getAttribute('lang'),code);
  assert.equal(await failure.locator('#retry').isVisible(),true);
  assert.equal(await failure.locator('#retry').textContent(),code==='en'?'Retry':'重试');
  assert.match(await failure.locator('#status-notice').textContent(),code==='en'?/connection/:/网络/);
  await failure.close();
 }
}
const page=await browser.newPage({viewport:{width:390,height:664},deviceScaleFactor:3,isMobile:true,hasTouch:true});observe(page);
let size='390x664';
async function tap(name){const p=geometry[size][name];assert.ok(p,name);const r=await page.locator('#canvas').boundingBox();await page.touchscreen.tap(r.x+p.x,r.y+p.y);await page.waitForTimeout(180)}
try{
 await page.goto(url,{waitUntil:'domcontentloaded'});
 await page.screenshot({path:`builds/web-${kind}-loading.png`,scale:'css'});
 await ready(page);
 assert.deepEqual(await page.evaluate(()=>[echoViewport.touch,canvas.width,canvas.height]),[true,585,996]);
 await page.screenshot({path:`builds/web-${kind}-home.png`,scale:'css'});
 await tap('start');await page.waitForTimeout(1700);
 await page.screenshot({path:`builds/web-${kind}-phone.png`,scale:'css'});
 const beforeGuide=await page.evaluate(()=>readProgress());
 await tap('guide');await page.waitForTimeout(4400);
 await page.screenshot({path:`builds/web-${kind}-guide.png`,scale:'css'});
 await page.keyboard.press('r');
 assert.deepEqual(await page.evaluate(()=>readProgress()),beforeGuide);
 await tap('guide_close');
 // Holding a direction must never repeat; arbitrary browser finger IDs work.
 if(kind==='chromium'){
  const cdp=await page.context().newCDPSession(page); const p=geometry[size].up;
  await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{...p,id:47}]});
  await page.waitForTimeout(900);
  await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
 }else await tap('up');
 await saved(page,async()=> (await readProgress())?.session?.draft?.length===2);
 await tap('up');
 await saved(page,async()=> (await readProgress())?.session?.draft?.length===3);
 await tap('echo');
 await saved(page,async()=> (await readProgress())?.session?.echoes?.length===1);
 await tap('right');await tap('right');
 await saved(page,async()=> (await readProgress())?.session?.draft?.length===3);
 // Reflow while the echo is opening a gate; preserve the exact round.
 const before=await page.evaluate(()=>readProgress());
 await tap('back');
 await tap('chapters');
 await tap('extra');
 await tap('X04');
 await page.waitForTimeout(1700);
 await page.screenshot({path:`builds/web-${kind}-extra.png`,scale:'css'});
 const finale = JSON.parse(fs.readFileSync('data/extra.json', 'utf8')).find(room => room.id === 'X04');
 const arrows = {U: 'up', D: 'down', L: 'left', R: 'right'};
 for (const tape of finale.recordings) {
  for (const direction of tape) await tap(arrows[direction]);
  await tap('echo');
 }
 for (const direction of finale.final) await tap(arrows[direction]);
 await saved(page, async () => (await readProgress())?.extra_completed?.X04?.echoes === 2);
 const afterExtra = await page.evaluate(() => readProgress());
 assert.deepEqual(afterExtra.session, before.session);
 assert.deepEqual(afterExtra.completed, before.completed);
 // A shared room link should land on the challenge and preserve the campaign.
 const sharedRoom = new URL(url);
 sharedRoom.searchParams.set('room', 'X04');
 await page.goto(sharedRoom.href);
 await ready(page);
 await saved(page, async () => (await readProgress())?.extra_sessions?.X04?.level_id === 'X04');
 await page.waitForTimeout(1500);
 await page.screenshot({path:`builds/web-${kind}-switchyard.png`,scale:'css'});
 const north = JSON.parse(fs.readFileSync('tests/switchyard_routes.json', 'utf8'))[0];
 for (const tape of north.recordings) {
  for (const direction of tape) await tap(arrows[direction]);
  await tap('echo');
 }
 for (const direction of north.final) await tap(arrows[direction]);
 await saved(page, async () => (await readProgress())?.extra_completed?.X04?.echoes === 2);
 const afterSwitchyard = await page.evaluate(() => readProgress());
 assert.deepEqual(afterSwitchyard.session, before.session);
 assert.deepEqual(afterSwitchyard.completed, before.completed);
 // The harder challenge must replay all three causal recordings on the Web export.
 const paradoxLink=new URL(url);paradoxLink.searchParams.set('room','X05');
 await page.goto(paradoxLink.href);await ready(page);await page.waitForTimeout(1700);
 const paradox=JSON.parse(fs.readFileSync('data/extra.json','utf8')).find(room=>room.id==='X05');
 for(const tape of paradox.recordings){for(const direction of tape)await tap(arrows[direction]);await tap('echo')}
 for(const direction of paradox.final)await tap(arrows[direction]);
 await saved(page,async()=> (await readProgress())?.extra_completed?.X05?.echoes===3);
 const afterParadox=await page.evaluate(()=>readProgress());
 assert.deepEqual(afterParadox.session,before.session);assert.deepEqual(afterParadox.completed,before.completed);
 await page.goto(url);
 await ready(page);
 await tap('start');
 await page.waitForTimeout(1700);
 await page.setViewportSize({width:844,height:390});size='844x390';await page.waitForTimeout(800);
 assert.deepEqual((await page.evaluate(()=>readProgress())).session,before.session);
 await page.screenshot({path:`builds/web-${kind}-landscape.png`,scale:'css'});
 await tap('undo');await tap('right');await tap('right');await tap('right');
 await saved(page,async()=> (await readProgress())?.completed?.['01']?.beats===4);
 await page.screenshot({path:`builds/web-${kind}-complete.png`,scale:'css'});
 await page.reload();await ready(page);
 assert.equal((await page.evaluate(()=>readProgress())).completed['01'].beats,4);
 // A refresh resumes the room URL. Navigate home before opening preferences.
 await page.goto(url);await ready(page);
 await page.setViewportSize({width:390,height:664});size='390x664';await page.waitForTimeout(800);
 await tap('settings');await page.waitForTimeout(500);
 await tap('chinese');await saved(page,async()=> (await readProgress())?.language==='zh_CN');
 await page.screenshot({path:`builds/web-${kind}-chinese.png`,scale:'css'});
 await page.setViewportSize({width:320,height:568});size='320x568';await page.waitForTimeout(700);
 await page.screenshot({path:`builds/web-${kind}-small-settings.png`,scale:'css'});
 await tap('settings_back');await tap('start');await page.waitForTimeout(1800);
 await page.screenshot({path:`builds/web-${kind}-small.png`,scale:'css'});
 // CSS safe-area offsets affect rendering and input coordinates together.
 await page.setViewportSize({width:844,height:300});size='844x300';await page.waitForTimeout(700);
 await page.screenshot({path:`builds/web-${kind}-short.png`,scale:'css'});
 await page.evaluate(()=>{document.getElementById('game').style.inset='0 47px 21px'});await page.waitForTimeout(700);
 assert.deepEqual(await page.evaluate(()=>[echoViewport.width,echoViewport.height,canvas.width,canvas.height]),[750,279,1125,418]);
 await page.screenshot({path:`builds/web-${kind}-safe-area.png`,scale:'css'});
 await page.evaluate(()=>{document.getElementById('game').style.inset=''});await page.waitForTimeout(700);
 await page.reload();await ready(page);
 assert.equal((await page.evaluate(()=>readProgress())).language,'zh_CN');
 // Share the new chapter finale directly and solve it through touch controls.
 await page.setViewportSize({width:390,height:664});size='390x664';
 const carnival = new URL(url);carnival.searchParams.set('room','21');
 await page.goto(carnival.href);await ready(page);await page.waitForTimeout(1700);
 await page.screenshot({path:`builds/web-${kind}-wonderland.png`,scale:'css'});
 const ride=JSON.parse(fs.readFileSync('data/levels.json','utf8')).find(room=>room.id==='21');
 for(const tape of ride.recordings){for(const direction of tape)await tap(arrows[direction]);await tap('echo')}
 for(const direction of ride.final)await tap(arrows[direction]);
 await saved(page,async()=> (await readProgress())?.completed?.['21']?.echoes===2);
 // Lava, meetings, remote doors and empty plates must work through real touch input.
 const catalog=JSON.parse(fs.readFileSync('data/levels.json','utf8'));
 for(const room of catalog.filter(room=>room.chapter==='Inferno')){
  const address=new URL(url);address.searchParams.set('room',room.id);
  await page.goto(address.href);await ready(page);await page.waitForTimeout(1700);
  await page.screenshot({path:`builds/web-${kind}-inferno-${room.id}.png`,scale:'css'});
  for(const tape of room.recordings){for(const direction of tape)await tap(arrows[direction]);await tap('echo')}
  for(const direction of room.final)await tap(arrows[direction]);
  await page.waitForFunction(async id=>(await readProgress())?.completed?.[id]!=null,room.id,{timeout:10000,polling:125});
  const progress=await page.evaluate(()=>readProgress());
  assert.equal(progress.completed[room.id]?.echoes,room.max_echoes);
 }

 // With motion disabled the result opens on touch-down, before touch-up.
 // Repeating the last move after Undo must not take two taps.
 await page.evaluate(()=>localStorage.setItem('echo.progress.v1.motion','false'));
 const firstRoom=new URL(url);firstRoom.searchParams.set('room','01');
 await page.goto(firstRoom.href);await ready(page);
 for(const direction of ['up','up','echo','right','right','right','right'])await tap(direction);
 const wonAgain=()=>saved(page,()=>{
  const record=JSON.parse(localStorage.getItem('echo.progress.v1.01'));
  return record?.done?.beats===4 && record.draft===null;
 });
 await wonAgain();
 await page.keyboard.press('Backspace');
 await saved(page,()=>JSON.parse(localStorage.getItem('echo.progress.v1.01'))?.draft?.draft_inputs==='RRR');
 await tap('right');await wonAgain();
 // Renderer recovery keeps both the shared room and the actual save.
 const lastRoom=new URL(page.url()).searchParams.get('room');
 const previousWins=(await page.evaluate(readProgress)).completed;
 const loseGraphics=()=>document.getElementById('canvas').dispatchEvent(new Event('webglcontextlost',{cancelable:true}));
 await page.evaluate(loseGraphics);
 assert.equal(await page.locator('#retry').textContent(),'降低画质并重新加载');
 await page.locator('#retry').click();
 await page.waitForURL(address=>address.searchParams.get('render')==='compat');
 await ready(page);
 assert.equal(new URL(page.url()).searchParams.get('room'),lastRoom);
 assert.deepEqual((await page.evaluate(readProgress)).completed,previousWins);
 assert.equal(await page.evaluate(()=>canvas.width),390);
 await page.evaluate(loseGraphics);
 assert.equal(await page.locator('#retry').textContent(),'重新加载');
 await page.close();
 // Separate browser profile, real desktop input, no pad, and same puzzle rules.
 const desktop=await browser.newPage({viewport:{width:1280,height:820},deviceScaleFactor:1});observe(desktop);
 await desktop.goto(url);await ready(desktop);
 assert.equal(await desktop.evaluate(()=>echoViewport.touch),false);
 await desktop.mouse.click(geometry['1280x820'].start.x,geometry['1280x820'].start.y);
 await desktop.waitForTimeout(1700);
 await desktop.screenshot({path:`builds/web-${kind}-desktop.png`,scale:'css'});
 for(const key of ['ArrowUp','ArrowUp','Enter','ArrowRight','ArrowRight','ArrowRight','ArrowRight']){
  await desktop.keyboard.press(key);await desktop.waitForTimeout(150);
 }
 await saved(desktop,async()=> (await readProgress())?.completed?.['01']?.beats===4);
 const old=new URL(url);old.searchParams.set('number','22');
 await desktop.goto(old.href);await ready(desktop);
 assert.equal(new URL(desktop.url()).searchParams.get('room'),'19','Old numbered link still opens Understudy');
 assert.equal(new URL(desktop.url()).searchParams.has('number'),false);
 await desktop.close();
 await checkShell();
 assert.deepEqual(errors,[]);
 console.log(`${kind}: phone/desktop input, Extra, Wonderland and Inferno completion, campaign resume, undo, rotation, safe areas, Chinese, persistent progress, loader recovery passed.`);
}finally{await browser.close()}
})().catch(error=>{console.error(error);process.exitCode=1});
