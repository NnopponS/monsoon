/* Real browser input only. ?playtest=1 enables a read-only status snapshot. */
const assert=require('node:assert/strict'), fs=require('node:fs'),path=require('node:path'),http=require('node:http')
const {chromium}=require('playwright')
const root=path.resolve(process.argv[2]||'build/web'), evidence=process.env.EVIDENCE_DIR||path.resolve('build/evidence')
const width=Number(process.env.BROWSER_WIDTH||1280), height=Math.round(width*9/16)
const hosted=process.env.GAME_URL, touch=process.argv.includes('--touch') || process.env.DEVICE==='touch', requireIntro=process.argv.includes('--cinematic'), roadOnly=process.argv.includes('--road-proof-only'), roadProof=process.argv.includes('--road-proof')||roadOnly
const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.png':'image/png','.pck':'application/octet-stream'}
function staticSite(req,res){const url=new URL(req.url,'http://localhost');const prefix='/the-last-night/'
 if(!url.pathname.startsWith(prefix)){res.writeHead(404).end();return}
 const name=url.pathname.slice(prefix.length)||'index.html'
 if(!/^(?:[A-Za-z0-9._-]+|net\/[A-Za-z0-9._-]+)$/.test(name)||name.includes('..')||!fs.existsSync(path.join(root,name))){res.writeHead(404).end();return}
 const f=path.join(root,name)
 res.writeHead(200,{'Content-Type':mime[path.extname(f)]||'application/octet-stream','Cache-Control':'no-store'})
 fs.createReadStream(f).pipe(res)
}
const snap=p=>p.evaluate(()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null'))
const waitStatus=(p,fn,arg,timeout=25000)=>p.waitForFunction(fn,arg,{polling:160,timeout})
const expectScene=(p,...scenes)=>waitStatus(p,choices=>choices.includes(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen),scenes,65000)
async function logicalXY(p,x,y){
 const b=await p.locator('canvas').boundingBox()
 assert(b&&b.width>0&&b.height>0,'visible engine canvas')
 const scale=Math.min(b.width/1280,b.height/720)
 return [b.x+(b.width-scale*1280)/2+x*scale,b.y+(b.height-scale*720)/2+y*scale]
}
function controlPoint(state,key,fallback){
 const found=state?.[key]
 return Array.isArray(found)&&found.length===2&&found.every(Number.isFinite)&&found[0]>1&&found[1]>1?found:fallback
}
async function walkTo(p,point,radius=2.8){
 const pressed=new Set()
 try{
  for(let attempt=0;attempt<80;attempt++){
   const a=await snap(p), dx=point[0]-a.x, dz=point[1]-a.z
   if(Math.hypot(dx,dz)<radius)return a
   const c=Math.cos(a.heading), s=Math.sin(a.heading)
   const localX=c*dx-s*dz, localZ=c*dz+s*dx
   const desired=new Set()
   if(Math.abs(localX)>.24*Math.hypot(dx,dz))desired.add(localX<0?'a':'d')
   if(Math.abs(localZ)>.24*Math.hypot(dx,dz))desired.add(localZ<0?'w':'s')
   for(const k of [...pressed])if(!desired.has(k)){await p.keyboard.up(k);pressed.delete(k)}
   for(const k of desired)if(!pressed.has(k)){await p.keyboard.down(k);pressed.add(k)}
   await p.waitForTimeout(110)
  }
  throw new Error('Failed to walk to tested landmark: '+JSON.stringify(await snap(p)))
 }finally{for(const k of pressed)await p.keyboard.up(k)}
}

// Observe real WebAudio master PCM before any device mute. The silent analyzer
// branch neither resumes contexts nor alters the game's output or state.
function installAudioProbe(){
 const native=AudioNode.prototype.connect
 const nodes=[]
 AudioNode.prototype.connect=function(target,...ports){
  const output=native.call(this,target,...ports)
  if(target instanceof AudioDestinationNode&&!nodes.some(a=>a.source===this)){
   try{
    const analyser=this.context.createAnalyser()
    analyser.fftSize=2048
    const sink=this.context.createGain();sink.gain.value=0
    native.call(this,analyser);native.call(analyser,sink);native.call(sink,target)
    nodes.push({source:this,analyser,sink})
   }catch{}
  }
  return output
 }
 window.__browserPcmProbe=()=>nodes.map(({source,analyser})=>{
  const signal=new Float32Array(analyser.fftSize);analyser.getFloatTimeDomainData(signal)
  let square=0, peak=0
  for(const sample of signal){square+=sample*sample;peak=Math.max(peak,Math.abs(sample))}
  return {context:source.context.state,rate:source.context.sampleRate,rms:Math.sqrt(square/signal.length),peak}
 })
}
async function capture(cdp,name){
 const {data}=await cdp.send('Page.captureScreenshot',{format:'png',fromSurface:true,captureBeyondViewport:false})
 const bytes=Buffer.from(data,'base64')
 assert(bytes.length>3000,'rendered browser screenshot')
 fs.writeFileSync(path.join(evidence,name),bytes)
 if(process.env.BROWSER_LOG)console.log('Captured',name,bytes.length+' bytes')
}
async function testBrowser(){
 fs.mkdirSync(evidence,{recursive:true})
 const svc=http.createServer(staticSite);await new Promise(r=>svc.listen(0,'127.0.0.1',r))
 let browser
 try{
 const target=new URL(hosted||'http://127.0.0.1:'+svc.address().port+'/the-last-night/');target.searchParams.set('playtest','1')
 const url=target.href
 browser=await chromium.launch({headless:true,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 const ctx=await browser.newContext(touch?{viewport:{width:844,height:390},hasTouch:true,isMobile:true,deviceScaleFactor:1}:{viewport:{width,height}})
 const p=await ctx.newPage(), errors=[], responses=[]
 p.setDefaultTimeout(95000)
 const cdp=await ctx.newCDPSession(p)
 await p.addInitScript(installAudioProbe)
 p.on('pageerror',e=>errors.push(e.message))
 p.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call|Aborted\(|RuntimeError|out of memory|ERROR:/.test(m.text()))errors.push(m.text()); if(process.env.BROWSER_LOG)console.log(m.type(),m.text().slice(0,350))})
 p.on('response',r=>{if(/\.(wasm|pck|js)(\?|$)/.test(r.url()))responses.push([r.status(),r.url().split('/').pop()])})
 await p.goto(url,{waitUntil:'domcontentloaded'})
 try {
 if(process.env.BROWSER_LOG){await p.waitForTimeout(1500);console.log('BOOT DIAG',await p.evaluate(()=>[location.href,document.querySelector('#status')?.innerText,typeof window.__OHMYGAME_PLAYTEST__,window.__LAST_NIGHT_TEST_STATE__?.slice(0,450)]).catch(e=>String(e)))}
 await expectScene(p,'title')
 if(!roadOnly)await capture(cdp,touch?'05-touch-title.png':'01-title.png')
 const startButton=controlPoint(await snap(p),'start_button_center',[340,334])
 const xy=await logicalXY(p,...startButton)
 if(touch)await p.touchscreen.tap(...xy);else await p.mouse.click(...xy)
 await expectScene(p,'cinematic','play')
 const first=await snap(p), scenes=['title','new expedition']
 const hasCinematic=first.screen==='cinematic'
 if(requireIntro)assert(hasCinematic,'new expedition should enter Godot cinematic')
 if(hasCinematic){
   if(!roadOnly&&first.intro_elapsed!=null){
    await waitStatus(p,()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.intro_elapsed>=1.3,null,120000)
   }else if(!roadOnly)await p.waitForTimeout(2000)
   if(!roadOnly)await capture(cdp,touch?'07-touch-intro.png':'00-intro-cinematic.png')
   const beforeSkip=await snap(p);assert.equal(beforeSkip.screen,'cinematic');assert(beforeSkip.intro_elapsed<16,'skipped before natural ending')
   if(touch)await p.touchscreen.tap(...await logicalXY(p,1215,24))
   else await p.keyboard.press('Space')
   await expectScene(p,'play')
   scenes.push(touch?'touch cinematic skip':'cinematic and Space skip')
 }
 if(touch){
   const origin=await snap(p)
   await capture(cdp,'06-touch-field.png')
   const position=async(x,y)=>{const [xx,yy]=await logicalXY(p,x,y);return {x:xx,y:yy,id:1}}
   // ThumbPad sits 16–107px from the left and 20–120px above the logical bottom.
   await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[await position(62,650)]})
   await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[await position(62,613)]})
   try{await p.waitForFunction(z=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__).z<z-0.7,origin.z,{timeout:23000})}
   finally{await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})}
   const moved=await snap(p)
   assert.equal(errors.length,0,errors.join('\n'))
   fs.writeFileSync(path.join(evidence,'touch-report.json'),JSON.stringify({viewport:[844,390],device:'Chromium touch emulation; not physical hardware',scenes,start:origin.z,after:moved.z,errors},null,2))
   console.log('TOUCH PASS: actual tap, virtual stick moved first-person player:',origin.z,'→',moved.z)
   await ctx.close();return
 }
 if(roadProof)await waitStatus(p,()=>Math.abs(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.y??99)<.15,null,95000)
 const start=await snap(p)
 if(roadProof){
   assert(Math.abs(start.z-12)<.3&&Math.abs(start.heading)<.09,'same north-facing initial spawn camera as baseline (z≈12)')
   await capture(cdp,'14-spawn-road.png')
   if(roadOnly){
    await p.keyboard.press('m');await expectScene(p,'map')
    await capture(cdp,'15-road-atlas.png')
    assert.equal(errors.length,0,errors.join('; '))
    fs.writeFileSync(path.join(evidence,'road-camera-report.json'),JSON.stringify({viewport:[width,height],spawn:{x:start.x,y:start.y,z:start.z,heading:start.heading},steps:['real click','Space skip','same spawn camera before walking','M atlas'],errors},null,2))
    await ctx.close();return
   }
 }
 let audio=null
 if(requireIntro){
   assert.equal(start.area_count,20,'20 named optional field sites in loaded game')
   await waitStatus(p,()=>window.__browserPcmProbe().some(x=>x.context==='running'&&x.rms>0.0002),null,30000)
   audio={master:await p.evaluate(()=>window.__browserPcmProbe()),musicTrack:start.music_track,musicPlaying:start.music_playing}
   if(!process.env.ALLOW_OLD_AUDIO){
    assert.equal(start.music_track,'monsoon','selected authored track in Godot')
    assert.equal(start.music_playing,true,'music stream actively playing')
   }
   console.log('Real WebAudio master samples:',audio)
 }
 if(process.argv.includes('--audio-proof')){
   assert.equal(start.recorded_effect_count,25,'all recorded effects and beds imported')
   await waitStatus(p,()=>['rain','rain_eave','canal'].includes(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.recorded_field_bed),null,30000)
   await p.keyboard.press('f')
   await waitStatus(p,()=>/คลื่น|pulse/i.test(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.caption||''),null,25000)
   assert.equal(errors.length,0,errors.join('; '))
   fs.writeFileSync(path.join(evidence,'field-audio-report.json'),JSON.stringify({audio,bed:(await snap(p)).recorded_field_bed,actualInput:'F -> pulse caption',errors},null,2))
   console.log('FIELD AUDIO BROWSER PASS',JSON.stringify(audio))
   await ctx.close();return
 }
 // Map/HUD checks use physical keyboard input. No JS writes to the game model.
 await p.keyboard.down('w')
 try{await p.waitForFunction(z=>(JSON.parse(window.__LAST_NIGHT_TEST_STATE__)).z<z-1.5,start.z,{timeout:25000})}finally{await p.keyboard.up('w')}
 await capture(cdp,'02-first-person.png')
 const afterWalk=await snap(p);console.log('physical W moved z:',start.z,'→',afterWalk.z)
 await p.keyboard.press('m');await expectScene(p,'map');await capture(cdp,'03-world-map.png')
 await p.keyboard.press('m');await expectScene(p,'play')
 await p.keyboard.press('k');await expectScene(p,'skills');await capture(cdp,'04-skill-tree.png')
 await p.mouse.click(...await logicalXY(p,...controlPoint(await snap(p),'skill_button_center',[288,282])));await p.waitForFunction(()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__).skill_points===0,null,{timeout:25000})
 if(process.env.BROWSER_LOG)console.log('Resonance node purchased by mouse')
 // With the pointer unlocked, neutralize the last absolute UI click before
 // keyboard play recaptures it. Chromium's headless pointer-lock transition
 // can otherwise deliver that click position as a spurious relative turn.
 await p.waitForFunction(()=>!document.pointerLockElement,null,{timeout:7000})
 await p.mouse.move(...await logicalXY(p,1,1))
 await p.waitForTimeout(450)
 await p.keyboard.press('k');await expectScene(p,'play')
 await p.keyboard.press('f')
 await p.waitForFunction(()=>(JSON.parse(window.__LAST_NIGHT_TEST_STATE__)).energy<97,null,{timeout:25000})
 if(hasCinematic){
   const beforeCaption=await snap(p)
   if(Object.hasOwn(beforeCaption,'caption')){
    await waitStatus(p,()=>/คลื่น|pulse/i.test(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.caption||''),null,12000)
    await capture(cdp,'08-pulse-caption.png')
    scenes.push('translated pulse sound caption')
   }
   await p.keyboard.press('i')
   try{await waitStatus(p,()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen==='gear',null,2500)}
   catch{
    await p.keyboard.press('Escape')
    if((await snap(p)).screen==='play')await p.keyboard.press('Escape')
    await expectScene(p,'pause')
    await capture(cdp,'pause-diagnostic.png')
    await p.mouse.click(...await logicalXY(p,630,476))
    await expectScene(p,'gear')
   }
   await capture(cdp,'09-equipment.png')
   scenes.push('equipment screen')
   await p.keyboard.press('i');await expectScene(p,'play')
   const vendor=(await snap(p)).targets.find(([id])=>id==='mali')
   assert(vendor,'Mali shop marker is instantiated in the world')
   // Enter the customer side using real movement. A focus check uses Mali's
   // face, not the shop marker, and opening a menu can leave the camera turned.
   const faceX=vendor[1]-.90, faceZ=vendor[2]-1.98
   const distance=s=>Math.hypot(s.x-faceX,s.z-faceZ)
   // A real player brakes before the counter. Holding WASD while polling a
   // slow software renderer overshoots, even after the target was observed.
   // Pulse one physical key at a time and use the settled position to steer.
   async function stepToward(x,z,done){
    const normalized=(r)=>Math.atan2(Math.sin(r),Math.cos(r))
    for(let n=0;n<12;n++){
     const s=await snap(p)
     if(done(s))return s
     const angle=normalized(Math.atan2(x-s.x,z-s.z)-s.heading)
     const key=Math.abs(Math.sin(angle))>Math.abs(Math.cos(angle))
       ?(Math.sin(angle)>0?'d':'a'):(Math.cos(angle)>0?'s':'w')
     const separation=Math.hypot(x-s.x,z-s.z)
     const stride=Math.max(.15,Math.min(.70,separation*.38))
     await p.keyboard.down(key)
     try{await p.waitForFunction(([sx,sz,step])=>{
      const a=JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')
      return a&&Math.hypot(a.x-sx,a.z-sz)>=step
     },[s.x,s.z,stride],{polling:32,timeout:1600}).catch(e=>{if(e.name!=='TimeoutError')throw e})}
     finally{await p.keyboard.up(key)}
     await p.waitForTimeout(550)
    }
    return snap(p)
   }
   // Walk across the public aisle first, then toward the customer edge.
   const aisle=await snap(p)
   await stepToward(faceX,Math.max(aisle.z,faceZ+2.1),s=>Math.abs(s.x-faceX)<1.35)
   let near=await stepToward(faceX,faceZ+1.8,s=>distance(s)<3.12&&s.z>faceZ+.45)
   assert(distance(near)<=3.43,'stand within speaking distance of Mali: '+JSON.stringify([near.x,near.z]))
   const error=s=>{const d=Math.atan2(s.x-faceX,s.z-faceZ)-s.heading;return Math.atan2(Math.sin(d),Math.cos(d))}
   for(let pulse=0;pulse<24&&Math.abs(error(near))>=.20;pulse++){
    const d=error(near)
    await p.keyboard.press(d>0?'ArrowLeft':'ArrowRight',{delay:Math.min(200,Math.abs(d)*1000/1.85)})
    await p.waitForTimeout(300);near=await snap(p)
   }
   assert(Math.abs(error(near))<.20,'turn to face Mali before interacting: '+JSON.stringify([near.heading,error(near)]))
   await p.keyboard.press('e');await expectScene(p,'shop')
   await capture(cdp,'10-mali-shop.png')
   scenes.push('walk to Mali and physically press E to open the shop')
   console.log('Physical shop position:',near.x,near.z)
   // Shop can scroll; the button may have a logical rect below the clipped
   // viewport on short screens. Use the actual Escape shortcut first.
   await p.keyboard.press('Escape')
   try{await waitStatus(p,()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen==='play',null,8000)}
   catch{
    await p.keyboard.press('Escape')
    if((await snap(p)).screen==='shop'){
     await p.mouse.move(...await logicalXY(p,660,570));await p.mouse.wheel(0,640)
     await p.waitForTimeout(500)
     const back=controlPoint(await snap(p),'shop_back_center',null)
     if(back)await p.mouse.click(...await logicalXY(p,...back))
    }
    await expectScene(p,'play')
   }
 }
 await p.keyboard.press('m');await expectScene(p,'map')
 const adapter=await p.evaluate(()=>window.__OHMYGAME_PLAYTEST__?.snapshot());assert.equal(adapter?.screen,'map','read-only playtest adapter');assert(responses.some(([s,n])=>s===200&&n==='index.wasm'));assert(responses.some(([s,n])=>s===200&&n==='index.pck'))
 assert.equal(errors.length,0,errors.join('\n'))
 fs.writeFileSync(path.join(evidence,'browser-report.json'),JSON.stringify({url,engine:'Godot/WebGL2',viewport:[width,height],steps:[...scenes.slice(0,hasCinematic?3:2),'physical W movement','atlas','return','talents','purchase first Resonance node','return','physical F pulse',...scenes.slice(hasCinematic?3:2)],start:{x:start.x,y:start.y,z:start.z},afterWalk:{x:afterWalk.x,y:afterWalk.y,z:afterWalk.z},audio,errors,responses},null,2))
 console.log('WEB PASS: title, real movement, atlas, talents and pulse at',url)
 }catch(e){console.error('Snapshot:',await snap(p).catch(()=>null),'Errors:',errors);await Promise.race([capture(cdp,'failure.png'),new Promise(r=>setTimeout(r,8000))]).catch(()=>{});throw e}
 await ctx.close()
 }finally{if(browser)await browser.close();svc.close()}
}
testBrowser().catch(e=>{console.error(e.stack);process.exitCode=1})
