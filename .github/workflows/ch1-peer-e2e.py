"""Real Godot UI, two isolated browser profiles, actual WebRTC connection/data-channel stats."""
import asyncio,os,time,json,pathlib,tempfile,sys
from urllib.parse import urlsplit,urlunsplit,parse_qsl,urlencode
from playwright.async_api import TimeoutError as PlaywrightTimeoutError, async_playwright
ROOT=pathlib.Path(__file__).resolve().parent;OUT=pathlib.Path(tempfile.mkdtemp(prefix="rtc-",dir=os.environ.get("CH1_EVIDENCE",ROOT)))
URL=sys.argv[1];label=sys.argv[2] if len(sys.argv)>2 else "local-signal";timeline=[];errors=[]
def log(ev,**v):
 rec=dict(seconds=round(time.monotonic()-T,2),phase=ev,**v);timeline.append(rec);print(ev, v,flush=True);(OUT/"events.json").write_text(json.dumps(timeline,ensure_ascii=False,indent=2))
def url(**kw):
 u=urlsplit(URL);return urlunsplit(u._replace(query=urlencode(dict(parse_qsl(u.query),playtest="1",**kw))))
# Passive instrumentation only. The app uses the native constructor and native unmodified DataChannels.
OBS="""(() => {
const pcs=[],witness=new WeakMap();const Native=window.RTCPeerConnection;
function observe(dc,pc){const st={label:dc.label,rxBytes:0,rxMessages:0};witness.get(pc).push(st);dc.addEventListener('message',e=>{const v=e.data; st.rxBytes+=typeof v==="string"?new TextEncoder().encode(v).byteLength:(v?.byteLength??v?.size??0);st.rxMessages++;});}
window.RTCPeerConnection=new Proxy(Native,{construct(t,a,n){const p=Reflect.construct(t,a,n);pcs.push(p);witness.set(p,[]);p.addEventListener('datachannel',e=>observe(e.channel,p));
const create=p.createDataChannel.bind(p);p.createDataChannel=(...args)=>{const dc=create(...args);observe(dc,p);return dc};return p;}});
window.__qaRtcStats=async()=>Promise.all(pcs.map(async p=>{const records=await p.getStats(),channels=[],pairs=[];
records.forEach(r=>{if(r.type==='data-channel')channels.push({state:r.state,bytesSent:r.bytesSent,bytesReceived:r.bytesReceived,messagesSent:r.messagesSent,messagesReceived:r.messagesReceived});
if(r.type==='candidate-pair'&&r.state==='succeeded')pairs.push({bytesSent:r.bytesSent,bytesReceived:r.bytesReceived,localType:records.get(r.localCandidateId)?.candidateType,remoteType:records.get(r.remoteCandidateId)?.candidateType})});
return {connection:p.connectionState,ice:p.iceConnectionState,channels,pairs,observed:witness.get(p)}}));
})();"""
async def run():
 browsers=[];pages=[];sockets=[]
 async with async_playwright() as pw:
  # Contexts have different browser storage, canvas sessions, and RTC peers. A single
  # browser shares its GPU process and reliably resolves same-runner ICE candidates.
  b=await pw.chromium.launch(executable_path=os.environ.get("CHROME_BIN") or os.environ["CHROMIUM_PATH"],args=["--no-sandbox","--disable-dev-shm-usage","--enable-unsafe-swiftshader","--use-angle=swiftshader","--num-raster-threads=2","--disable-background-timer-throttling","--disable-renderer-backgrounding","--disable-backgrounding-occluded-windows"])
  browsers.append(b)
  async def client(u):
   ctx=await b.new_context(viewport={"width":640,"height":360},device_scale_factor=1);await ctx.add_init_script(OBS);await ctx.grant_permissions(["clipboard-read","clipboard-write"])
   if os.environ.get("PEER_QA_INIT"):await ctx.add_init_script(os.environ["PEER_QA_INIT"])
   p=await ctx.new_page();pages.append(p);socket_origins=set();sockets.append(socket_origins)
   p.on("websocket",lambda w:socket_origins.add(urlsplit(w.url).hostname))
   p.on("pageerror",lambda e:errors.append(str(e)))
   p.on("console",lambda m:print("ENGINE",m.text[:120],flush=True) if m.type=="error" or "Godot Engine" in m.text else None)
   await p.goto(u,wait_until="domcontentloaded",timeout=55000)
   await p.wait_for_function("!!window.monsoonReadOnly?.online",polling=300,timeout=130000);return p
  async def wait(p,expr,ms=60000):
   await p.wait_for_function("()=>{const d=window.monsoonReadOnly;return !!d&&("+expr+")}",polling=300,timeout=ms)
  async def click(p,key,menu=False):
   await p.bring_to_front()
   xy=await p.evaluate("""([k,menu])=>{const d=window.monsoonReadOnly,r=document.querySelector("canvas").getBoundingClientRect();
   const b=menu?d.opts.find(v=>v[0].includes(k))?.slice(1):d.online?.controls?.[k];return b&&[r.left+b[0]*r.width/d.size[0],r.top+b[1]*r.height/d.size[1]]}""",[key,menu]);assert xy,(key,await p.evaluate('window.monsoonReadOnly?.page'));await p.mouse.click(*xy)
  async def shot(p,name):await p.screenshot(path=OUT/name,timeout=45000)
  try:
   log("build",kind=label,url=urlsplit(URL).path)
   host=await client(url());log("host-title");await click(host,"ออนไลน์",True)
   await wait(host,"d.page==='online'")
   await asyncio.sleep(.4)
   log("opened-lobby",debug=await host.evaluate("({ui:monsoonReadOnly.online, opts:monsoonReadOnly.opts.map(o=>o[0]), bridge:!!window.MonsoonPeer})"))
   await shot(host,"00-before-create.png")
   await wait(host,"d.page==='online' && !!d.online.controls.nickname",18000)
   await click(host,"nickname");await host.keyboard.type("Ton");await click(host,"create")
   await wait(host,"d.online.count===1 && d.online.host && d.online.room_code.length===6",90000)
   code=await host.evaluate("window.monsoonReadOnly.online.room_code");log("host-created")
   await click(host,"share");await asyncio.sleep(.45)
   text=await host.evaluate("async()=>{try {return await navigator.clipboard.readText()} catch(e){return ''}}")
   if text:
    actual=urlsplit(text);assert actual.scheme in ["https","http"] and actual.path==urlsplit(URL).path and dict(parse_qsl(actual.query))=={"room":code},(actual.path,actual.query);log("real-share-invite-path-confirmed",path=actual.path,clean_query=True)
   else:log("clipboard-not-readable-no-invite-shape-claim")

   # A PeerJS host must remain active to receive signaling and accept game data.
   guest=await client(url(room=code.lower()))
   await wait(guest,"d.page==='online' && !!d.online.controls.join");log("guest-invite")
   await click(guest,"nickname");await guest.keyboard.type("Fon");await click(guest,"join")
   log("guest-clicked-join")
   try:
    for p in [guest,host]:await wait(p,"d.online.count===2 && d.online.room_code.length===6",55000)
   except PlaywrightTimeoutError:
    for i,p in enumerate([host,guest]):
     try:
      detail=await asyncio.wait_for(p.evaluate('async()=>({state:window.monsoonReadOnly?.online, transport:await window.__qaRtcStats()})'),10)
      log("connection-timeout-evidence",seat=i,detail=detail,origins=sorted(sockets[i]))
     except Exception as e:log("connection-diagnostics-unavailable",seat=i,cause=type(e).__name__)
    raise
   if label=="public-signal":
    assert all("0.peerjs.com" in origins for origins in sockets),sockets
   log("both-seated",public_signaling=label=="public-signal",signaling_origins=[sorted(s) for s in sockets])
   for n,p in enumerate([host,guest]):await shot(p,f"0{n+1}-lobby.png")
   await click(host,"start")
   for p in [host,guest]:await wait(p,"d.page==='p00' && d.online.status==='playing'",90000)
   log("synchronized-start")
   await click(host,"เปิดซอง",True)
   await wait(guest,"d.opts.some(o=>o[0].includes('รับสาย'))",60000)
   log("guest-synchronized-story-choice")
   stats=await asyncio.gather(*[p.evaluate('window.__qaRtcStats()') for p in [host,guest]])
   (OUT/"webrtc-stats.json").write_text(json.dumps(stats,indent=2))
   for client_info in stats:
    assert any(pc["connection"]=="connected" and (any(x["state"]=="open" and x["bytesSent"]>0 and x["bytesReceived"]>0 for x in pc["channels"]) or any(w["rxMessages"]>0 and w["rxBytes"]>0 for w in pc["observed"])) for pc in client_info),client_info
   log("real-data-channel-bytes",stats=stats)
   for i,p in enumerate([host,guest]):await shot(p,f"0{i+3}-opening.png")
   if os.environ.get("RTC_MARKET")=="1":
    for action, next_text in [("รับสาย","เปิดม้วนที่ไม่มีชื่อ"),("เปิดม้วนที่ไม่มีชื่อ","หยุดเทป"),("หยุดเทป","หยิบเครื่อง"),("หยิบเครื่อง","ออกเดินทาง")]:
     if action=="หยุดเทป":
      # The clue sequence gates this action in simulation time, not wall time.
      # Reuse the ordinary click only while the original option remains visible.
      limit=time.monotonic()+45
      while True:
       if await host.evaluate("(label)=>window.monsoonReadOnly.opts.some(o=>o[0].includes(label))",next_text):break
       assert time.monotonic()<limit,"The unsigned-tape control never advanced in 45 seconds"
       await click(host,action,True)
       try:
        await wait(host,"d.opts.some(o=>o[0].includes("+json.dumps(next_text)+"))",2200)
        break
       except PlaywrightTimeoutError:pass
     else:await click(host,action,True)
     for p in [host,guest]:await wait(p,"d.opts.some(o=>o[0].includes("+json.dumps(next_text)+"))",60000)
     log("opening-action-confirmed",action=action)
    await click(host,"ออกเดินทาง",True)
    for p in [host,guest]:await wait(p,"d.page==='' && d.online.peers===1",90000)
    await shot(guest,"05-guest-market.png");log("market-both-and-remote-actor")
   await guest.bring_to_front()
   await host.close(run_before_unload=True);log("host-tab-closed")
   await wait(guest,"d.page==='cover' && d.online.status==='idle'",115000)
   log("host-tab-closed-guest-returned-to-title");await shot(guest,"06-after-host-left.png")
  finally:
   for i,p in enumerate(pages):
    try:
     d=await asyncio.wait_for(p.evaluate('window.monsoonReadOnly ? {ui:monsoonReadOnly.online, opts:monsoonReadOnly.opts, page:monsoonReadOnly.page, status:monsoonReadOnly.online?.status, count:monsoonReadOnly.online?.count}:null'),4)
     (OUT/f"last-state-{i}.json").write_text(json.dumps(d))
    except:pass
    try:await asyncio.wait_for(shot(p,f"last-screen-{i}.png"),8)
    except:pass
   (OUT/"errors.json").write_text(json.dumps(errors))
   for b in browsers:
    try:await asyncio.wait_for(b.close(),5)
    except:pass
   print("Evidence",OUT,flush=True)
T=time.monotonic();asyncio.run(run())
