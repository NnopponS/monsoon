// One rendered Godot host plus one isolated browser guest using the release bridge.
// Two full renders and the entire market route are tested separately on real browsers.
const {chromium}=require('playwright');
const path=require('node:path');
const fs=require('node:fs');
const base='http://127.0.0.1:8787';
const out=path.join(process.env.RUNNER_TEMP,'evidence');
const local=process.env.CH1_LOCAL_SIGNAL==='1';
const mode=local?'local':'public';
const signal=local?{host:'127.0.0.1',port:19001,path:'/peer',stunPort:19002}:null;
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:process.env.CHROMIUM_PATH,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage','--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows']});
 const proof={public:!local,renderedHost:false,isolatedGuest:false,bothStarted:false,guestSawPhone:false};
 try{
  const hostCtx=await browser.newContext({viewport:{width:640,height:360}});
  const guestCtx=await browser.newContext();
  if(local){
   for(const ctx of [hostCtx,guestCtx])await ctx.addInitScript(s=>{window.__MONSOON_TEST_SIGNAL__=s;},signal);
  }
  await hostCtx.grantPermissions(['clipboard-read','clipboard-write']);
  const host=await hostCtx.newPage(),guest=await guestCtx.newPage();
  const errors=[], origins=new Map([[host,new Set()],[guest,new Set()]]);
  for(const p of [host,guest]){
   p.on('pageerror',e=>errors.push(String(e)));
   p.on('websocket',ws=>origins.get(p).add(new URL(ws.url()).host));
  }
  // Playwright treats a string as a JS expression, so a bare arrow only checks
  // whether a function object is truthy. Poll the evaluated condition instead.
  const uiWait=(expr,timeout=50000)=>host.waitForFunction('!!window.monsoonReadOnly&&('+expr+')',null,{timeout,polling:300});
  const click=async (key,menu=false)=>{
   await host.bringToFront();
   const xy=await host.evaluate(([k,m])=>{
    const d=window.monsoonReadOnly,r=document.querySelector('canvas').getBoundingClientRect();
    const b=m?d.opts.find(o=>o[0].includes(k))?.slice(1):d.online.controls[k];
    return b&&[r.x+b[0]*r.width/d.size[0],r.y+b[1]*r.height/d.size[1]];
   },[key,menu]);if(!xy)throw Error('Missing control '+key);await host.mouse.click(...xy);
  };
  await guest.goto(base+'/qa-peer.html',{waitUntil:'domcontentloaded'});
  await guest.waitForFunction(()=>window.MonsoonPeer?.version===1);
  await guest.evaluate(local=>{
    if(!!window.__MONSOON_TEST_SIGNAL__!==local)throw Error('Unexpected signaling configuration');
    window.qaGuest=window.MonsoonPeer.create();window.qaInbox=[];
    setInterval(()=>{for(let s;s=window.qaGuest.poll();)window.qaInbox.push(JSON.parse(s));},50);
  },local);
  await host.bringToFront();
  await host.goto(base+'/monsoon/?playtest=1',{waitUntil:'domcontentloaded'});
  await uiWait("monsoonReadOnly.page==='cover'&&!!window.MonsoonPeer",100000);
  proof.renderedHost=true;
  await click('ออนไลน์',true);
  await uiWait("!!monsoonReadOnly.online.controls.create");
  await click('nickname');await host.keyboard.type('Ton');await click('create');
  try {
   await uiWait("monsoonReadOnly.online.host&&monsoonReadOnly.online.count===1",36000);
  } catch(e) {
   proof.roomCreation=await host.evaluate(()=>{
    const o=window.monsoonReadOnly?.online;
    return {count:o?.count,host:o?.host,status:o?.status};
   }).catch(()=>null);
   proof.signaling=[...origins.get(host)];
   throw e;
  }
  await click('share');
  const invite=await host.evaluate(()=>navigator.clipboard.readText());const u=new URL(invite);
  const code=await host.evaluate(()=>window.monsoonReadOnly.online.room_code);
  if(u.pathname!=='/monsoon/'||u.search!=='?room='+code)throw Error('Unexpected invite URL');
  await guest.evaluate(code=>{if(!window.qaGuest.send(JSON.stringify({type:'join',code,name:'Fon'})))throw Error('Join was not sent');},code);
  const receive=(expr,ms=25000)=>guest.waitForFunction("(()=>{const errors=window.qaInbox.filter(m=>m.type==='error');if(errors.length)throw Error('Guest: '+errors.at(-1).code);return window.qaInbox.some(m=>("+expr+"));})()",null,{timeout:ms,polling:250});
  await Promise.all([receive("m.type==='welcome'&&m.players.length===2"),uiWait('monsoonReadOnly.online.count===2')]);
  const expected=local?'127.0.0.1:'+signal.port:'0.peerjs.com';
  for(const set of origins.values())if(!set.has(expected))throw Error('Missing '+mode+' signaling in one session');
  proof.isolatedGuest=true;
  await click('start');
  await Promise.all([receive("m.type==='start'"),uiWait("monsoonReadOnly.page==='p00'&&monsoonReadOnly.online.status==='playing'")]);
  proof.bothStarted=true;
  await receive("m.type==='state'&&m.snapshot?.page==='p00'&&m.snapshot?.beat==='package'");
  await click('เปิดซอง',true);
  await Promise.all([receive("m.type==='state'&&m.snapshot?.page==='p00'&&m.snapshot?.beat==='phone'"),uiWait("monsoonReadOnly.opts.some(o=>o[0].includes('รับสาย'))")]);
  proof.guestSawPhone=true;
  await host.screenshot({path:path.join(out,mode+'-host-phone.png'),timeout:5000})
   .catch(e=>console.warn('Optional '+mode+' screenshot: '+e.message.split('\n')[0]));
  if(errors.length)throw Error(errors.join('; '));
  console.log('PASS rendered Godot host with isolated browser guest via '+mode+' signaling',proof);
 }catch(e){proof.error=String(e.message).slice(0,400);throw e;}
 finally{fs.writeFileSync(path.join(out,mode+'-rendered-game.json'),JSON.stringify(proof,null,2)+'\n');await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
