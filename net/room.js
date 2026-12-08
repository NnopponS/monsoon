/* The Last Night: Monsoon. Invite-only, host-authoritative browser data transport.
 * PeerJS 1.5.5, locally bundled. No signaling or ICE until Host or Join.
 * The game owns per-action legality; this bridge owns trust direction, seats & limits. */
(() => {
  "use strict";
  const V = 3, PREFIX = "lnm-party-v3-", LABEL = "monsoon-v3";
  const ABC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789", CODE = /^[A-HJ-NP-Z2-9]{6}$/, SEAT = /^p[1-3]$/;
  const HOST = new Set(["world","hurt","finish","notice","cinema","case_state"]);
  const GUEST = new Set(["pose","use","fire","kit","respawn","hello_role","cinema_vote","case_step"]);
  const BUDGET = {pose: 15, use: 5, fire: 7, kit: 8, respawn: 3, hello_role: 3, world: 12, hurt: 16, finish: 3, notice: 8, cinema: 6, cinema_vote: 3, case_step: 8, case_state: 14};
  const CANDIDATE_MS = 45000, SIGNAL_MS = 55000;
  const MAX = 32 * 1024, enc = new TextEncoder(), BLOCK = new Set(["__proto__", "constructor", "prototype"]);
  let lastStatus = "";
  let owner = null, state = "idle", host = false, code = "", me = "", epoch = "", size = 0, timer = 0;
  const HEX=/^[a-f0-9]{32}$/;
  const KEY="monsoon-seat-v3";
  let held=new Map(), retryTimer=0;
  const seatFor = room => {
    try{const v=JSON.parse(sessionStorage.getItem(KEY)||"{}");return v.code===room && HEX.test(v.r) && HEX.test(v.z)?v:null;}
    catch(_){return null;}
  };
  const remember = v => {
    try{v?sessionStorage.setItem(KEY,JSON.stringify(v)):sessionStorage.removeItem(KEY);}catch(_){}
  };
  let members = new Map(), peers = new Set(), upstream = null, queue = [], collisions = 0, rejects = 0;
  const initialRoom = () => normalize(new URL(location.href).searchParams.get("room"));
  function normalize(v) {v = typeof v === "string" ? v.trim().toUpperCase() : ""; return CODE.test(v) ? v : "";}
  function token() {return Array.from(crypto.getRandomValues(new Uint8Array(16)), n => n.toString(16).padStart(2,"0")).join("");}
  function freshCode() {return Array.from(crypto.getRandomValues(new Uint8Array(6)), n => ABC[n % 32]).join("");}
  function clearPeer(c) {try { c.close(); } catch (_) {}}
  function push(k,s,d) {
    // Slow background tabs need the latest position/world, not stale animation frames.
    if (k === "pose" || k === "world") {
      for (let i = queue.length-1; i >= 0; --i) {
        const old = queue[i]; if (old.k !== "pose" && old.k !== "world") break;
        if (old.k === k && old.s === s) {queue[i] = {k,s,d}; return;}
      }
    }
    if (queue.length >= 128) {const old = queue.findIndex(m => m.k === "pose" || m.k === "world"); if (old >= 0) queue.splice(old,1); else queue.shift();}
    queue.push({k,s,d});
  }
  const say = message => {lastStatus=message;push("_status","",{message});};
  function disconnect(next = "idle", message = "", forget = false) {
    const old = owner; owner = null;
    clearTimeout(timer);clearTimeout(retryTimer);timer=0;retryTimer=0;
    peers.forEach(e => {clearTimeout(e.wait); clearPeer(e.c);}); peers.clear(); members.clear(); held.clear(); upstream = null;
    if (old) {try {old.destroy();} catch (_) {}}
    state = next; host = false; size = 0; me = ""; epoch = ""; rejects = 0;
    if (forget) code = "";
    if (message) say(message);
  }
  const fail = msg => disconnect("failed",msg);
  const open = () => state === "open" || state === "connected";
  const link = () => {
    if (!open() || !CODE.test(code)) return "";
    const u = new URL(location.href); u.search = ""; u.hash = ""; u.searchParams.set("room",code); return u.href;
  };
  function okData(d,depth=0,walk={n:0}) {
    if (++walk.n > 3200 || depth > 8) return false;
    if (d === null || typeof d === "boolean") return true;
    if (typeof d === "number") return Number.isFinite(d) && Math.abs(d) < 1e15;
    if (typeof d === "string") return d.length <= 1024;
    if (Array.isArray(d)) return d.length <= 180 && d.every(e => okData(e,depth+1,walk));
    if (!d || typeof d !== "object" || Object.getPrototypeOf(d) !== Object.prototype) return false;
    const ks = Object.keys(d); return ks.length <= 100 && ks.every(k=>k.length>0 && k.length<=64 && !BLOCK.has(k) && okData(d[k],depth+1,walk));
  }
  function bucket(e,k,rate) {
    const t = performance.now()/1000, b = e.buckets[k] || [rate*2,t];
    b[0] = Math.min(rate*2, b[0]+Math.max(0,t-b[1])*rate); b[1] = t;
    e.buckets[k] = b; if (b[0]<1) return false; --b[0]; return true;
  }
  function write(e,obj) {
    if (!e?.c.open) return false;
    try {
      const str = JSON.stringify(obj);
      if (str.length>MAX || enc.encode(str).length>MAX) return false;
      const chan = e.c.dataChannel;
      if (chan && chan.bufferedAmount > 256*1024) return false;
      e.c.send(str); return true;
    } catch (_) {return false;}
  }
  function packet(e,type,k,d) {
    const q = e.tx+1;
    if (!write(e,{v:V,t:type,z:epoch,n:q,k,d})) return false;
    e.tx=q; return true;
  }
  function membership() {
    size = 1 + members.size;
    members.forEach(e => packet(e,"count","",{n:size}));
    say("Signal room "+code+" · "+size+"/4");
  }
  function forgetConn(e) {
    if (!peers.delete(e)) return;
    clearTimeout(e.wait);
    if (host) {
      if(e.seat && members.get(e.seat)===e){
        members.delete(e.seat);
        if(!e.graceful){
          const h={r:e.resume,expires:performance.now()+75000};
          held.set(e.seat,h);
          setTimeout(()=>{if(held.get(e.seat)===h){held.delete(e.seat);push("seat_expired",e.seat,{});}},75000);
        }
        push("peer_left",e.seat,{reserved:!e.graceful});membership();
      }
    }else if(e===upstream){
      upstream=null;
      const lostRoom=code;
      if(state==="connected"&&seatFor(lostRoom)){
        disconnect("reconnecting","Connection lost. Recovering your seat…");
        retryTimer=setTimeout(()=>start(false,lostRoom,0,true),1250);
      }else if(state!=="leaving"){
        disconnect("closed","Could not connect to the host. Retry or return to the title.");
        push("host_left","host",{});
      }
    }
  }
  function stop(e) {clearPeer(e.c); forgetConn(e);}
  function reject(c,msg) {
    // Allow the channel to open solely to communicate why well-behaved clients were refused.
    if (rejects>=2) {clearPeer(c);return;}
    ++rejects;
    let done = false;
    const finished = () => {if (!done) {done=true;rejects=Math.max(0,rejects-1);clearTimeout(limit);}};
    const limit = setTimeout(()=>{finished();clearPeer(c);},4000);
    c.on("close",finished);c.on("error",finished);
    c.on("open",()=>{try {c.send(JSON.stringify({v:V,t:"reject",why:msg}));} catch (_) {}
      setTimeout(()=>{finished();clearPeer(c);},200);});
  }
  function receive(e,raw) {
    if (typeof raw !== "string" || raw.length>MAX || enc.encode(raw).length>MAX || !bucket(e,"all",48)) return stop(e);
    let m; try {m=JSON.parse(raw);} catch (_) {return stop(e);}
    if (!m || typeof m!=="object" || m.v!==V || typeof m.t!=="string") return stop(e);
    if (!e.ready) {
      if(host){
        if(m.t!=="hello"||m.room!==code||e.refused)return stop(e);
        const refuse=why=>{e.refused=true;write(e,{v:V,t:"reject",why});setTimeout(()=>stop(e),250);};
        let id="",resumed=false;
        for(const [seat,h] of held)if(performance.now()>h.expires){held.delete(seat);push("seat_expired",seat,{});}
        if(typeof m.r==="string" && HEX.test(m.r)){
          if(m.z!==epoch)return refuse("stale");
          for(const [seat,h] of held)if(h.r===m.r){id=seat;resumed=true;}
          for(const [seat,h] of members)if(h.resume===m.r){
            id=seat;resumed=true;members.delete(seat);stop(h);break;
          }
          if(!resumed)return refuse("expired");
        }else id=["p1","p2","p3"].find(n=>!held.has(n)&&!members.has(n))||"";
        if(!id)return refuse("full");
        held.delete(id);clearTimeout(e.wait);
        e.seat=id;e.resume=token();e.ready=true;members.set(id,e);
        if(!write(e,{v:V,t:"welcome",z:epoch,id,n:1+members.size,resumed,r:e.resume}))return stop(e);
        push("peer_joined",id,{resumed});membership();return;
      }
      if(m.t==="reject"){
        if(m.why==="expired"||m.why==="stale")remember(null);
        const errors={full:"Room full: all four places are taken or reserved.",expired:"Your old seat expired. Join again for a new seat.",stale:"This invite now points to a different expedition. Join again to start fresh."};
        return fail(Object.hasOwn(errors,m.why)?errors[m.why]:"Room not compatible. Refresh to use the same game version.");
      }
      if(m.t!=="welcome"||!SEAT.test(m.id)||typeof m.z!=="string"||!HEX.test(m.z)||typeof m.r!=="string"||!HEX.test(m.r)||typeof m.resumed!=="boolean"||!Number.isInteger(m.n)||m.n<2||m.n>4)return stop(e);
      clearTimeout(e.wait);clearTimeout(timer);epoch=m.z;e.ready=true;me=m.id;size=m.n;state="connected";
      remember({code,z:epoch,r:m.r});
      push("joined","host",{id:me,resumed:m.resumed});
      say((m.resumed?"Seat recovered":"Connected")+" · "+size+"/4");return;
    }
    if (m.z!==epoch || !Number.isSafeInteger(m.n) || m.n!==e.rx+1) return stop(e);
    e.rx=m.n;
    if(m.t==="bye"){
      if(host){e.graceful=true;stop(e);}
      else {remember(null);disconnect("closed","The host closed the expedition.");push("host_left","host",{});}
      return;
    }
    if (!host && m.t==="count" && Number.isInteger(m.d?.n) && m.d.n>=2 && m.d.n<=4) {size=m.d.n;say("Connected · "+size+"/4");return;}
    if (m.t!=="game" || typeof m.k!=="string" || !(host?GUEST:HOST).has(m.k) || !m.d || Array.isArray(m.d) || typeof m.d!=="object" || !okData(m.d)) return stop(e);
    if (host && (!e.seat || members.get(e.seat)!==e)) return stop(e);
    if (host && raw.length>3072) return stop(e);
    if (!bucket(e,m.k,BUDGET[m.k])) return;
    push(m.k,host?e.seat:"host",m.d);
  }
  function bind(c,seat="") {
    const p=owner;
    const e={c,seat,resume:"",graceful:false,refused:false,ready:false,tx:0,rx:0,buckets:Object.create(null),wait:0};
    peers.add(e);if (!host) upstream=e;
    e.wait=setTimeout(()=>{if (owner!==p) return;if (!host) fail("No direct connection. Try another network, retry, or continue solo.");else stop(e);},CANDIDATE_MS);
    c.on("data",r=>{if (owner===p && peers.has(e)) receive(e,r);});
    c.on("open",()=>{if(owner===p && !host){const prior=seatFor(code);write(e,{v:V,t:"hello",room:code,z:prior?.z||"",r:prior?.r||""});}});
    c.on("close",()=>{if(owner===p)forgetConn(e);});
    c.on("error",()=>{if(owner===p)stop(e);});
    return e;
  }
  function start(asHost,requested,attempt=0,resuming=false) {
    // No peer/signaling IDs or session tokens in the URL; the room code is only a locator.
    disconnect("idle","",true);queue=[];
    if (!globalThis.Peer || !globalThis.RTCPeerConnection || !globalThis.crypto?.getRandomValues) {fail("Browser co-op is unavailable. Open this page over HTTPS or play solo.");return;}
    const next=asHost?freshCode():normalize(requested);
    if (!next) {fail("Enter a six-character invite code.");return;}
    host=asHost;code=next;state=asHost?"hosting":resuming?"rejoining":"joining";collisions=attempt;
    if (host) epoch=token();
    say(asHost?"Opening a four-player room…":"Calling room "+code+"…");
    const options={debug:0,config:{iceServers:[{urls:"stun:stun.l.google.com:19302"}]}};
    let p;
    try {p=new Peer(asHost?PREFIX+code:PREFIX+"guest-"+token(), options);}
    catch (_) {fail("WebRTC is unavailable in this browser. Try a current browser or play solo.");return;}
    owner=p;
    timer=setTimeout(()=>{if(owner===p&&!open())fail("Could not reach the room. Check the connection, retry, or play solo.");},SIGNAL_MS);
    p.on("open",()=>{
      if (owner!==p) return;
      if (asHost) {clearTimeout(timer);state="open";me="host";size=1+members.size;say("Room "+code+" is open · "+size+"/4");}
      else if(!upstream && !open()) {
        const c=p.connect(PREFIX+code,{label:LABEL,reliable:true,serialization:"raw"});
        if(c)bind(c);else fail("Host unavailable. Check the code and try again.");
      }
    });
    p.on("connection",c=>{
      if (owner!==p || !asHost || state!=="open") {clearPeer(c);return;}
      if (c.label!==LABEL || c.serialization!=="raw" || !c.reliable) {reject(c,"version");return;}
      // Negotiate one bounded queue before admitting seats; valid resumptions can reclaim reserved seats.
      if(peers.size>=7 || [...peers].some(e=>e.c.peer===c.peer)){reject(c,"full");return;}
      bind(c);
    });
    p.on("error",err=>{
      if(owner!==p)return;
      const type=err?.type;
      if (asHost && state==="hosting" && type==="unavailable-id" && collisions<3) {start(true,"",collisions+1);return;}
      // An unreachable guest must never tear down the whole host and other live guests.
      if (open() && asHost && (type==="peer-unavailable" || type==="webrtc")) {say("One player could not connect. The room remains open.");return;}
      if (open() && type==="network") {say("Signaling is offline; established players may continue.");return;}
      if(type==="webrtc" && upstream)return; // a valid ICE pair may still connect
      fail(type==="peer-unavailable"?"No host found on this game version. Check the code. For an older room, update both games and create a new invite.":"Connection failed. The signaling service or this network may be unavailable.");
    });
    let discoveryTries=0, discoveryRetry=0;
    p.on("open",()=>{discoveryTries=0;clearTimeout(discoveryRetry);});
    p.on("disconnected",()=>{
      if(owner!==p || !open())return;
      say("Signaling interrupted. Existing connected players may continue.");
      clearTimeout(discoveryRetry);
      if(discoveryTries++>=3)return;
      discoveryRetry=setTimeout(()=>{
        if(owner===p && open() && p.disconnected && !p.destroyed){try{p.reconnect();}catch(_){}}
      },1600*discoveryTries);
    });
    p.on("close",()=>{if(owner===p)fail("Room connection closed. Start again or play solo.");});
  }
  function send(kind,json,target=""){
    if(!open() || !(host?HOST:GUEST).has(kind) || typeof json!=="string" || json.length>(host?MAX:2048)) return false;
    let obj;try{obj=JSON.parse(json);}catch(_){return false;}
    if(!obj || typeof obj!=="object" || Array.isArray(obj) || !okData(obj))return false;
    if(!host)return (!target || target==="host") && packet(upstream,"game",kind,obj);
    if(target)return members.has(target) && packet(members.get(target),"game",kind,obj);
    let ok=true;members.forEach(e=>{if(!packet(e,"game",kind,obj))ok=false;});return ok;
  }
  async function copyLink(){
    const url=link();if(!url){say("Open or join a room first.");return;}
    try{await navigator.clipboard.writeText(url);say("Invite link copied.");return;}catch(_){}
    try{
      const t=document.createElement("textarea");t.value=url;t.style.position="fixed";t.style.opacity="0";document.body.appendChild(t);t.select();
      const ok=document.execCommand("copy");t.remove();if(ok){say("Invite link copied.");return;}
    }catch(_){}
    say("Clipboard unavailable. Share room code "+code+" instead.");
  }
  globalThis.MonsoonRoom = Object.freeze({
    hostRoom:()=>start(true,""), joinRoom:v=>start(false,v),send,copyLink,
    leave:()=>{
      remember(null);
      if(open()){
        if(host)members.forEach(e=>packet(e,"bye","",{}));else packet(upstream,"bye","",{});
        state="leaving";const p=owner;
        setTimeout(()=>{if(owner===p)disconnect("idle","Room closed.",true);},220);
      }else disconnect("idle","Room closed.",true);
    },
    statusText:()=>lastStatus,stateName:()=>state,isHost:()=>host,online:open,selfId:()=>me,count:()=>size,
    inviteCode:()=>code||initialRoom(),inviteLink:link,
    poll:()=>queue.length ? JSON.stringify(queue.splice(0,64)) : ""
  });
  addEventListener("pagehide",()=>disconnect("idle","",true));
})();
