import {spawn} from 'node:child_process';
import {readFileSync,writeFileSync} from 'node:fs';
import {createServer} from 'node:http';
import {resolve,dirname,extname} from 'node:path';
import {fileURLToPath} from 'node:url';
const here=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const root=resolve(here,'../../..');
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json','.png':'image/png','.mp4':'video/mp4','.m4a':'audio/mp4'};
const server=createServer((req,res)=>{
  const path=resolve(root,'.'+decodeURIComponent(req.url.split('?')[0]));
  if(!path.startsWith(root+'/'))return res.writeHead(403).end();
  try{const data=readFileSync(path);res.setHeader('Content-Type',types[extname(path)]||'application/octet-stream');
    const range=req.headers.range?.match(/bytes=(\d+)-(\d*)/);
    if(range){const start=Number(range[1]),end=range[2]?Number(range[2]):data.length-1;res.writeHead(206,{'Content-Range':`bytes ${start}-${end}/${data.length}`,'Accept-Ranges':'bytes','Content-Length':end-start+1});res.end(data.subarray(start,end+1));}
    else res.end(data);
  }catch{res.writeHead(404).end();}
});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
const chrome=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless','--no-first-run','--remote-debugging-pipe',`--user-data-dir=/private/tmp/xsxb-integrated-browser-${process.pid}`],{stdio:['ignore','ignore','pipe','pipe','pipe']});
let buffer='',number=0,sessionId,stderr='';const pending=new Map(),exceptions=[];
chrome.stderr.on('data',c=>stderr+=c.toString());chrome.stdio[4].setEncoding('utf8');
chrome.stdio[4].on('data',c=>{buffer+=c;const parts=buffer.split('\0');buffer=parts.pop();for(const raw of parts){const r=JSON.parse(raw);if(r.method==='Runtime.exceptionThrown')exceptions.push(r.params);const p=pending.get(r.id);if(!p)continue;pending.delete(r.id);r.error?p.reject(r.error):p.resolve(r.result);}});
function send(method,params={},session=sessionId){const id=++number;chrome.stdio[3].write(JSON.stringify({id,method,params,sessionId:session})+'\0');return new Promise((resolve,reject)=>pending.set(id,{resolve,reject}));}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description||JSON.stringify(r.exceptionDetails));return r.result.value;}
const delay=ms=>new Promise(r=>setTimeout(r,ms));
async function until(expression){for(let i=0;i<150;i++){if(await evaluate(expression))return;await delay(100);}throw Error('Timeout: '+expression);}
const checks=[];function check(ok,label){checks.push({ok,label});if(!ok)throw Error(label);}
async function screenshot(name){const r=await send('Page.captureScreenshot',{format:'jpeg',quality:85,captureBeyondViewport:false});writeFileSync(here+'/qa/'+name+'.jpg',Buffer.from(r.data,'base64'));}
const timer=setTimeout(()=>{console.error(stderr.slice(-1500));chrome.kill();server.close();process.exit(2);},150000);
try{
 const {targetId}=await send('Target.createTarget',{url:'about:blank'});({sessionId}=await send('Target.attachToTarget',{targetId,flatten:true}));
 await send('Runtime.enable');await send('Page.enable');
 await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1100,deviceScaleFactor:1,mobile:false});
 await send('Page.navigate',{url:`http://127.0.0.1:${server.address().port}/art-review/character-expansion-20261018/xsxb-integrated-20261114/index.html`});
 await until('Boolean(window.REVIEW?.ready)&&document.querySelector("video").readyState>=2&&!document.querySelector("video").seeking');
 for(let i=0;i<6;i++){
  await evaluate(`document.querySelectorAll('#cases button')[${i}].click()`);
  await until('REVIEW.ready&&player.readyState>=2&&!player.seeking');
  await delay(80);
  if(i<4){
   const visible=await evaluate(`(()=>{let count=0;const p=after.getContext('2d').getImageData(0,0,after.width,after.height).data;for(let j=0;j<p.length;j+=4){const r=p[j],g=p[j+1],b=p[j+2];if(REVIEW.current.palette==='red'?(r>125&&r>g+12&&r>b+8):REVIEW.current.palette==='blue'?(b>125&&b>r+15&&b>g+5):(r>135&&g>135&&b>135))count++;}return count;})()`);
   check(visible>400,'visible weapon-sized palette on initial paused frame '+i+' pixels='+visible);
  }
  await evaluate('REVIEW.seek(REVIEW.current.secondAt)');await until('!player.seeking');await delay(80);
  check(await evaluate(`document.querySelectorAll('#cases button')[${i}].getAttribute('aria-pressed')==='true'`),'selected case '+i);
  if(i<4)check(await evaluate(`(()=>{const a=before.getContext('2d').getImageData(0,0,before.width,before.height).data,b=after.getContext('2d').getImageData(0,0,after.width,after.height).data;let d=0;for(let i=0;i<a.length;i+=4)d+=Math.abs(a[i]-b[i])+Math.abs(a[i+1]-b[i+1])+Math.abs(a[i+2]-b[i+2]);return d>10000;})()`),'actual normal comparison pixels differ '+i);
  else check(await evaluate(`REVIEW.current.palette==='original'&&document.querySelector('#palette').textContent.includes('已恢复')`),'critical labeled restored '+i);
  if(i<3||i===5)await screenshot('browser-case-'+i);
 }
 const t=await evaluate('player.currentTime');await evaluate('next.click()');await until('!player.seeking');
 check(Math.abs((await evaluate('player.currentTime'))-t-1/60)<.002,'one frame seek');
 await evaluate('speed.value="0.25";speed.dispatchEvent(new Event("change"));replay.click()');await delay(250);
 check(await evaluate('!player.paused&&player.playbackRate===.25'),'quarter speed replay');await evaluate('player.pause()');
 await evaluate('REVIEW.select(CASES[0])');await until('REVIEW.ready&&player.readyState>=2&&!player.seeking');
 check(await evaluate('!document.querySelector("#loop").checked&&!player.loop'),'loop disabled by default');
 await evaluate('window.playTimes=[];player.addEventListener("timeupdate",()=>playTimes.push(player.currentTime));player.playbackRate=4;document.querySelector("#play").click()');
 await delay(100);check(await evaluate('player.currentTime<1'),'play once begins at recording start');
 await until('player.ended');
 check(await evaluate('player.paused&&playTimes.every((v,i)=>!i||v>=playTimes[i-1]-.01)'),'complete single playback ends without jumping back');
 await evaluate('document.querySelector("#loop").checked=true;document.querySelector("#loop").dispatchEvent(new Event("change"))');
 check(await evaluate('player.loop'),'loop requires explicit opt in');
 await evaluate('document.querySelector("#loop").checked=false;document.querySelector("#loop").dispatchEvent(new Event("change"))');
 for(const width of [1440,390]){
  await send('Emulation.setDeviceMetricsOverride',{width,height:1100,deviceScaleFactor:1,mobile:width<700});
  await evaluate('REVIEW.select(CASES[1]);');await until('REVIEW.ready&&player.readyState>=2&&!player.seeking');await delay(80);
  const layout=await evaluate(`(()=>{const errors=[];for(const el of document.querySelectorAll('button,select,figcaption,strong,h1,h2,.badge,.palette,output')){if(!el.getClientRects().length)continue;const b=el.getBoundingClientRect();if(b.left<0||b.right>innerWidth+1)errors.push(el.id||el.textContent);if(el.tagName==='BUTTON'){const range=document.createRange();range.selectNodeContents(el);const r=range.getBoundingClientRect();if(r.left<b.left+6||r.right>b.right-6||r.top<b.top+5||r.bottom>b.bottom-5)errors.push('padding:'+el.textContent);}}return{errors,overflow:document.documentElement.scrollWidth>innerWidth};})()`);
  check(!layout.overflow&&!layout.errors.length,'text safe area '+width+' '+JSON.stringify(layout));
  await screenshot('browser-'+width);
  await evaluate('document.querySelector("#view").value="phone";document.querySelector("#view").dispatchEvent(new Event("change"))');await delay(80);
  const fit=await evaluate(`(()=>{const c=after.getBoundingClientRect(),s=after.closest('.stage').getBoundingClientRect();return {fits:c.left>=s.left+10&&c.right<=s.right-10&&c.top>=s.top&&c.bottom<=s.bottom,ratio:c.width/c.height,zoom:document.querySelector('#zoom').value};})()`);
  check(fit.fits&&Math.abs(fit.ratio-592/240)<.01&&fit.zoom==='fit','complete phone fits frame '+width+' '+JSON.stringify(fit));
  await screenshot('browser-phone-'+width);
  await evaluate('document.querySelector("#view").value="focus";document.querySelector("#view").dispatchEvent(new Event("change"))');
 }
 check(exceptions.length===0,'no browser exceptions');
 writeFileSync(here+'/qa/browser.json',JSON.stringify({passed:true,checks,exceptions},null,2));console.log(JSON.stringify({passed:true,checks:checks.length}));
}catch(e){console.error(e);writeFileSync(here+'/qa/browser.json',JSON.stringify({passed:false,checks,exceptions,error:String(e)},null,2));process.exitCode=1;}
finally{clearTimeout(timer);chrome.kill();server.close();}
