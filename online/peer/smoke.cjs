// Real Chrome RTCPeerConnection data channels; only the address of the introduction service differs in local mode.
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const publicSignal=process.argv.includes('--public');
const listen=s=>new Promise((ok,fail)=>s.once('error',fail).listen(0,'127.0.0.1',ok));
(async()=>{
 let sig,staticServer,browser,stun;
 try{
  let port,stunPort;
  if(!publicSignal){
   stun=require('node:dgram').createSocket('udp4');
   stun.on('message',(m,r)=>{
    if(r.address!=='127.0.0.1'||m.length<20||m.readUInt16BE(0)!==1||m.readUInt32BE(4)!==0x2112a442||m.readUInt16BE(2)!==m.length-20)return;
    const a=Buffer.alloc(32);a.writeUInt16BE(0x101);a.writeUInt16BE(12,2);m.copy(a,4,4,20);a.writeUInt16BE(32,20);a.writeUInt16BE(8,22);a[25]=1;a.writeUInt16BE(r.port^0x2112,26);
    r.address.split('.').forEach((x,i)=>a[28+i]=Number(x)^a[4+i]);stun.send(a,r.port,r.address)
   });await new Promise(r=>stun.bind(0,'127.0.0.1',r));stunPort=stun.address().port;
   const express=require('express'), {ExpressPeerServer}=require('peer'),app=express();sig=http.createServer(app);app.use('/peer',ExpressPeerServer(sig,{path:'/',allow_discovery:false}));await listen(sig);port=sig.address().port
  }
  staticServer=http.createServer((q,r)=>{
    if(q.url==='/'){r.setHeader('Content-Type','text/html');r.end('<!doctype html><script type="module" src="/bridge.mjs"></script>');return}
    if(!['/vendor/peerjs.min.js','/bridge.mjs','/authority.mjs'].includes(q.url)){r.writeHead(404);r.end();return}
    r.setHeader('Content-Type','text/javascript');r.end(fs.readFileSync(path.join(__dirname,q.url)))
  });await listen(staticServer);
  browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH||undefined,args:['--no-sandbox','--allow-loopback-in-peer-connection','--disable-features=WebRtcHideLocalIpsWithMdns']});
  const pages=[];
  for(let i=0;i<5;i++){
   const context=await browser.newContext(),p=await context.newPage();pages.push(p);if(process.env.DEBUG_PEER){p.on('console',m=>console.log(i,m.type(),m.text()));p.on('pageerror',e=>console.log(i,e.message));p.on('websocket',s=>{s.on('framereceived',m=>console.log(i,'ws rx',String(m.payload).slice(0,156)));s.on('framesent',m=>console.log(i,'ws tx',String(m.payload).slice(0,156)))})}
   if(!publicSignal)await p.addInitScript(({port,stunPort})=>{window.__MONSOON_TEST_SIGNAL__={host:'127.0.0.1',port,stunPort,path:'/peer'}},{port,stunPort});
   await p.addInitScript(()=>{
    window.rtc=[];const R=window.RTCPeerConnection; window.RTCPeerConnection=class extends R{constructor(...args){super(...args);window.rtc.push(this);this.onconnectionstatechange=()=>console.log('RTC',this.connectionState);this.oniceconnectionstatechange=()=>console.log('ICE',this.iceConnectionState);this.addEventListener('datachannel',e=>{e.channel.addEventListener('message',m=>console.log('inbound-channel rx',typeof m.data,String(m.data).slice(0,80)));e.channel.addEventListener('open',()=>console.log('inbound-channel open'))})}}
   });
   await p.goto('http://127.0.0.1:'+staticServer.address().port+'/');await p.waitForFunction(()=>window.MonsoonPeer?.version===1);
   await p.evaluate(()=>{window.ch=MonsoonPeer.create();window.rx=[];setInterval(()=>{for(let s;(s=ch.poll());)rx.push(JSON.parse(s))},10)})
  }
  const send=(p,m)=>p.evaluate(m=>ch.send(JSON.stringify(m)),m);
  const read=async(p,type,timeout=20000)=>{
    await p.waitForFunction(t=>rx.some(m=>m.type===t||m.type==='error'),type,{timeout});
    const m=await p.evaluate(t=>rx.splice(rx.findIndex(m=>m.type===t||m.type==='error'),1)[0],type);
    if(type!=='error')assert.equal(m.type,type,'Expected '+type+', got '+JSON.stringify(m));return m
  };
  const [h,g2,g3,g4,g5]=pages;await send(h,{type:'create',name:'Host'});const hello=await read(h,'welcome');assert.match(hello.code,/^[A-HJ-NP-Z2-9]{6}$/);console.log('Host registered; introduction service = '+(publicSignal?'public PeerJS Cloud':'local real PeerServer'));
  const joins=[];for (const [i,p] of pages.slice(1,4).entries()){
   await send(p,{type:'join',code:hello.code,name:'ผู้เล่น '+(i+2)});joins.push(await read(p,'welcome'));assert.equal(joins[i].players.length,2+i)
  }
  await send(g5,{type:'join',code:hello.code,name:'เกิน'});assert.equal((await read(g5,'error')).code,'full');
  await send(g2,{type:'start',id:hello.host});assert.equal((await read(g2,'error')).code,'forbidden');
  await send(h,{type:'start'});await Promise.all(pages.slice(0,4).map(p=>read(p,'start')));
  await send(g2,{type:'pose',x:1,y:2,z:3,yaw:.5,id:hello.host});for(const p of [h,g3,g4])assert.equal((await read(p,'pose')).id,joins[0].id);
  await send(g3,{type:'intent',action:'ring_bell',data:{},id:hello.host});assert.equal((await read(h,'intent')).id,joins[1].id);
  await send(g3,{type:'state',snapshot:{stage:'spoof'}});assert.equal((await read(g3,'error')).code,'forbidden');
  await send(h,{type:'state',snapshot:{stage:'dock',chapter:1}});for(const p of [g2,g3,g4])assert.deepEqual((await read(p,'state')).snapshot,{stage:'dock',chapter:1});
  const connected=await Promise.all(pages.slice(0,4).map(p=>p.evaluate(()=>rtc.filter(pc=>pc.connectionState==='connected').length)));assert.deepEqual(connected,[3,1,1,1]);console.log('Connected RTCPeerConnections per host and 3 guests: '+connected.join(', '));
  // Abrupt closing, not a synthetic host-left or a friendly close() from the app.
  await h.context().close();for(const p of [g2,g3,g4])assert.equal((await read(p,'error',105000)).code,'host_left');
  console.log('PASS: 4 browser clients + 5th rejection; start, pose, permissions, intent, snapshot, host loss via actual WebRTC. No game-state relay.')
 }finally{if(browser)await browser.close();if(staticServer)staticServer.close();if(sig)sig.close();if(stun)stun.close()}
})().then(()=>process.exit(0),e=>{console.error(e.message);process.exit(1)});
