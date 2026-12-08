import {spawn} from "node:child_process";
import {writeFileSync} from "node:fs";
import {pathToFileURL} from "node:url";
import assert from "node:assert/strict";
const chrome=spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",[
 "--headless","--disable-gpu","--no-first-run","--remote-debugging-pipe",
 "--user-data-dir=/private/tmp/f25-redesign-browser-profile"
],{stdio:["ignore","ignore","ignore","pipe","pipe"]});
const pending=new Map();let buffer="",number=0,sessionId;
const exceptions=[];
chrome.stdio[4].setEncoding("utf8");
chrome.stdio[4].on("data",chunk=>{
 buffer+=chunk;const parts=buffer.split("\0");buffer=parts.pop();
 for(const raw of parts){
  const response=JSON.parse(raw);
  if(response.method==="Runtime.exceptionThrown")exceptions.push(response.params);
  const pair=pending.get(response.id);if(!pair)continue;
  pending.delete(response.id);response.error?pair.reject(response.error):pair.resolve(response.result);
 }
});
function send(method,params={},session=sessionId){
 const id=++number;
 chrome.stdio[3].write(JSON.stringify({id,method,params,sessionId:session})+"\0");
 return new Promise((resolve,reject)=>pending.set(id,{resolve,reject}));
}
async function evaluate(expression){
 const r=await send("Runtime.evaluate",{expression,awaitPromise:true,returnByValue:true});
 if(r.exceptionDetails)throw Error(r.exceptionDetails.exception.description);
 return r.result.value;
}
const pause=ms=>new Promise(resolve=>setTimeout(resolve,ms));
async function ready(){
 for(let i=0;i<120;i++){
  if(await evaluate("[...document.querySelectorAll('video')].every(video => video.readyState >= 1 && video.duration > 3)"))return;
  await pause(50);
 }
 throw Error('Cinematic video metadata failed to load');
}
async function picture(name){
 const image=await send("Page.captureScreenshot",{format:"png"});
 writeFileSync("/private/tmp/f25-redesign-preview/"+name+".png",Buffer.from(image.data,"base64"));
}
const timer=setTimeout(()=>{chrome.kill();process.exit(2)},90000);
try{
 const {targetId}=await send('Target.createTarget',{url:'about:blank'});
 ({sessionId}=await send('Target.attachToTarget',{targetId,flatten:true}));
 await send('Runtime.enable');await send('Page.enable');
 await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1150,deviceScaleFactor:1,mobile:false});
 await send('Page.navigate',{url:pathToFileURL(process.argv[2]).href});await pause(500);
 for(const mode of ['after','side','before']){
  await evaluate(`document.querySelector('[data-mode="${mode}"]').click()`);await pause(60);
  assert.equal(await evaluate(`document.querySelector('[aria-pressed="true"]').dataset.mode`),mode);
 }
 await evaluate("show('side')");await picture('desktop');
 for (const guard of ['1','2','3','4','5','6','all']) {
  await evaluate(`document.querySelector('[data-watch="${guard}"]').click(); document.getElementById('watch-image').decode()`);
  assert.equal(await evaluate("document.querySelector('[data-watch][aria-pressed=true]').dataset.watch"),guard);
 }
 for (const round of ['2','4','6','8','10','all']) {
  await evaluate(`document.querySelector('[data-spawn="${round}"]').click(); document.getElementById('spawn-image').decode()`);
  assert.equal(await evaluate("document.querySelector('[data-spawn][aria-pressed=true]').dataset.spawn"),round);
 }
 await ready();
 for(const width of [390,667]){
  await send('Emulation.setDeviceMetricsOverride',{width,height:1100,deviceScaleFactor:1,mobile:true});
  const state=await evaluate(`(()=>{const buttons=[...document.querySelectorAll('button')];return {overflow:document.documentElement.scrollWidth-innerWidth,images:[...document.images].every(i=>i.complete&&i.naturalWidth>0),safe:buttons.every(n=>{const b=n.getBoundingClientRect(),r=document.createRange();r.selectNodeContents(n);return [...r.getClientRects()].every(a=>a.left>=b.left&&a.right<=b.right&&a.top>=b.top&&a.bottom<=b.bottom)})}})()`);
  assert.equal(state.overflow,0);assert.equal(state.images,true);assert.equal(state.safe,true);
  if(width===390){await evaluate("show('after')");await picture('mobile');}
 }
 assert.deepEqual(exceptions,[]);console.log('PASS map comparisons, six sight overlays, two playable videos, 390/667 mobile layout and text safety');
}finally{clearTimeout(timer);chrome.kill();}
