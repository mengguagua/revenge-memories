import {spawn} from 'node:child_process';
import {readFileSync,writeFileSync,existsSync} from 'node:fs';
import {createServer} from 'node:http';
import {resolve,dirname,extname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
const base=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const root=resolve(base,'source/upstream-full');
let sourceHtml=readFileSync(root+'/index.original.html','utf8').replace('https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js','./vendor/three/build/three.module.js').replace('https://cdn.jsdelivr.net/npm/three@0.160.0/examples/jsm/','./vendor/three/examples/jsm/');
const bridge=readFileSync(base+'/source/full-capture-bridge.inc.js','utf8'),insert=sourceHtml.lastIndexOf('</script>');
sourceHtml=sourceHtml.slice(0,insert)+'\n'+bridge+'\n'+sourceHtml.slice(insert);writeFileSync(root+'/index.html',sourceHtml);
const probe=process.argv.includes('--probe');
const types={'.html':'text/html','.js':'text/javascript','.json':'application/json','.png':'image/png'};
const server=createServer((req,res)=>{const p=resolve(root,'.'+decodeURIComponent(req.url.split('?')[0]));if(!p.startsWith(root+'/')){res.writeHead(403).end();return;}try{res.setHeader('Content-Type',types[extname(p)]||'application/octet-stream');res.end(readFileSync(p));}catch{res.writeHead(404).end();}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
const chrome=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',[
 '--headless','--no-first-run','--remote-debugging-pipe','--use-angle=swiftshader','--enable-unsafe-swiftshader',
 '--user-data-dir=/private/tmp/xsxb-full-render-'+process.pid
],{stdio:['ignore','ignore','pipe','pipe','pipe']});
let stderr='',buffer='',number=0,sessionId;
chrome.stderr.on('data',c=>stderr+=c.toString());
const pending=new Map(),exceptions=[];
chrome.stdio[4].setEncoding('utf8');chrome.stdio[4].on('data',chunk=>{buffer+=chunk;const parts=buffer.split('\0');buffer=parts.pop();for(const raw of parts){const r=JSON.parse(raw);if(r.method==='Runtime.exceptionThrown'){exceptions.push(r.params);console.error('PAGE_EXCEPTION',JSON.stringify(r.params).slice(0,1500));}const p=pending.get(r.id);if(!p)continue;pending.delete(r.id);r.error?p.reject(r.error):p.resolve(r.result);}});
function send(method,params={},session=sessionId){const id=++number;chrome.stdio[3].write(JSON.stringify({id,method,params,sessionId:session})+'\0');return new Promise((resolve,reject)=>pending.set(id,{resolve,reject}));}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description||JSON.stringify(r.exceptionDetails));return r.result.value;}
const delay=ms=>new Promise(r=>setTimeout(r,ms));
function save(path,data){writeFileSync(path,Buffer.from(data.split(',')[1],'base64'));}
const timer=setTimeout(()=>{console.error('FULL_RENDER_TIMEOUT',stderr.slice(-2200));chrome.kill();server.close();process.exit(2);},480000);
try{
 const{targetId}=await send('Target.createTarget',{url:'about:blank'});({sessionId}=await send('Target.attachToTarget',{targetId,flatten:true}));
 await send('Runtime.enable');await send('Page.enable');
 await send('Emulation.setDeviceMetricsOverride',{width:768,height:512,deviceScaleFactor:1,mobile:false});
 await send('Page.navigate',{url:`http://127.0.0.1:${server.address().port}/index.html?rec=1&w=512&h=256`});
 for(let i=0;i<200;i++){if(await evaluate('Boolean(window.COMPLETE)'))break;await delay(100);}
 const setup=await evaluate('COMPLETE.setup()');
 if(!setup?.ready)throw Error('Complete renderer not ready');
 writeFileSync(base+'/source/full-setup.json',JSON.stringify(setup,null,2));
 console.log('FULL_RENDER_READY',setup.gl,'layers',setup.layers,'emission',JSON.stringify(setup.emit));
 const config=JSON.parse(readFileSync(base+'/source/full-config.json'));
 const fingerprint=createHash('sha256').update(JSON.stringify(config)+readFileSync(base+'/source/full-capture-bridge.inc.js')+readFileSync(root+'/index.original.html')).digest('hex');
 const records=[];const selected=probe?[87,92,99,115]:config.frames;
 for(const n of selected){
  const path=base+`/source/full-frames/${String(n).padStart(4,'0')}.png`;
  if(!probe&&existsSync(path)&&existsSync(path+'.json')){const saved=JSON.parse(readFileSync(path+'.json'));if(saved.fingerprint===fingerprint){records.push(saved);continue;}}
  const t=n/60;
  const phases=config.phases.map(p=>({...p,time:setup.emit.a+(p.lead||0)+(t-p.onset)*p.rate})).filter(p=>t>=p.onset&&p.time>=0&&p.time<=config.sourceDuration);
  if(!phases.length)continue;
  const plate='data:image/png;base64,'+readFileSync(base+`/source/full-plates/${String(n).padStart(4,'0')}.png`).toString('base64');
  const r=await evaluate(`COMPLETE.render(${JSON.stringify(plate)},${JSON.stringify(phases)})`);
  save(path,r.image);const row={frame:n,time:t,phases,counts:r.counts,fingerprint};writeFileSync(path+'.json',JSON.stringify(row));records.push(row);
  if(probe||n%12===0)console.log('FULL_FRAME',n,JSON.stringify(r.counts));
 }
 if(!probe){
  for(let i=0;i<73;i++){
   const path=base+`/source/reference-full/${String(i).padStart(4,'0')}.png`;
   if(existsSync(path))continue;
   const r=await evaluate(`COMPLETE.reference(${i/30})`);save(path,r.image);
   if(i%15===0)console.log('FULL_REFERENCE',i,JSON.stringify(r.counts));
  }
 }
 const report={passed:exceptions.length===0,probe,source:'Original XSXB WebGL shader, composer, bloom and particle functions; original fable example textures and recipe',setup,records,exceptions};
 writeFileSync(base+`/qa-v3/full-render${probe?'-probe':''}.json`,JSON.stringify(report,null,2));
 console.log('FULL_RENDER_COMPLETE',records.length,'exceptions',exceptions.length);
}catch(e){console.error(e);console.error(stderr.slice(-2500));process.exitCode=1;}
finally{clearTimeout(timer);chrome.kill();server.close();}
