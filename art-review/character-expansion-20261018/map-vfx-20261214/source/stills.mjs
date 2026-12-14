import {compose,sample} from './composite.mjs';
import {jobs,store,tmp} from './frames.mjs';
import {execFileSync} from 'node:child_process';
const names=[];
const times=process.argv.slice(2).map(Number);
for(let j of jobs){
  let times1=times.length?times:[sample[j.key]];
  for(let t of times1){
   const i=Math.round((times.length?(j.key==='cross_rain'?t*2:t):t)*60),k=Math.min(i,j.frames-1);
   const name=tmp+j.key+'-'+i+'.png';store(name,j.width*4,j.height*4,compose(j,k));names.push(name)
  }
}
execFileSync('magick',['montage','-font','/System/Library/Fonts/Helvetica.ttc',...names,'-tile',times.length?'3x9':'3x3','-background','#0e1726','-geometry',times.length?'336x210+1+1':'516x323+2+2','qa/'+(times.length?'phases':'peaks')+'.png']);
