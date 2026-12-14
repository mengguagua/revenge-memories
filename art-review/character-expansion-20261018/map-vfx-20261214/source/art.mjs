import {grade} from './grade.mjs';
import {jobs,store,tmp} from './frames.mjs';
import {createFrame,painterFor} from './paint.mjs';
import {blade,bows} from './blades.mjs';
import {fire,heal} from './spells.mjs';
import {ward} from './ward.mjs';
import {execFileSync} from 'node:child_process';
const keys={
 hunapu_base:[blade,.62,188,108,148],hunapu_advanced:[blade,.682,216,119,190],hunapu_bow:[bows,.265,121,116,92],
 eileen_base:[fire,.80,180,114,134],eileen_advanced:[fire,.97,228,128,252],
 healer:[heal,.82,320,109,109],saint:[heal,.91,368,54,130],bastion:[ward,.544,160,119,150],
 cross_rain:[bows,1.945,320,181,128]
}
for(let j of jobs){
 if(process.argv.length>2&&!process.argv.slice(2).includes(j.key))continue;
 const [fn,t,x,y,size]=keys[j.key],w=j.width*2,h=j.height*2,f=createFrame(w,h);
 fn(painterFor(f),j,t,false);grade(j,f);
 const b=Buffer.alloc(size*size*4);
 for(let n=0;n<size;n++)for(let m=0;m<size;m++){
   const X=x+m-Math.floor(size/2),Y=y+n-Math.floor(size/2);if(X<0||Y<0||X>=w||Y>=h)continue;
   const q=Y*w+X,c=f.color[q],l=f.light[q],k=(n*size+m)*4;
   let a=c?1:Math.max(l&255,l>>8&255,l>>16&255)/255;
   if(a<.015)continue;
   const mask=Math.min(1,Math.min(m,size-m,n,size-n)/10);
   for(let i=0;i<3;i++)b[k+i]=Math.min(255,(c>>(8*i)&255)+(l>>(8*i)&255)*(c?.26:1/a));
   b[k+3]=255*a*mask
 }
 store(tmp+'art.png',size,size,b);
 execFileSync('magick',[tmp+'art.png','-resize','96x96','-define','webp:lossless=true','media/'+j.key+'-fx.webp']);
}
