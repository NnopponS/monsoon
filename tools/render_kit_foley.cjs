// Render with an external checkout of increpare/bfxr2 at 90adc72618d38a2e7ffc8a84f689653cb2191632.
// No generator needed in the game. All Clonkr patches below are original to MONSOON.
const path=require('node:path'),fs=require('node:fs');
const root=path.resolve(process.argv[2]);
const ctx=require(root+'/tests/helpers/synth-context.js').createContext(['Clonkr']);
const wav=require(root+'/tools/render/wav.js').encodeWav16;
const out=path.join(__dirname,'../audio/kit');
fs.mkdirSync(out,{recursive:true});
function strike(material,action,size,hardness,damping,duration,seed,hollowness=.1){
  return {material,action,size,hardness,damping,duration,seed,hollowness,masterVolume:.72};
}
function render(key,peak,parts){
  const layers=parts.map(([start,gain,patch])=>[Math.round(start*44100),gain,
    ctx.run('(()=>{const p=new Clonkr();p.apply_params('+JSON.stringify(patch)+');return p.render();})()')]);
  const pcm=new Float32Array(Math.max(...layers.map(([start,,x])=>start+x.length)));
  for(const [start,gain,x] of layers)for(let i=0;i<x.length;i++)pcm[i+start]+=x[i]*gain;
  // A small edge on the catch, not an unbroken electrical tone.
  let p=0;for(const v of pcm)p=Math.max(Math.abs(v),p);
  if(!(p>0))throw new Error('Empty render');
  for(let i=0;i<pcm.length;i++)pcm[i]*=peak/p;
  fs.writeFileSync(path.join(out,key+'.wav'),wav(pcm,44100));
}
render('gear_select',.64,[
  [0,.37,strike(4,0,.45,.31,.96,.1,.314)],
  [.016,.70,strike(0,0,.24,.88,.97,.11,.611)],
  [.046,.24,strike(2,0,.31,.78,.99,.10,.217)]]);
render('cell_seated',.72,[
  [0,.14,strike(0,1,.69,.41,.99,.12,.651)],
  [.125,.86,strike(4,0,.56,.58,.92,.20,.723,.42)],
  [.153,.54,strike(0,0,.44,.83,.95,.12,.126)],
  [.201,.32,strike(2,0,.31,.73,.98,.10,.662)]]);
