import {spawn} from 'node:child_process';
import {readFileSync,writeFileSync,mkdirSync,existsSync} from 'node:fs';
import {createServer} from 'node:http';
import {resolve,dirname,extname} from 'node:path';
import {fileURLToPath} from 'node:url';
const base=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const original=resolve(base,'../xsxb-slash-20261114/source/upstream-full');
let html=readFileSync(original+'/index.original.html','utf8').replace('https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js','/vendor/three/build/three.module.js').replace('https://cdn.jsdelivr.net/npm/three@0.160.0/examples/jsm/','/vendor/three/examples/jsm/');
const bridge=readFileSync(resolve(original,'../full-capture-bridge.inc.js'),'utf8')+'\n'+readFileSync(base+'/source/runtime-bridge.inc.js','utf8');
const at=html.lastIndexOf('</script>');html=html.slice(0,at)+bridge+'\n'+html.slice(at);writeFileSync(base+'/source/runtime.original-adapter.html',html);
const server=createServer((req,res)=>{const url=decodeURIComponent(req.url.split('?')[0]);if(url==='/runtime.html'){res.setHeader('Content-Type','text/html');res.end(html);return;}const p=resolve(original,'.'+url);if(!p.startsWith(original+'/')){res.writeHead(403).end();return;}try{res.setHeader('Content-Type',{'.js':'text/javascript','.png':'image/png','.json':'application/json'}[extname(p)]||'application/octet-stream');res.end(readFileSync(p));}catch{res.writeHead(404).end();}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));
const chrome=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless','--no-first-run','--remote-debugging-pipe','--use-angle=swiftshader','--enable-unsafe-swiftshader','--user-data-dir=/private/tmp/xsxb-runtime-bake-'+process.pid],{stdio:['ignore','ignore','pipe','pipe','pipe']});
let stderr='',buffer='',number=0,sessionId;const pending=new Map(),exceptions=[];
chrome.stderr.on('data',c=>stderr+=c.toString());chrome.stdio[4].setEncoding('utf8');chrome.stdio[4].on('data',chunk=>{buffer+=chunk;const parts=buffer.split('\0');buffer=parts.pop();for(const raw of parts){const r=JSON.parse(raw);if(r.method==='Runtime.exceptionThrown'){exceptions.push(r.params);console.error(JSON.stringify(r.params).slice(0,1200));}const p=pending.get(r.id);if(!p)continue;pending.delete(r.id);r.error?p.reject(r.error):p.resolve(r.result);}});
function send(method,params={},session=sessionId){const id=++number;chrome.stdio[3].write(JSON.stringify({id,method,params,sessionId:session})+'\0');return new Promise((resolve,reject)=>pending.set(id,{resolve,reject}));}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description);return r.result.value;}
const delay=ms=>new Promise(r=>setTimeout(r,ms));const save=(path,data)=>writeFileSync(path,Buffer.from(data.split(',')[1],'base64'));
const probe=process.argv.includes('--probe');const timer=setTimeout(()=>{console.error(stderr.slice(-1600));chrome.kill();server.close();process.exit(2);},480000);
try{
 const{targetId}=await send('Target.createTarget',{url:'about:blank'});({sessionId}=await send('Target.attachToTarget',{targetId,flatten:true}));await send('Runtime.enable');await send('Page.enable');
 await send('Emulation.setDeviceMetricsOverride',{width:512,height:256,deviceScaleFactor:1,mobile:false});await send('Page.navigate',{url:`http://127.0.0.1:${server.address().port}/runtime.html?rec=1&w=512&h=256`});
 for(let i=0;i<160;i++){if(await evaluate('Boolean(window.RUNTIME)'))break;await delay(100);}
 const setup=await evaluate('RUNTIME.setup()');writeFileSync(base+'/source/original-renderer.json',JSON.stringify(setup,null,2));console.log('RUNTIME_BAKER_READY',setup.gl);
 const records=[];
 if(process.argv.includes('--anchors')){
  const anchors=await evaluate('RUNTIME.anchors()');
  writeFileSync(base+'/source/source-sword.json',JSON.stringify(anchors,null,2));
  console.log('SOURCE_SWORD_ANCHORS',anchors.length);
 }else{
 for(const name of ['blue','red','silver']){
  const palette=await evaluate(`RUNTIME.profile('${name}')`);const folder=base+'/source/mattes/'+name;mkdirSync(folder,{recursive:true});const rows=[];
  for(const n of (probe?[8,13,25,48]:Array.from({length:100},(_,i)=>i))){
   const prefix=folder+'/'+String(n).padStart(3,'0');
   if(!probe&&existsSync(prefix+'.json')&&existsSync(prefix+'-normal.png')){rows.push(JSON.parse(readFileSync(prefix+'.json')));continue;}
   const time=n/120*2.8;const r=await evaluate(`RUNTIME.frame(${time},${probe})`);
   for(const k of (probe?['full','black','white','normal','additive']:['normal','additive']))save(prefix+'-'+k+'.png',r[k]);
   const row={frame:n,time,counts:r.counts,matteError:r.matteError};writeFileSync(prefix+'.json',JSON.stringify(row));rows.push(row);
   if(probe||n%20===0)console.log('BAKE',name,n,JSON.stringify(r.counts));
  }
  records.push({name,palette,rows});
 }
 writeFileSync(base+`/qa/bake${probe?'-probe':''}.json`,JSON.stringify({passed:exceptions.length===0,setup:{gl:setup.gl,layers:setup.layers},records,exceptions,fps:120,sourceRate:2.8},null,2));console.log('RUNTIME_BAKE_COMPLETE');
 }
}catch(e){console.error(e);console.error(stderr.slice(-1800));process.exitCode=1;}
finally{clearTimeout(timer);chrome.kill();server.close();}
