import {spawn} from 'node:child_process';
import {writeFileSync} from 'node:fs';
import {fileURLToPath,pathToFileURL} from 'node:url';
import {resolve,dirname} from 'node:path';
import assert from 'node:assert/strict';
const dir=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const chrome=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',[
 '--headless','--disable-gpu','--no-first-run','--remote-debugging-pipe',
 '--user-data-dir=/private/tmp/xsxb-slash-full-browser-20261114-'+process.pid,
 '--allow-file-access-from-files'
],{stdio:['ignore','ignore','pipe','pipe','pipe']});
let chromeErrors='';
chrome.stderr.on('data',chunk=>chromeErrors+=chunk.toString());
chrome.on('exit',(code,signal)=>{if(code)console.error('Chrome exited',code,signal,chromeErrors.slice(-1600));});
const pending=new Map();let buffer='',number=0,sessionId;
const exceptions=[];
chrome.stdio[4].setEncoding('utf8');
chrome.stdio[4].on('data',chunk=>{buffer+=chunk;const parts=buffer.split('\0');buffer=parts.pop();for(const raw of parts){const res=JSON.parse(raw);if(res.method==='Runtime.exceptionThrown')exceptions.push(res.params);const p=pending.get(res.id);if(!p)continue;pending.delete(res.id);res.error?p.reject(res.error):p.resolve(res.result);}});
function send(method,params={},session=sessionId){const id=++number;chrome.stdio[3].write(JSON.stringify({id,method,params,sessionId:session})+'\0');return new Promise((resolve,reject)=>pending.set(id,{resolve,reject}));}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception.description);return r.result.value;}
const delay=ms=>new Promise(r=>setTimeout(r,ms));
async function screenshot(name){const r=await send('Page.captureScreenshot',{format:'png'});writeFileSync(dir+'/qa-v3/'+name+'.png',Buffer.from(r.data,'base64'));}
const timer=setTimeout(()=>{console.error('Browser timed out',chromeErrors.slice(-2000));chrome.kill();process.exit(2);},55000);
try{
 const {targetId}=await send('Target.createTarget',{url:'about:blank'});
 ({sessionId}=await send('Target.attachToTarget',{targetId,flatten:true}));
 await send('Runtime.enable');await send('Page.enable');
 await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1120,deviceScaleFactor:1,mobile:false});
 await send('Page.navigate',{url:pathToFileURL(dir+'/index-v3.html').href});
 for(let i=0;i<160;i++){if(await evaluate('Boolean(window.slashReview?.ready)'))break;await delay(100);}
 assert.equal(await evaluate('slashReview.ready'),true);
 const initial=await evaluate('slashReview.frame');
 await evaluate('document.querySelector("#next").click()');assert.equal(await evaluate('slashReview.frame'),initial+1);
 await evaluate('document.querySelector("#previous").click()');assert.equal(await evaluate('slashReview.frame'),initial);
 await evaluate('document.querySelector("#release").click()');assert.equal(await evaluate('slashReview.frame'),Math.ceil(await evaluate('SLASH_REVIEW.stage1*60')));
 await evaluate('document.querySelector("#second").click()');assert.equal(await evaluate('slashReview.frame'),Math.round(await evaluate('SLASH_REVIEW.stage2Peak*60')));
 await evaluate('document.querySelector("#contact").click()');assert.equal(await evaluate('slashReview.frame'),Math.ceil(await evaluate('SLASH_REVIEW.contact*SLASH_REVIEW.fps')));
 await evaluate('document.querySelector("#replay").click()');await delay(350);
 assert.equal(await evaluate('slashReview.playing'),true);
 assert.ok(await evaluate('slashReview.frame')>50);
 await evaluate('document.querySelector("#play").click();slashReview.seek(SLASH_REVIEW.peak)');
 // Lossless exact canvas pixels: exported current and candidate cannot drift.
 const exact=await evaluate(`(()=>{const f=slashReview.frame,k=f%16,index=Math.floor(f/16);return Promise.all(SLASH_REVIEW.atlases[index].map((src,i)=>new Promise(resolve=>{const im=new Image();im.onload=()=>{const c=document.createElement('canvas');c.width=512;c.height=256;const ctx=c.getContext('2d');ctx.drawImage(im,k%4*512,Math.floor(k/4)*256,512,256,0,0,512,256);const a=ctx.getImageData(0,0,512,256).data,b=document.querySelectorAll('.stage canvas')[i].getContext('2d').getImageData(0,0,512,256).data;resolve(a.every((v,j)=>v===b[j]));};im.src=src;})));})()`);
 assert.deepEqual(exact,[true,true]);
 await screenshot('desktop-v3');
 const layouts=[];
 for(const width of [390,667,900,1440]){
  await send('Emulation.setDeviceMetricsOverride',{width,height:1100,deviceScaleFactor:1,mobile:width<700});await delay(60);
  const row=await evaluate(`(()=>{const buttons=[...document.querySelectorAll('button')];return {width:innerWidth,overflow:document.documentElement.scrollWidth-innerWidth,scales:[...document.querySelectorAll('.stage')].map(x=>Number(x.dataset.scale)),buttonsSafe:buttons.every(b=>{const box=b.getBoundingClientRect();const range=document.createRange();range.selectNodeContents(b);return [...range.getClientRects()].every(r=>r.left>=box.left+6&&r.right<=box.right-6&&r.top>=box.top+4&&r.bottom<=box.bottom-4);}),canvasFits:[...document.querySelectorAll('.stage')].every(s=>{const c=s.querySelector('canvas').getBoundingClientRect();return c.width<=s.clientWidth&&c.width%256===0;}),outline:getComputedStyle(document.querySelector('#play')).outlineStyle};})()`);
  assert.equal(row.overflow,0);assert.equal(row.buttonsSafe,true);assert.equal(row.canvasFits,true);assert.ok(row.scales.every(v=>v>=1));layouts.push(row);
  if(width===390)await screenshot('mobile-v3');
 }
 await evaluate('document.querySelector("details").open=true;document.querySelector("#full").load()');
 for(let i=0;i<80;i++){if(await evaluate('document.querySelector("#full").readyState>=2'))break;await delay(75);}
 assert.equal(await evaluate('document.querySelector("#full").videoWidth'),2368);
 await evaluate('document.querySelector("#reference").load()');
 for(let i=0;i<80;i++){if(await evaluate('document.querySelector("#reference").readyState>=2'))break;await delay(75);}
 assert.equal(await evaluate('document.querySelector("#reference").videoWidth'),768);
 assert.deepEqual(exceptions,[]);
 const report={passed:true,exactCanvasFrames:exact,frameStep:true,playback:true,videoLoaded:true,layouts,exceptions};
 writeFileSync(dir+'/qa-v3/browser.json',JSON.stringify(report,null,2));console.log(JSON.stringify(report,null,2));
}finally{clearTimeout(timer);chrome.kill();}
