/* Run: NODE_PATH=/path/to/node_modules node net/test-transport.cjs.
 * Local fixture provides only signaling. All game packets traverse real ordered RTCDataChannels.
 * Dependencies: playwright@1.56.1, peer@1.0.2, express. No deployed server is needed. */
const assert=require('node:assert/strict'), path=require('node:path');
const express=require('express'), http=require('node:http');
const {ExpressPeerServer}=require('peer'), {chromium}=require('playwright');
(async()=>{
  // Headless Chromium on a loopback-only machine needs an observable server-reflexive candidate.
  // Answer binding requests from 127.0.0.1 only; never relays data or reaches a public server.
  const udp=require('node:dgram').createSocket('udp4');
  udp.on('message',(b,r)=>{
    if(r.address!=='127.0.0.1'||b.length<20||b.readUInt16BE(0)!==1||b.readUInt32BE(4)!==0x2112a442)return;
    const out=Buffer.alloc(32);out.writeUInt16BE(257);out.writeUInt16BE(12,2);
    b.copy(out,4,4,20);out.writeUInt16BE(32,20);out.writeUInt16BE(8,22);out[25]=1;
    out.writeUInt16BE(r.port^0x2112,26);out.writeUInt32BE((0x7f000001^0x2112a442)>>>0,28);
    udp.send(out,r.port,r.address);
  });await new Promise(r=>udp.bind(0,'127.0.0.1',r));const ice='stun:127.0.0.1:'+udp.address().port;
  const app=express(),srv=http.createServer(app);
  app.use('/signal',ExpressPeerServer(srv,{path:'/'}));
  app.use('/project/net',express.static(__dirname));
  app.get('/project/',(_,res)=>res.type('html').send(`<!doctype html><meta charset="utf-8"><title>Monsoon WebRTC fixture</title>
<script src="net/peerjs.min.js"></script><script>
const OriginalPeer=window.Peer;window.Peer=class extends OriginalPeer {
  constructor(id,options){super(id,{...options,host:'127.0.0.1',port:Number(location.port),path:'/signal',secure:false,config:{iceServers:[{urls:"${ice}"}]}});window.fixturePeer=this;}
};</script><script src="net/room.js"></script>`));
  await new Promise(r=>srv.listen(0,'127.0.0.1',r));
  const base='http://127.0.0.1:'+srv.address().port+'/project/';
  const br=await chromium.launch({args:['--no-sandbox','--disable-dev-shm-usage','--allow-loopback-in-peer-connection','--disable-features=WebRtcHideLocalIpsWithMdns']});
  const pages=[];
  async function tab(url=base) {const c=await br.newContext();const p=await c.newPage();pages.push(p);await p.goto(url);return p;}
  async function state(p,x) {await p.waitForFunction(v=>MonsoonRoom.stateName()===v,x,{timeout:25000});}
  async function events(p){return p.evaluate(()=>JSON.parse(MonsoonRoom.poll()||'[]'));}
  const observed = [];
  try {
    const a=await tab(base+'?playtest=1#test');await a.evaluate(()=>MonsoonRoom.hostRoom());await state(a,'open');
    const share=await a.evaluate(()=>MonsoonRoom.inviteLink());const room=new URL(share).searchParams.get('room');
    assert.match(room,/^[A-HJ-NP-Z2-9]{6}$/);assert.equal(share,base+'?room='+room);observed.push('clean six-character share link');
    const b=await tab(share);assert.equal(await b.evaluate(()=>MonsoonRoom.inviteCode()),room);
    await b.evaluate(()=>MonsoonRoom.joinRoom(MonsoonRoom.inviteCode()));await state(b,'connected');
    assert.equal(await b.evaluate(()=>MonsoonRoom.selfId()),'p1');
    let bs=await events(b);assert(bs.some(x=>x.k==='joined' && x.s==='host' && x.d.id==='p1'));
    assert((await events(a)).some(x=>x.k==='peer_joined' && x.s==='p1'));
    assert.equal(await b.evaluate(()=>Object.values(fixturePeer.connections)[0][0].dataChannel.ordered),true);
    assert.equal(await b.evaluate(()=>Object.values(fixturePeer.connections)[0][0].dataChannel.maxRetransmits),null);
    observed.push('two isolated contexts connected via actual reliable, ordered WebRTC');
    const kit=await b.evaluate(()=>[MonsoonRoom.send("kit",JSON.stringify({op:"select",g:"thread"})),MonsoonRoom.send("kit",JSON.stringify({op:"refit",g:"thread"}))]);
    assert.deepEqual(kit,[true,true]);
    await a.waitForFunction(()=>{window.kitInbox=(window.kitInbox||[]).concat(JSON.parse(MonsoonRoom.poll()||'[]'));return kitInbox.filter(e=>e.k==="kit").length===2});
    const ops=await a.evaluate(()=>kitInbox.filter(e=>e.k==="kit").map(e=>[e.s,e.d.op,e.d.g]));
    assert.deepEqual(ops,[["p1","select","thread"],["p1","refit","thread"]]);
    observed.push("guest switch + refit delivered in order to host");
    const packet=await b.evaluate(()=>[MonsoonRoom.send('world','{"bad":true}'),MonsoonRoom.send('pose',JSON.stringify({p:[8,1,5],a:.1})),MonsoonRoom.send('fire',JSON.stringify({d:[0,0,-1],g:'thread'}))]);assert.deepEqual(packet,[false,true,true]);
    await a.waitForFunction(()=>{window.received=(window.received||[]).concat(JSON.parse(MonsoonRoom.poll()||'[]'));return received.some(e=>e.k==='fire')});
    const inp=await a.evaluate(()=>received.filter(x=>x.k==='pose'||x.k==='fire'));assert(inp.every(x=>x.s==='p1'));assert.deepEqual(inp[0].d.p,[8,1,5]);
    assert.equal(await a.evaluate(()=>MonsoonRoom.send('world',JSON.stringify({stamp:2,p:[2,5,4],echoes:Array.from({length:22},(_,i)=>({id:i,p:[1,3,8]}))}),'p1')),true);
    await b.waitForFunction(()=>{window.received=(window.received||[]).concat(JSON.parse(MonsoonRoom.poll()||'[]'));return received.some(e=>e.k==='world'&&e.s==='host'&&e.d.stamp===2)});
    observed.push('guest input → host; targeted host snapshot → guest; guest authority message refused');
    const c=await tab(share),d=await tab(share);
    for(const p of [c,d]){await p.evaluate(()=>MonsoonRoom.joinRoom(MonsoonRoom.inviteCode()));await state(p,'connected');}
    for(const p of [a,b,c,d])await p.waitForFunction(()=>MonsoonRoom.count()===4);
    const e=await tab(share);await e.evaluate(()=>MonsoonRoom.joinRoom(MonsoonRoom.inviteCode()));await state(e,'failed');
    const err=(await events(e)).find(x=>x.k==='_status'&&x.d.message.includes('full'));assert(err);assert.equal(await a.evaluate(()=>MonsoonRoom.count()),4);
    observed.push('four seats across four contexts; fifth receives explicit full-room rejection');
    await c.evaluate(()=>MonsoonRoom.leave());await a.waitForFunction(()=>MonsoonRoom.count()===3);
    assert((await events(a)).some(x=>x.k==='peer_left'&&x.s==='p2'));
    await e.evaluate(()=>MonsoonRoom.joinRoom(MonsoonRoom.inviteCode()));await state(e,'connected');assert.equal(await e.evaluate(()=>MonsoonRoom.selfId()),'p2');
    observed.push('disconnected seat released and reassigned');
    await a.evaluate(()=>MonsoonRoom.leave());
    for(const p of [b,d,e])await state(p,'closed');
    observed.push('guests notified when host leaves; no phantom host migration');
    console.log('PASS: '+observed.join(' | '));
  } catch(ex){for(const p of pages)try{console.error(await p.evaluate(()=>[MonsoonRoom.stateName(),MonsoonRoom.selfId(),MonsoonRoom.count(),MonsoonRoom.poll()]))}catch(_){} throw ex}
  finally{await br.close();srv.close();udp.close();} // PeerServer heartbeat is intentionally force-released with the test process.
})().then(()=>process.exit(0),e=>{console.error(e);process.exit(1)});
