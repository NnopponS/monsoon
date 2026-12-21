// Two isolated browser peers exercise the real exported bridge, without Godot rendering.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const root=path.resolve(process.argv[2]),out=process.argv[3];
const local=process.env.CH1_LOCAL_SIGNAL==='1';
const signal={host:'127.0.0.1',port:19001,path:'/peer',stunPort:19002};
const report={mode:local?'local':'public',hostRegistered:false,guestJoined:false,bothReceivedStart:false};
const serve=http.createServer((req,res)=>{
  if(req.url==='/'){res.writeHead(200,{'Content-Type':'text/html'});res.end('<!doctype html><script type="module" src="/online/peer/bridge.mjs"></script>');return;}
  const urls=new Set(['/online/peer/bridge.mjs','/online/peer/authority.mjs','/online/peer/vendor/peerjs.min.js']);
  if(!urls.has(req.url)){res.writeHead(404);res.end();return;}
  res.writeHead(200,{'Content-Type':'text/javascript'});fs.createReadStream(path.join(root,req.url)).pipe(res);
});
(async()=>{
  await new Promise((res,rej)=>serve.once('error',rej).listen(0,'127.0.0.1',res));
  const browser=await chromium.launch({headless:true,executablePath:process.env.CHROMIUM_PATH||undefined,args:local?['--allow-loopback-in-peer-connection','--disable-features=WebRtcHideLocalIpsWithMdns']:[]});
  try{
    const pages=[], sockets=[];
    for(let i=0;i<2;i++){
      const ctx=await browser.newContext();
      if(local)await ctx.addInitScript(conf=>{window.__MONSOON_TEST_SIGNAL__=conf;},signal);
      const p=await ctx.newPage(), opened=new Set();
      sockets.push(opened);
      p.on('websocket', ws=>opened.add(new URL(ws.url()).host));
      await p.goto('http://127.0.0.1:'+serve.address().port+'/');
      await p.waitForFunction(()=>window.MonsoonPeer?.version===1,undefined,{timeout:9000});
      await p.evaluate(local=>{if(Boolean(window.__MONSOON_TEST_SIGNAL__)!==local)throw Error('Unexpected signaling configuration');window.t=window.MonsoonPeer.create();},local);
      pages.push(p);
    }
    const [host,guest]=pages;
    const send=(p,m)=>p.evaluate(m=>{if(!window.t.send(JSON.stringify(m))) throw Error('Transport closed');},m);
    const receive=(p,t)=>p.evaluate(async type=>{
      const limit=performance.now()+18000;
      while(performance.now()<limit){
        for(let wire;wire=window.t.poll();){
          const m=JSON.parse(wire);
          if(m.type==='error') throw Error('Room protocol: '+m.code);
          if(m.type===type)return m;
        }
        await new Promise(res=>setTimeout(res,50));
      }
      throw Error('Timed out receiving '+type);
    },t);
    await send(host,{type:'create',name:'Signal check'});const welcome=await receive(host,'welcome');report.hostRegistered=true;
    await send(guest,{type:'join',code:welcome.code,name:'Guest check'});
    const joined=await receive(guest,'welcome');if(joined.players.length!==2)throw Error('Roster did not contain two participants');
    report.guestJoined=true;
    await send(host,{type:'start'});await Promise.all(pages.map(p=>receive(p,'start')));report.bothReceivedStart=true;
    const expected=local?'127.0.0.1:'+signal.port:'0.peerjs.com';
    report.signaling=sockets.map(s=>[...s]);
    if(!sockets.every(s=>s.has(expected)))throw Error('Missing expected signaling in one browser');
  }finally{await browser.close();}
})().catch(e=>{report.error=String(e.message).slice(0,220);process.exitCode=1;}).finally(()=>{
  serve.close();fs.writeFileSync(out,JSON.stringify(report,null,2)+'\n');console.log(report);
});
