import {createFrame,createFx,clearFrame,composite} from './core/index.js';
import * as m from './fx/tide/starwhale.js';
import {createHash} from 'node:crypto';
import fs from 'node:fs';
const f=createFrame(304,176,-24,-24),fx=createFx(m,{x:184,y:106}),output=[],hr=createHash('sha256');
let ms=[],count=0; for(let i=0;i<=192;i++){
  const t=i/60;
  const st=performance.now();fx.draw(clearFrame(f));ms.push(performance.now()-st);
  const rgba=composite(f,new Uint8Array(304*176*4));hr.update(rgba);
  let n=0,g=0,over=0,k=0,where=[100,100,-100,-100],hot=0;
  for(let y=-24;y<152;y++)for(let x=-24;x<280;x++){
   const idx=(y+24)*304+x+24,c=f.color[idx],l=f.light[idx],alpha=rgba[idx*4+3];
   if(!alpha)continue;
   n++;if(alpha>=100)g++;
   if(x<0||x>=256||y<0||y>=128){if((c>>>24)>20)over++;k=Math.max(k,alpha);where=[Math.min(where[0],x),Math.min(where[1],y),Math.max(where[2],x),Math.max(where[3],y)]}
   if(rgba[4*idx]>238&&rgba[4*idx+1]>238&&rgba[4*idx+2]>238&&alpha>196)hot++;
  }
  if(over>0||k>28||hot>180||i===192||i===0)output.push({i,over,k,where,hot,n,g});
  if(over)count++;fx.update(1/60)
}
console.log('Average MS',ms.reduce((a,b)=>a+b)/ms.length,'clipped frames',count, 'max k',Math.max(...output.map(o=>o.k)), 'maxhot',Math.max(...output.map(o=>o.hot)));console.log(JSON.stringify(output.slice(0,10)));console.log(JSON.stringify(output.slice(-5)));
fs.writeFileSync('qa/bounds.json',JSON.stringify({sha256:hr.digest('hex'),count,output},null,2))
