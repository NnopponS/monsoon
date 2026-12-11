const ALPHABET='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const enc=new TextEncoder();
const obj=x=>x!==null && typeof x==='object' && !Array.isArray(x);
const size=x=>enc.encode(x).byteLength;
function safe(x,depth=0,budget={left:2400}){
  if(--budget.left<0 || depth>10)return false;
  if(x==null || typeof x==='boolean')return true;
  if(typeof x==='number')return Number.isFinite(x) && Math.abs(x)<=1e10;
  if(typeof x==='string')return x.length<=4096;
  if(Array.isArray(x))return x.length<=256 && x.every(v=>safe(v,depth+1,budget));
  return obj(x) && Object.keys(x).length<=160 && Object.entries(x).every(([k,v])=>k.length<=80 && !['__proto__','constructor','prototype'].includes(k) && safe(v,depth+1,budget));
}
// A room code is an invitation, not an account. No user-supplied player ID is trusted.
export class Gateway {
  constructor(now=()=>Date.now()){this.now=now;this.rooms=new Map;this.peers=new Map;this.origins=new Map}
  connect(ws,origin='local'){
    const t=this.now();let rate=this.origins.get(origin);
    if(!rate || t-rate.t>=60000){rate={t,n:0}; if(this.origins.size>=4096 && !this.origins.has(origin)){ws.close(1013,'busy');return false}this.origins.set(origin,rate)}
    if(++rate.n>60 || this.peers.size>=256){ws.close(1013,'busy');return false}
    this.peers.set(ws,{ws,id:crypto.randomUUID(),name:'',room:null,opened:t,last:t,tokens:110,bucket:t,poseAt:-Infinity,stateAt:-Infinity,bytes:0,bytesAt:t,out:0,outAt:t});return true
  }
  send(p,msg){
    if(!this.peers.has(p.ws))return;
    try{const t=this.now(),wire=JSON.stringify(msg);if(t-p.outAt>=1000){p.outAt=t;p.out=0}p.out+=size(wire);if(p.out>1024*1024 || (p.ws.bufferedAmount||0)>256*1024)throw Error('slow peer');p.ws.send(wire)}
    catch{this.drop(p,1013,'slow peer')}
  }
  drop(p,code,reason){this.leave(p.ws);try{p.ws.close(code,reason)}catch{}}
  error(p,code,message){this.send(p,{type:'error',code,message})}
  each(r,msg,except=null){for(const p of [...r.members.values()])if(p!==except)this.send(p,msg)}
  roster(r){return [...r.members.values()].map(({id,name})=>({id,name}))}
  roomMsg(r){return {type:'room',host:r.host,players:this.roster(r),started:r.started}}
  leave(ws){
    const p=this.peers.get(ws); if(!p)return;this.peers.delete(ws);
    const r=p.room;if(!r)return;r.members.delete(p.id);
    if(p.id===r.host){this.rooms.delete(r.code);
      for(const g of [...r.members.values()]){g.room=null;this.error(g,'host_left','Host disconnected.');this.drop(g,1000,'host left')}
    }else if(this.rooms.has(r.code))this.each(r,this.roomMsg(r))
  }
  sweep(){
    const t=this.now();
    for(const [ip,v] of this.origins)if(t-v.t>=60000)this.origins.delete(ip);
    for(const p of [...this.peers.values()])if(!p.room && t-p.opened>15000)this.drop(p,1008,'handshake expired');
    for(const r of [...this.rooms.values()])if(t-r.active>30*60000 || t-r.born>4*3600000){
      const h=r.members.get(r.host);if(h){this.error(h,'expired','Room expired.');this.drop(h,1000,'expired')}
    }
  }
  receive(ws,raw){
    const p=this.peers.get(ws);if(!p)return;
    const t=this.now();
    if(typeof raw!=='string' || raw.length>32768 || size(raw)>32768){this.drop(p,1009,'invalid frame');return}
    if(t-p.bytesAt>=1000){p.bytesAt=t;p.bytes=0}p.bytes+=size(raw);
    p.tokens=Math.min(110,p.tokens+(t-p.bucket)*0.075);p.bucket=t;
    if(--p.tokens<0 || p.bytes>256*1024){this.drop(p,1008,'rate limit');return}
    let m;try{m=JSON.parse(raw)}catch{return this.error(p,'bad_json','Expected a JSON object.')}
    if(!obj(m))return this.error(p,'bad_frame','Expected an object.');
    const r=p.room;
    if(!r){
      if(!['create','join'].includes(m.type))return this.error(p,'handshake','Create or join a room first.');
      const name=typeof m.name==='string'?m.name.normalize('NFC').trim():'';
      if(!name || [...name].length>24 || /[\p{Cc}\p{Cf}<>]/u.test(name))return this.error(p,'bad_name','Use a nickname of 1–24 characters.');
      let room;
      if(m.type==='create'){
        if(this.rooms.size>=64)return this.error(p,'server_full','All rooms are currently in use.');
        let code;do{code=Array.from(crypto.getRandomValues(new Uint8Array(6)),b=>ALPHABET[b%32]).join('')}while(this.rooms.has(code));
        room={code,host:p.id,born:t,active:t,started:false,members:new Map};this.rooms.set(code,room)
      }else{
        const code=typeof m.code==='string'?m.code.trim().toUpperCase():'';
        room=code.length===6 && this.rooms.get(code);
        if(!room)return this.error(p,'not_found','Room not found.');
        if(room.started)return this.error(p,'already_started','Game already started.');
        if(room.members.size>=4)return this.error(p,'full','Room has four players.')
      }
      room.members.set(p.id,p);room.active=t;p.name=name;p.room=room;
      this.send(p,{type:'welcome',id:p.id,code:room.code,host:room.host,players:this.roster(room)});this.each(room,this.roomMsg(room));return
    }
    if(m.type==='ping'){this.send(p,{type:'pong'});return}
    if(m.type==='start'){
      if(r.host!==p.id)return this.error(p,'forbidden','Only the host can start.');
      if(!r.started){r.started=true;r.active=t;this.each(r,{type:'start'});this.each(r,this.roomMsg(r))}return
    }
    if(!r.started)return this.error(p,'not_started','Start the room first.');
    if(m.type==='pose'){
      if(!['x','y','z','yaw'].every(k=>Number.isFinite(m[k]) && Math.abs(m[k])<=(k==='yaw'?3600:100000)))return this.error(p,'bad_pose','Invalid position.');
      if(t-p.poseAt<32)return;p.poseAt=t;r.active=t;
      this.each(r,{type:'pose',id:p.id,x:m.x,y:m.y,z:m.z,yaw:m.yaw},p)
    }else if(m.type==='state'){
      if(r.host!==p.id)return this.error(p,'forbidden','Only the host can publish shared state.');
      if(!obj(m.snapshot)||!safe(m.snapshot))return this.error(p,'bad_snapshot','Invalid state.');
      r.active=t;this.each(r,{type:'state',id:p.id,snapshot:m.snapshot},p)
    }else if(m.type==='intent'){
      if(r.host===p.id)return this.error(p,'forbidden','Guest actions go to the host.');
      if(typeof m.action!=='string'||!/^[a-z][a-z0-9_]{0,47}$/.test(m.action)||!obj(m.data)||size(raw)>3072||!safe(m.data))return this.error(p,'bad_intent','Invalid action.');
      r.active=t;const h=r.members.get(r.host);if(h)this.send(h,{type:'intent',id:p.id,action:m.action,data:m.data})
    }else this.error(p,'unknown_type','Unknown message type.')
  }
}
