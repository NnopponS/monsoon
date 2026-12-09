/* Actual Godot Pages build. No game/transport methods are invoked by the driver.
 * A loopback fixture substitutes only PeerJS discovery and STUN URLs. */
const fs=require('node:fs'),http=require('node:http'),dgram=require('node:dgram'),path=require('node:path')
const assert=require('node:assert/strict')
const express=require('express'),{ExpressPeerServer}=require('peer'),{chromium}=require('playwright')
const root=path.resolve(process.argv[2]||'build/web')
const output=path.resolve(process.env.EVIDENCE_DIR||'build/evidence')
const project=(()=>{const raw=process.env.GAME_SUBPATH||'/monsoon/';return (raw.startsWith('/')?raw:'/'+raw)+(raw.endsWith('/')?'':'/')})(),peerPath='/signal'
const width=Number(process.env.COOP_BROWSER_WIDTH||832),height=Math.round(width*9/16)
const listen=(srv,method='listen')=>new Promise((resolve,reject)=>{srv.once('error',reject);srv[method](0,'127.0.0.1',resolve)})
const snapshot=p=>p.evaluate(()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null'))
function wait(p,predicate,arg=null,timeout=125000){return p.waitForFunction(predicate,arg,{polling:180,timeout})}
async function choose(p,key){
 await wait(p,k=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.[k]?.length===2,key)
 let [x,y]=(await snapshot(p))[key]
 const b=await p.locator('canvas').boundingBox()
 const f=Math.min(b.width/1280,b.height/720)
 await p.bringToFront()
 await p.mouse.click(b.x+(b.width-f*1280)/2+x*f,b.y+(b.height-f*720)/2+y*f)
}
async function scene(p,names){
 await wait(p,n=>n.includes(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen),names)
}
async function remoteReady(p,id){
 await wait(p,v=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.remote_poses?.some(r=>r[0]===v),id)
 return (await snapshot(p)).remote_poses.find(r=>r[0]===id)
}
function deadline(promise,ms,label){
 let guard
 return Promise.race([promise,new Promise((_,reject)=>{guard=setTimeout(()=>reject(Error(label+' timed out after '+ms+' ms')),ms)})]).finally(()=>clearTimeout(guard))
}
async function capture(p,ctx,name){
 await p.bringToFront()
 const cdp=await ctx.newCDPSession(p)
 try{
  const {data}=await deadline(cdp.send('Page.captureScreenshot',{format:'png',fromSurface:true,captureBeyondViewport:false}),25000,name)
  const bytes=Buffer.from(data,'base64');assert(bytes.length>3000)
  fs.writeFileSync(path.join(output,name),bytes);console.log('Captured '+name)
 }finally{await deadline(cdp.detach(),1500,'screenshot CDP detach').catch(()=>{})}
}
async function run(){
 fs.mkdirSync(output,{recursive:true})
 for(const n of ['index.html','index.wasm','net/peerjs.min.js','net/room.js'])assert(fs.statSync(path.join(root,n)).size>0,n)
 const udp=dgram.createSocket('udp4')
 // Terminate only standards-shaped loopback STUN binding probes. No data relay.
 udp.on('message',(b,r)=>{
  if(r.address!=='127.0.0.1'||b.length<20||b.readUInt16BE(0)!==1||b.readUInt32BE(4)!==0x2112a442)return
  const out=Buffer.alloc(32);out.writeUInt16BE(0x101);out.writeUInt16BE(12,2);b.copy(out,4,4,20)
  out.writeUInt16BE(0x20,20);out.writeUInt16BE(8,22);out[25]=1
  out.writeUInt16BE(r.port^0x2112,26);out.writeUInt32BE((0x7f000001^0x2112a442)>>>0,28)
  udp.send(out,r.port,r.address)
 })
 await listen(udp,'bind')
 const app=express(),srv=http.createServer(app)
 app.use(peerPath,ExpressPeerServer(srv,{path:'/'}))
 app.use(project,express.static(root,{index:'index.html',dotfiles:'deny',cacheControl:false}))
 await listen(srv)
 const origin='http://127.0.0.1:'+srv.address().port, base=origin+project
 const ice='stun:127.0.0.1:'+udp.address().port
 // Intercept only the vendored dependency inside disposable test browser contexts.
 // No debug URL option, localhost redirect or stub is written to the release.
 const rewrite=fs.readFileSync(path.join(root,'net/peerjs.min.js'),'utf8')+`
 ;(()=>{const Original=window.Peer;
 window.Peer=class LocalDiscoveryPeer extends Original {
 constructor(id,options){super(id,{...options,host:'127.0.0.1',port:Number(location.port),path:${JSON.stringify(peerPath)},secure:false,config:{iceServers:[{urls:${JSON.stringify(ice)}}]}});window.__coopFixturePeer=this;
 const log=window.__coopFixtureEvents=window.__coopFixtureEvents||[];
 const say=(k,d)=>{const item={k,d,ms:Math.round(performance.now())};log.push(item);console.debug('fixture '+JSON.stringify(item))};
 this.on('open',()=>say('open',null)); this.on('error',e=>say('peer-error',{type:e?.type,message:e?.message})); this.on('disconnected',()=>say('disconnected',null));
 const observe=c=>{c.on('open',()=>say('rtc-open',null));c.on('error',e=>say('rtc-error',e?.message));c.on('close',()=>say('rtc-close',null));if(c.peerConnection)c.peerConnection.addEventListener('iceconnectionstatechange',()=>say('ice',c.peerConnection.iceConnectionState));};
 const connect=this.connect.bind(this);this.connect=(id,opts)=>{const c=connect(id,opts);if(c)observe(c);return c;};this.on('connection',observe);}
 };})();`
 const browsers=[],tabs=[],errors=[],signals=[],frameTypes=[]
 const chromiumArgs=['--no-sandbox','--disable-dev-shm-usage','--use-angle=swiftshader','--enable-unsafe-swiftshader','--allow-loopback-in-peer-connection','--disable-features=WebRtcHideLocalIpsWithMdns','--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows']
 async function openBrowser(){const b=await chromium.launch({headless:true,args:chromiumArgs});browsers.push(b);return b}
 try{
  const primary=await openBrowser()
  async function tab(name,url){
   const browser=name==='guest'&&process.env.COOP_SPLIT_BROWSER!=='0'?await openBrowser():primary
   const ctx=await browser.newContext({viewport:{width,height}})
   await ctx.route(base+'net/peerjs.min.js',r=>r.fulfill({status:200,contentType:'text/javascript',body:rewrite}))
   const p=await ctx.newPage();tabs.push([name,p,ctx])
   const focus=await ctx.newCDPSession(p)
   await focus.send('Emulation.setFocusEmulationEnabled',{enabled:true})
   p.on('pageerror',e=>errors.push(name+': '+e.message))
   p.on('console',m=>{const msg=m.text();if(/SCRIPT ERROR|Parse Error|Invalid call|Aborted\(|RuntimeError|out of memory|ERROR:/.test(msg))errors.push(name+': '+msg);if(process.env.BROWSER_LOG)console.log(name,m.type(),msg.slice(0,250))})
   p.on('websocket',socket=>{
    signals.push({name,url:socket.url()})
    function frame(dir,value){
     try{
      const envelope=JSON.parse(String(value.payload))
      if(!/^(OPEN|OFFER|ANSWER|CANDIDATE|ERROR|LEAVE|EXPIRE|HEARTBEAT|ID-TAKEN)$/.test(envelope.type))return
      const item={name,dir,type:envelope.type};frameTypes.push(item)
      if(process.env.BROWSER_LOG)console.log('Peer signaling frame',item)
     }catch{}
    }
    socket.on('framesent',v=>frame('sent',v))
    socket.on('framereceived',v=>frame('received',v))
   })
   await p.goto(url,{waitUntil:'domcontentloaded'});await scene(p,['title']);return [p,ctx]
  }
  const [host,hc]=await tab('host',base+'?playtest=1')
  await wait(host,()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.boot_fraction>=1)
  await choose(host,'coop_menu_center');await scene(host,['coop'])
  await choose(host,'coop_host_center')
  await wait(host,()=>{const q=JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null');return q?.party_status==='hosting'&&q.room_code.length===6})
  const room=(await snapshot(host)).room_code
  assert.match(room,/^[A-HJ-NP-Z2-9]{6}$/)
  const share=await host.evaluate(()=>window.MonsoonRoom.inviteLink()) // read only
  assert.equal(share,base+'?room='+room,'clean share URL from the vendored production transport')
  await scene(host,['cinematic','play'])
  if((await snapshot(host)).screen==='cinematic'){
   await host.bringToFront();await host.keyboard.press('Space');await scene(host,['play'])
  }
  console.log('Godot host started through UI; real signal opened')
  const [guest,gc]=await tab('guest',share+'&playtest=1')
  console.log('Guest title booted on invite')
  await wait(guest,()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.boot_fraction>=1)
  await choose(guest,'coop_menu_center');await scene(guest,['coop']);console.log('Guest Field Radio opened')
  // The invite query populates the normal UI field. The enabled Join button
  // and a successful connection verify prefill, without evaluating game actions.
  await choose(guest,'coop_join_center');console.log('Guest Join clicked')
  await wait(guest,()=>{const q=JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null');return (q?.party_status==='connected'&&q.screen==='play')||q?.party_status==='error'})
  assert.equal((await snapshot(guest)).party_status,'connected','guest must connect and enter field')
  assert.equal((await snapshot(guest)).room_code,room)
  await remoteReady(guest,'host')
  await host.bringToFront()
  const beforeRemote=await remoteReady(host,'p1'), start=await snapshot(guest)
  const rtc=await guest.evaluate(async()=>{
   const lines=Object.values(window.__coopFixturePeer.connections).flat()
   const c=lines.find(x=>x.dataChannel?.readyState==='open')
   if(!c)return null
   const stats=Array.from((await c.peerConnection.getStats()).values())
   const candidate=stats.find(x=>x.type==='candidate-pair' && x.nominated && x.state==='succeeded')
   return {ordered:c.dataChannel.ordered,maxRetransmits:c.dataChannel.maxRetransmits,conn:c.peerConnection.connectionState,candidate:candidate?.state||null}
  })
  assert(rtc?.ordered&&rtc.maxRetransmits===null&&rtc.conn==='connected','real reliable WebRTC data channel')
  console.log('Join UI completed, data channel:',rtc)
  const joined={guestStart:{x:start.x,z:start.z},hostBefore:beforeRemote,rtc}
  fs.writeFileSync(path.join(output,'coop-join-report.json'),JSON.stringify(joined,null,2))
  await deadline(guest.bringToFront(),20000,'guest focus')
  // Keep this a physical control. The canvas activates through a normal mouse
  // click, then Playwright sends browser KeyW events instead of setting player state.
  const canvas=await deadline(guest.locator('canvas').boundingBox(),15000,'canvas bounds')
  await deadline(guest.mouse.click(canvas.x+canvas.width/2,canvas.y+canvas.height/2),15000,'activate guest canvas')
  console.log('Guest canvas active; invoking W',joined.guestStart)
  await deadline(guest.keyboard.down('w'),15000,'guest KeyW down')
  let moved
  try{
   await deadline(wait(guest,start=>{const q=JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null');return q&&Math.hypot(q.x-start.x,q.z-start.z)>3.0},start,75000),80000,'guest movement')
   moved=await deadline(snapshot(guest),15000,'guest moved state')
   console.log('Guest moved to:',{x:moved.x,z:moved.z})
  }finally{await deadline(guest.keyboard.up('w'),15000,'guest KeyW up')}
  await deadline(host.bringToFront(),15000,'host focus')
  await deadline(wait(host,o=>{const pos=JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.remote_poses?.find(r=>r[0]==='p1');return pos&&Math.hypot(pos[1]-o.before[1],pos[2]-o.before[2])>1.5&&Math.hypot(pos[1]-o.goal.x,pos[2]-o.goal.z)<2.0},{before:beforeRemote,goal:moved},75000),80000,'host remote movement')
  const afterRemote=await deadline(remoteReady(host,'p1'),15000,'host final remote pose')
  assert(signals.filter(s=>s.url.startsWith(origin.replace('http','ws')+peerPath)).length>=2,'both contexts use local discovery fixture')
  assert.equal(errors.length,0,errors.join('\n'))
  const report={runtime:'two isolated Chromium contexts, actual Pages export and ordered WebRTC',signaling:'test-only loopback PeerServer + STUN; no relay and no external network claim',steps:['real click to host','six-character invite prefilled and real click to join','guest physically pressed W','host replicated and moved visible guest avatar'],rtc,guestStart:{x:start.x,z:start.z},guestAfter:{x:moved.x,z:moved.z},hostBefore:beforeRemote,hostAfter:afterRemote,frameTypes,errors}
  fs.writeFileSync(path.join(output,'coop-report.json'),JSON.stringify(report,null,2))
  console.log('COOP WEB PASS',JSON.stringify(report))
  if(process.env.COOP_SCREENSHOTS!=='0'){
   await capture(host,hc,'12-host-sees-guest.png').catch(e=>console.warn(String(e)))
   await capture(guest,gc,'13-guest-shared-field.png').catch(e=>console.warn(String(e)))
  }
 }catch(e){
  for(const [name,p] of tabs){
   const game=await deadline(snapshot(p),3500,name+' final game state').catch(()=>null)
   const summary=game&&{screen:game.screen,party_status:game.party_status,party_note:game.party_note,x:game.x,z:game.z,remote_poses:game.remote_poses}
   const transport=await deadline(p.evaluate(()=>({fixtureEvents:window.__coopFixtureEvents||[],netState:window.MonsoonRoom?.stateName(),netStatus:window.MonsoonRoom?.statusText?.(),canvasFocused:document.activeElement?.tagName==='CANVAS'})),3500,name+' network diagnostics').catch(()=>null)
   console.error(name,summary,transport)
  }
  console.error({errors,frameTypes:frameTypes.filter(x=>x.type!=='HEARTBEAT')})
  throw e
 }
 finally{for(const b of browsers)await b.close();srv.close();udp.close()}
}
run().then(()=>process.exit(0),e=>{console.error(e);process.exit(1)})
