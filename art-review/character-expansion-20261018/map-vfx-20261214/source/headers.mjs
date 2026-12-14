import {jobs,readImage,tmp,store} from './frames.mjs';
import {execFileSync} from 'node:child_process';
for(const j of jobs){
 if(j.key==='saint'||j.key==='healer')continue;
 const full=readImage(tmp+j.key+'-closed.png'),strip=readImage(tmp+j.key+'-banner.png');
 let diff=0;
 for(let y=0;y<160;y++)for(let x=0;x<1456;x++){
  const k=(1456*y+x)*4;
  if(strip.readUInt32LE(k)===full.readUInt32LE(((78+y)*2556+642+x)*4))strip.writeUInt32LE(0,k);
  else diff++;
 }
 if(diff<50000||diff>65000)throw Error('Check title pixels on '+j.key);
 store(tmp+'header.png',1456,160,strip);
 execFileSync('cwebp',['-quiet','-lossless','-m','5',tmp+'header.png','-o','media/'+j.key+'-banner.webp'])
}
