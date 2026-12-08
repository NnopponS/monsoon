// Four real, isolated Chromium clients using the release room.js/PeerJS and
// actual reliable RTCDataChannels. Only signaling is loopback. This deliberately
// tests transport independently of Godot rendering; not a four-player campaign.
const {chromium} = require('playwright');
const express = require('express'), http = require('node:http'), path=require('node:path');
const {ExpressPeerServer} = require('peer');
const assert = require('node:assert/strict');
async function run() {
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
  const app = express(), server = http.createServer(app);
  app.use('/signal',ExpressPeerServer(server,{path:'/'}));
  app.use('/assets',express.static(path.resolve(__dirname,'../net')));
  app.get('/room',(_req,res)=>res.send(`<script src="/assets/peerjs.min.js"></script>
  <script>const RealPeer=window.Peer;window.Peer=class extends RealPeer{
  constructor(id,opt){super(id,{...opt,host:'127.0.0.1',port:Number(location.port),path:'/signal',secure:false,
  config:{iceServers:[{urls:'${ice}'}]}});window.probe=this}}</script><script src="/assets/room.js"></script>`));
  await new Promise((ok,fail)=>{server.once('error',fail);server.listen(0,'127.0.0.1',ok)});
  const url='http://127.0.0.1:'+server.address().port+'/room';
  const browser=await chromium.launch({args:['--disable-dev-shm-usage','--allow-loopback-in-peer-connection','--disable-features=WebRtcHideLocalIpsWithMdns']});
  try {
    const pages=[];
    for(let i=0;i<4;i++) {const page=await(await browser.newContext()).newPage();await page.goto(url);pages.push(page);}
    const host=pages[0],guests=pages.slice(1);
    await host.evaluate(()=>MonsoonRoom.hostRoom());
    await host.waitForFunction(()=>MonsoonRoom.online());
    const code=await host.evaluate(()=>MonsoonRoom.inviteCode());
    for(const page of guests) {
      await page.evaluate(c=>MonsoonRoom.joinRoom(c),code);
      await page.waitForFunction(()=>MonsoonRoom.online());
    }
    const ids=await Promise.all(guests.map(p=>p.evaluate(()=>MonsoonRoom.selfId())));
    assert.deepEqual(ids,['p1','p2','p3']);
    await host.waitForFunction(()=>MonsoonRoom.count()===4);
    async function event(page,kind) {
      const hit=await page.waitForFunction(k=>{
        window.receipts??=[];window.receipts.push(...JSON.parse(MonsoonRoom.poll()||'[]'));
        return window.receipts.find(r=>r.k===k);},kind);
      return hit.jsonValue();
    }
    // Only the host offers the mechanism state and only its owner sees it;
    // a guest submits input, never its own completion or balance.
    const caseOpen={id:'stash-2',token:4,rev:0,state:{kind:'jumper',stage:0}};
    assert.equal(await host.evaluate(data=>MonsoonRoom.send('case_state',JSON.stringify(data),'p2'),caseOpen),true);
    assert.deepEqual((await event(guests[1],'case_state')).d,caseOpen);
    assert.equal(await guests[1].evaluate(()=>MonsoonRoom.send('case_state','{"done":true}')),false);
    assert.equal(await guests[1].evaluate(()=>MonsoonRoom.send('case_step',JSON.stringify({id:'stash-2',token:4,rev:0,action:'cut'}))),true);
    const step=await event(host,'case_step');assert.equal(step.s,'p2');assert.equal(step.d.action,'cut');
    const state={seq:8,progress:{interiors:{ticket:[true,false],annex:[false,true],evidence:['ticket:ledger']}}};
    await guests[1].evaluate(()=>MonsoonRoom.send('use',JSON.stringify({id:'ticket:ledger',lang:'th'})));
    const intent=await event(host,'use');assert.equal(intent.s,'p2');assert.equal(intent.d.id,'ticket:ledger');
    await host.evaluate(s=>MonsoonRoom.send('world',JSON.stringify(s)),state);
    const reports=await Promise.all(guests.map(async p=>{
      assert.deepEqual((await event(p,'world')).d,state);
      return p.evaluate(async()=>{
        const c=Object.values(window.probe.connections).flat().find(c=>c.open);
        const stats=Array.from((await c.peerConnection.getStats()).values());
        const pair=stats.find(x=>x.type==='candidate-pair'&&x.nominated&&x.state==='succeeded');
        return {seat:MonsoonRoom.selfId(),ordered:c.dataChannel.ordered,state:c.dataChannel.readyState,ice:pair?.state};
      });
    }));
    for(const r of reports){assert.equal(r.ordered,true);assert.equal(r.state,'open');assert.equal(r.ice,'succeeded');}
    const re=guests[1];await re.reload();
    await host.waitForFunction(()=>MonsoonRoom.count()===3);
    await re.evaluate(c=>MonsoonRoom.joinRoom(c),code);await re.waitForFunction(()=>MonsoonRoom.online());
    const ack=await event(re,'joined');assert.equal(ack.d.resumed,true);
    assert.equal(await re.evaluate(()=>MonsoonRoom.selfId()),'p2');
    await host.waitForFunction(()=>MonsoonRoom.count()===4);
    await host.evaluate(s=>MonsoonRoom.send('world',JSON.stringify(s),'p2'),state);
    assert.deepEqual((await event(re,'world')).d,state);
    // A real PeerJS endpoint in the old discovery namespace cannot join the
    // v3 game. Non-discovery cannot distinguish offline from an older room.
    const old=await(await browser.newContext()).newPage();await old.goto(url);
    await old.evaluate(()=>new Promise((ok,fail)=>{window.oldHost=new Peer('lnm-party-v2-ABCDEF');oldHost.on('open',ok);oldHost.on('error',fail);}));
    const visitor=await(await browser.newContext()).newPage();await visitor.goto(url);
    await visitor.evaluate(()=>MonsoonRoom.joinRoom('ABCDEF'));
    await visitor.waitForFunction(()=>MonsoonRoom.stateName()==='failed');
    assert.match(await visitor.evaluate(()=>MonsoonRoom.statusText()),/No host found on this game version.*older room.*create a new invite/);
    assert.equal(await old.evaluate(()=>Object.keys(oldHost.connections).length),0);
    console.log(JSON.stringify({result:'PASS',legacyRoom:'isolated; shared migration not claimed' ,clients:4,transport:'actual WebRTC; local PeerServer, host ICE candidates',guests:reports,reconnectSeat:'p2',replayedSnapshot:true,privateCaseOffer:true,guestStep:true}));
  } finally {await browser.close();server.close();udp.close();}
}
run().then(()=>process.exit(0)).catch(e=>{console.error(e);process.exit(1)});
