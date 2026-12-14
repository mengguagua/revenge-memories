import {frame,jobs,tmp,readImage} from './frames.mjs';
import {grade} from './grade.mjs';
import {createFrame,painterFor} from './paint.mjs';
import {blade,bows} from './blades.mjs';
import {fire,heal} from './spells.mjs';
import {ward} from './ward.mjs';
import {castPlate} from './chant.mjs';
import assert from 'node:assert/strict';
import fs from 'node:fs';
const out=[];
for(let j of jobs){
 const draw=({hunapu_base:blade,hunapu_advanced:blade,hunapu_bow:bows,eileen_base:fire,eileen_advanced:fire,healer:heal,saint:heal,bastion:ward,cross_rain:bows})[j.key];
 let diff=0,base=0,graded=0,num=0,hot=0,hit=0;
 const bg=j.actor==='eileen'?readImage(tmp+j.key+'-terrain.png'):null;
 for(let i=0;i<j.frames;i++){
  for(let layer of [true,false]){
   const f=createFrame(2*j.width,2*j.height);draw(painterFor(f),j,i/60,layer);
   const original=f.color.slice();grade(j,f);
   for(let k=0;k<f.color.length;k++)if(f.color[k]){
    const v=f.color[k],r=v&255,g=v>>8&255,b=v>>16&255;
    const o=original[k],R=o&255,G=o>>8&255,B=o>>16&255;
    base+=Math.max(R,G,B)-Math.min(R,G,B);graded+=Math.max(r,g,b)-Math.min(r,g,b);num++;
    if(r>b+1)hot++;
   }
  }
  if(bg){
   const buf=frame(j,'plate',i),p=Buffer.from(buf),arr=new Uint32Array(p.buffer,p.byteOffset,p.length/4),terrain=new Uint32Array(bg.buffer,bg.byteOffset,bg.length/4);
   castPlate(j,i/60,arr,terrain);
   const [x,y]=j.from.map(z=>z*4),w=4*j.width;
   for(let dy=14;dy<35;dy++){
    const start=4*((y+dy)*w+x-28);
    assert(buf.subarray(start,start+224).equals(p.subarray(start,start+224)),j.key+' HP / boots at '+i);
   }
  }
 }
 assert(graded<base);
 if(j.key==='hunapu_advanced'||j.key==='hunapu_bow')assert.equal(hot,0);
 let result={key:j.key,frames:j.frames,meanChromaBefore:+(base/num).toFixed(1),meanChromaAfter:+(graded/num).toFixed(1)};
 if(bg)result.bootAndHPCheck=true;
 out.push(result);console.log(result.key,result.meanChromaBefore,result.meanChromaAfter)
}
fs.writeFileSync('qa/grade.json',JSON.stringify(out,null,2));
