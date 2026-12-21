const { chromium } = require('playwright');
const path = require('node:path');
const evidence = path.join(process.env.RUNNER_TEMP, 'evidence');
(async () => {
  const browser = await chromium.launch({headless: true, executablePath:process.env.CHROMIUM_PATH || undefined, args: ['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const page = await browser.newPage({ viewport: {width: 1280,height:720} });
  const errors = [];
  page.on('pageerror',e=>errors.push(String(e)));
  const reports=[]; page.on('console',m=>{const t=m.text(); if(reports.length<80) reports.push(t.slice(0,400)); if (/^SCRIPT ERROR:/.test(t)) errors.push(t);});
  const shot = name => page.screenshot({path:path.join(evidence,name),timeout:5000})
    .catch(e=>console.warn('Optional screenshot '+name+': '+e.message.split('\n')[0]));
  try {
    await page.goto(process.env.CH1_SMOKE_URL || 'http://127.0.0.1:8787/monsoon/?playtest=1', {waitUntil:'domcontentloaded'});
    await page.waitForFunction(()=>window.monsoonReadOnly?.page==='cover' && window.monsoonReadOnly.opts.some(([s])=>/เล่นคนเดียว|solo/i.test(s)),undefined,{timeout:90000});
    const click = await page.evaluate(()=>{
      const d=window.monsoonReadOnly, a=d.opts.find(([s])=>/เล่นคนเดียว|solo/i.test(s));
      const c=document.querySelector('canvas').getBoundingClientRect();
      return [c.x+c.width*a[1]/d.size[0], c.y+c.height*a[2]/d.size[1]];
    });
    await shot('cover.png');
    await page.mouse.click(...click);
    await page.waitForFunction(()=>window.monsoonReadOnly?.page==='p00',undefined,{timeout:30000});
    await shot('p00.png');
    if(errors.length) throw new Error(errors.join('\n'));
    console.log('PASS real rendered Chapter 1: cover → selected Solo → P00, hosted at /monsoon/');
  } catch (e) {
    await page.screenshot({path:path.join(evidence,'failure.png'),timeout:7000}).catch(()=>{});
    console.error('Diagnostics',JSON.stringify({console:reports,readOnly:await page.evaluate(()=>({page:window.monsoonReadOnly?.page,options:window.monsoonReadOnly?.opts,status:document.querySelector('#status-notice')?.textContent})).catch(()=>null)}));
    throw e;
  } finally { await browser.close(); }
})().catch(e=>{console.error(e);process.exitCode=1;});
