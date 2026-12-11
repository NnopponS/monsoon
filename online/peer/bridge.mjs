// Browser-hosted co-op for MONSOON; public service only introduces peers.
import './vendor/peerjs.min.js';
import {Gateway} from './authority.mjs';
const PREFIX='monsoon-ch1-v1-',CODE=/^[A-HJ-NP-Z2-9]{6}$/,byteSize=s=>new TextEncoder().encode(s).byteLength;
const localHosts=['localhost','127.0.0.1','[::1]'];
function options(){
 const conf=globalThis.__MONSOON_TEST_SIGNAL__;
 if(localHosts.includes(location.hostname)&&conf&&localHosts.includes(conf.host)&&Number.isInteger(conf.port)&&conf.port>=1&&conf.port<=65535){
   return {debug:0,host:conf.host,port:conf.port,path:conf.path||'/peer',secure:location.protocol==='https:',config:{iceServers:Number.isInteger(conf.stunPort)&&conf.stunPort>0&&conf.stunPort<65536?[{urls:'stun:127.0.0.1:'+conf.stunPort}]:[]}}
 }
 return {debug:0,config:{iceServers:[{urls:'stun:stun.l.google.com:19302'}]}}
}
function makeTransport(){
 let open=true, started=false, welcomed=false, hosting=false,dialing=true,peer=null,channel=null,g=null,local=null;
 let registerTimeout,sweep,lastBeat=Date.now(),pending=[],events=[],queueSize=0;
 // A navigated/closed host tab must actively release its RTC data channels.
 const onPageHide=()=>{if(open){open=false;closeChannels()}};
 addEventListener('pagehide',onPageHide);
 const clear=()=>{removeEventListener('pagehide',onPageHide);clearTimeout(registerTimeout);clearInterval(sweep)};
 function enqueue(wire){
   if(typeof wire!=='string' || wire.length>32768 || byteSize(wire)>32768)return false;
   if(events.length>=256 || queueSize+wire.length>512*1024){fail('overloaded','Game cannot keep up with online updates.');return false}
   events.push(wire);queueSize+=wire.length;return true
 }
 const frame=o=>JSON.stringify(o);
 function closeChannels(){
   clear();if(g&&local)g.leave(local);if(channel){try{channel.close()}catch{}}
   if(peer){try{peer.destroy()}catch{}}
   pending=[];g=null;local=null;peer=null;channel=null;
 }
 function fail(code,message){
   if(!open)return;open=false;dialing=false;
   if(events.length>=256 || queueSize>510*1024){events=[];queueSize=0}
   const err=frame({type:'error',code,message});events.push(err);queueSize+=err.length;closeChannels()
 }
 function received(wire){
   if(!open || typeof wire!=='string' || wire.length>32768)return;
   let m;try{m=JSON.parse(wire)}catch{return}
   if(!m || typeof m.type!=='string')return;
   if(m.type==='__host_alive'){lastBeat=Date.now();return}
   if(m.type==='welcome'){welcomed=true;dialing=false;clearTimeout(registerTimeout)}
   if(m.type==='error' && (!welcomed||m.code==='host_left'||m.code==='expired')){fail(m.code,String(m.message||m.code));return}
   enqueue(wire)
 }
 function onRemote(dc,code){
   if(!open || !g || g.peers.size>=12){dc.close();return}
   let joined=false;
   const ep={get bufferedAmount(){return dc.dataChannel?.bufferedAmount||0},send(raw){dc.send(raw)},close(){dc.close()}};
   if(!g.connect(ep,'guest'))return;
   dc.on('data',raw=>{
     if(typeof raw!=='string'||raw.length>32768){dc.close();return}
     if(!joined){
       let msg;try{msg=JSON.parse(raw)}catch{dc.close();return}
       if(!msg || msg.type!=='join' || msg.code!==code){dc.close();return}
     }
     g?.receive(ep,raw);joined=!!g?.peers.get(ep)?.room
   });
   const leave=()=>g?.leave(ep);dc.on('close',leave);dc.on('error',()=>{leave();dc.close()})
 }
 function attachPeer(p,onOpen){
   peer=p;
   p.on('error',e=>{
     if(!open || peer!==p)return;
     if(!dialing && hosting && ['peer-unavailable','webrtc','network','disconnected','socket-error','socket-closed'].includes(e?.type))return;
     if(!dialing && !hosting && channel?.open && ['network','disconnected','socket-error','socket-closed'].includes(e?.type))return;
     const unknown=e?.type==='peer-unavailable';
     fail(unknown?'not_found':'connection_failed',unknown?'Room not found.':'Could not connect online.')
   });
   p.on('open',()=>{if(open&&peer===p)onOpen()});
   // Signaling can disappear while established WebRTC data channels remain healthy.
   p.on('disconnected',()=>{if(open&&peer===p&&!p.destroyed){try{p.reconnect()}catch{}}});
   p.on('close',()=>{if(open&&peer===p)fail(hosting?'connection_failed':'host_left','Online connection closed.')});
 }
 function first(m){
   started=true;hosting=m.type==='create';
   const name=typeof m.name==='string'?m.name.normalize('NFC').trim():'';
   if(!name||[...name].length>24||/[\p{Cc}\p{Cf}<>]/u.test(name)){fail('bad_name','Use a nickname of 1–24 characters.');return}
   registerTimeout=setTimeout(()=>fail('connection_failed','The online connection timed out.'),14000);
   try{
    if(hosting){
      g=new Gateway();
      local={send(raw){if(dialing)pending.push(raw);else received(raw)},close(){if(open)fail('expired','Room closed.')}};
      g.connect(local,'host');g.receive(local,frame({type:'create',name}));
      const welcome=JSON.parse(pending[0]||'{}');if(!CODE.test(welcome.code)){fail('connection_failed','Could not create room.');return}
      const code=welcome.code,p=new Peer(PREFIX+code,options());
      attachPeer(p,()=>{dialing=false;for(const raw of pending)received(raw);pending=[]});
      p.on('connection',dc=>{if(!open||peer!==p){dc.close();return}onRemote(dc,code)});
      sweep=setInterval(()=>{g?.sweep();if(!g)return;for(const p of g.peers.values())if(p.ws!==local && p.room)g.send(p,{type:'__host_alive'})},3000);
    }else{
      const code=typeof m.code==='string'?m.code.trim().toUpperCase():'';
      if(!CODE.test(code)){fail('not_found','Room not found.');return}
      const p=new Peer('monsoon-guest-'+crypto.randomUUID(),options());
      attachPeer(p,()=>{
        if(channel)return;
        const dc=p.connect(PREFIX+code,{label:'monsoon-v1',reliable:true,serialization:'raw'});channel=dc;
        dc.on('open',()=>{if(open){lastBeat=Date.now();dc.send(frame({type:'join',code,name}))}});
        dc.on('data',raw=>{lastBeat=Date.now();received(raw)});
        const lost=()=>{if(open)fail(welcomed?'host_left':'connection_failed',welcomed?'Host disconnected.':'Could not join room.')};
        dc.on('close',lost);dc.on('error',lost);
      });
      p.on('connection',dc=>dc.close());
      sweep=setInterval(()=>{if(welcomed&&document.visibilityState!=='hidden'&&Date.now()-lastBeat>90000)fail('host_left','Host stopped responding.')},10000)
    }
   }catch{fail('connection_failed','This browser could not start WebRTC.')}
 }
 return Object.freeze({
  isOpen:()=>open,
  poll(){const wire=events.shift()||'';queueSize-=wire.length;return wire},
  send(wire){
   if(!open||typeof wire!=='string'||wire.length>32768)return false;
   if(!started){let m;try{m=JSON.parse(wire)}catch{return false}if(!m||!['create','join'].includes(m.type))return false;first(m);return true}
   if(!welcomed)return false;
   if(hosting){if(!g||!local)return false;g.receive(local,wire);return true}
   if(!channel?.open || (channel.dataChannel?.bufferedAmount||0)>262144)return false;
   try{channel.send(wire);return true}catch{fail('host_left','Host disconnected.');return false}
  },
  close(){if(open){open=false;closeChannels()}events=[];queueSize=0}
 })
}
window.MonsoonPeer=Object.freeze({create:makeTransport,version:1});
