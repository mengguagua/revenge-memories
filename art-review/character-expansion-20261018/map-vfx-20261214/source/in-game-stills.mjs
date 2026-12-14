import fs from 'node:fs'
import {execFileSync as run} from 'node:child_process';
import {jobs,store} from './frames.mjs';
import {sample} from './composite.mjs';
const dir='/private/tmp/map-vfx-integration-1214/';
const mont=(list,tile,w,h,name)=>run('magick',['montage','-font','/System/Library/Fonts/Helvetica.ttc',...list,'-background','#17263d','-tile',tile,'-geometry',w+'x'+h+'+2+2','-quality','93',dir+name+'.jpg']);
function read(j,n){
 const w=j.width*4,h=j.height*4,buf=Buffer.alloc(w*h*4),f=fs.openSync(dir+j.key+'.rgba','r');
 if(fs.readSync(f,buf,0,buf.length,n*buf.length)!==buf.length)throw Error(j.key+' '+n);
 fs.closeSync(f);let name=dir+j.key+n+'.png';store(name,w,h,buf);return name
}
mont(jobs.map(j=>read(j,Math.round(sample[j.key]*60))),'3x3',456,285,'peaks');
const times=[[11,20,31],[10,26,35],[4,17,29],[6,17,33],[19,32,39],[11,27,43],[16,27,66],[13,27,49],[20,72,99]];
mont(jobs.flatMap((j,i)=>times[i].map(t=>read(j,t))),'3x9',290,181,'phases');
