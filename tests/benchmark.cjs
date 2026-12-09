/* Boot/performance benchmark for the Web export. Real browser, real input.
   Measures cold/warm time-to-title, time-to-playable, traversal FPS and
   memory. Writes build/evidence/benchmark/<label>.json.
   Usage: node tests/benchmark.cjs build/web <label> [--walk seconds] */
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),http=require('node:http')
const {chromium}=require('playwright')
const root=path.resolve(process.argv[2]||'build/web'),label=process.argv[3]||'baseline'
const walkSeconds=Number((process.argv.find(a=>a.startsWith('--walk='))||'--walk=10').split('=')[1])
const evidence=path.resolve('build/evidence/benchmark')
const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.png':'image/png','.pck':'application/octet-stream'}
const subpath=(()=>{const raw=process.env.GAME_SUBPATH||'/monsoon/';return (raw.startsWith('/')?raw:'/'+raw)+(raw.endsWith('/')?'':'/')})()
function staticSite(req,res){
 const url=new URL(req.url,'http://localhost');const prefix=subpath
 if(!url.pathname.startsWith(prefix)){res.writeHead(404).end();return}
 const name=url.pathname.slice(prefix.length)||'index.html'
 if(!/^(?:[A-Za-z0-9._-]+|net\/[A-Za-z0-9._-]+)$/.test(name)||name.includes('..')||!fs.existsSync(path.join(root,name))){res.writeHead(404).end();return}
 const f=path.join(root,name)
 const stat=fs.statSync(f)
 res.writeHead(200,{'Content-Type':mime[path.extname(f)]||'application/octet-stream','Cache-Control':'no-store','Content-Length':stat.size})
 fs.createReadStream(f).pipe(res)
}
const snap=p=>p.evaluate(()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null'))
async function logicalXY(p,x,y){
 const b=await p.locator('canvas').boundingBox()
 const scale=Math.min(b.width/1280,b.height/720)
 return [b.x+(b.width-scale*1280)/2+x*scale,b.y+(b.height-scale*720)/2+y*scale]
}
async function measure(browser,label,disableCache){
 const ctx=await browser.newContext({viewport:{width:1280,height:720},bypassCSP:disableCache})
 const p=await ctx.newPage()
 const cdp=await ctx.newCDPSession(p)
 if(disableCache)await cdp.send('Network.setCacheDisabled',{cacheDisabled:true})
 const bytes={}
 p.on('response',async r=>{
  const m=r.url().match(/([^/?]+)(?:\?|$)/)
  if(m&&/\.(wasm|pck|js|html)$/.test(m[1])){
   try{const body=await r.body();bytes[m[1]]=(bytes[m[1]]||0)+body.length}catch{}
  }
 })
 const t0=Date.now()
 await p.goto(`http://127.0.0.1:${globalThis.__port}${subpath}?playtest=1`,{waitUntil:'domcontentloaded'})
 await p.waitForFunction(()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen==='title',null,{polling:100,timeout:120000})
 const tTitle=Date.now()-t0
 const startButton=(await snap(p))?.start_button_center||[340,334]
 await p.mouse.click(...await logicalXY(p,...startButton))
 await p.waitForFunction(()=>['cinematic','play'].includes(JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen),null,{polling:100,timeout:30000})
 const tCinematic=Date.now()-t0
 if((await snap(p)).screen==='cinematic'){
  await p.keyboard.press('Space')
 }
 await p.waitForFunction(()=>JSON.parse(window.__LAST_NIGHT_TEST_STATE__||'null')?.screen==='play',null,{polling:100,timeout:30000})
 const tPlay=Date.now()-t0
 // Traversal FPS: hold W and count rAF frames with per-frame gaps.
 await p.evaluate(()=>{window.__frameGaps=[];let last=0;const loop=t=>{if(last)window.__frameGaps.push(t-last);last=t;requestAnimationFrame(loop)};requestAnimationFrame(loop)})
 await p.keyboard.down('w')
 await p.waitForTimeout(walkSeconds*1000)
 await p.keyboard.up('w')
 const gaps=await p.evaluate(()=>window.__frameGaps)
 const metrics=await cdp.send('Performance.getMetrics')
 const mem={}
 for(const m of metrics.metrics)if(['JSHeapUsedSize','JSHeapTotalSize','Documents','Nodes','Listeners'].includes(m.name))mem[m.name]=m.value
 const sorted=[...gaps].sort((a,b)=>a-b)
 const pct=q=>sorted.length?sorted[Math.min(sorted.length-1,Math.floor(q*sorted.length))]:0
 const fps=gaps.length?1000/(gaps.reduce((a,b)=>a+b,0)/gaps.length):0
 const result={
  label,cacheDisabled:disableCache,viewport:[1280,720],renderer:'swiftshader-software',
  timings:{nav_to_title_ms:tTitle,nav_to_cinematic_ms:tCinematic,nav_to_play_ms:tPlay,click_to_play_ms:tPlay-tTitle},
  fps:{mean:+fps.toFixed(1),frames:gaps.length,seconds:walkSeconds,p50_ms:+pct(.5).toFixed(1),p95_ms:+pct(.95).toFixed(1),p99_ms:+pct(.99).toFixed(1),worst_ms:+pct(1).toFixed(1)},
  memory:mem,transfer_bytes:bytes,
  position:(await snap(p)||{}).screen?{x:(await snap(p)).x,z:(await snap(p)).z}:null
 }
 await ctx.close()
 return result
}
async function main(){
 fs.mkdirSync(evidence,{recursive:true})
 const svc=http.createServer(staticSite);await new Promise(r=>svc.listen(0,'127.0.0.1',r))
 globalThis.__port=svc.address().port
 const browser=await chromium.launch({headless:true,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const cold=await measure(browser,label+'-cold',true)
  const warm=await measure(browser,label+'-warm',false)
  const out={tool:'tests/benchmark.cjs',date:new Date().toISOString(),host:process.platform+'/'+process.arch,browser:'chromium-swiftshader (software GL, pessimistic FPS vs real GPUs)',cold,warm}
  fs.writeFileSync(path.join(evidence,label+'.json'),JSON.stringify(out,null,2))
  console.log('COLD  title:',cold.timings.nav_to_title_ms+'ms','play:',cold.timings.nav_to_play_ms+'ms','fps:',cold.fps.mean,'p95:',cold.fps.p95_ms+'ms')
  console.log('WARM  title:',warm.timings.nav_to_title_ms+'ms','play:',warm.timings.nav_to_play_ms+'ms','fps:',warm.fps.mean,'p95:',warm.fps.p95_ms+'ms')
  console.log('BYTES',JSON.stringify(cold.transfer_bytes))
 }finally{await browser.close();svc.close()}
}
main().catch(e=>{console.error(e.stack);process.exitCode=1})
