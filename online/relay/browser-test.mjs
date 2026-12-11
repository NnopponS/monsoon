import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {launch} from './local.mjs';
const {chromium}=createRequire(import.meta.url)('playwright');
const app=await launch(), browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH || undefined,headless:true,args:['--no-sandbox']});
try{
 const clients=[];
 for(let i=0;i<4;i++){
  const c=await browser.newContext(),p=await c.newPage();clients.push(p);
  await p.goto(app.url.replace('ws://','http://').replace('/ws','/health'));
  await p.evaluate(url=>new Promise((res,rej)=>{window.framesRx=[];window.sock=new WebSocket(url);sock.onopen=()=>res();sock.onerror=()=>rej(Error('connect'));sock.onmessage=e=>framesRx.push(JSON.parse(e.data))}),app.url)
 }
 const send=(p,m)=>p.evaluate(m=>sock.send(JSON.stringify(m)),m);
 const read=async(p,type)=>{await p.waitForFunction(t=>framesRx.some(m=>m.type===t),type,{timeout:5000});return p.evaluate(t=>framesRx.splice(framesRx.findIndex(m=>m.type===t),1)[0],type)};
 const [h,g]=clients;await send(h,{type:'create',name:'Host'});const room=await read(h,'welcome');const joins=[];
 for(const [i,p] of clients.slice(1).entries()){await send(p,{type:'join',code:room.code,name:'ผู้เล่น '+i});joins.push(await read(p,'welcome'))}
 assert.equal(joins[2].players.length,4);await send(h,{type:'start'});await Promise.all(clients.map(p=>read(p,'start')));
 await send(g,{type:'pose',x:1,y:0,z:2,yaw:0.31});for(const p of [h,...clients.slice(2)])assert.equal((await read(p,'pose')).id,joins[0].id);
 await send(g,{type:'intent',action:'ring_bell',data:{held:false}});assert.equal((await read(h,'intent')).id,joins[0].id);
 await send(h,{type:'state',snapshot:{stage:'dock',progress:2}});for(const p of clients.slice(1))assert.equal((await read(p,'state')).snapshot.stage,'dock');
 console.log('PASS: four isolated Chromium contexts connected via real WebSockets to one room; start, guest pose, guest intent, host state verified. Protocol test, not rendered Godot gameplay.')
}finally{await browser.close();await app.shutdown()}
