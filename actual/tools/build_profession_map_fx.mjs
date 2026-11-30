import {readFileSync,writeFileSync} from 'node:fs';import {resolve,dirname} from 'node:path';import {fileURLToPath,pathToFileURL} from 'node:url';
import {createFrame,createFx,composite,painterFor,hex} from '../../art-review/bow-knight-map-20261113/source/pixelfx-work/src/core/index.js';
import {encodePNG} from '../../art-review/bow-knight-map-20261113/source/pixelfx-work/tools/lib/png.mjs';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'../..'),review=resolve(root,'art-review/bow-knight-map-20261113'),out=resolve(root,'actual/assets/profession-map-20261118'),source=resolve(root,'actual/reports/profession-map-20261118/source/impact-adapter.mjs');
let code=readFileSync(resolve(review,'source/pixelfx-work/src/fx/revenge/cross-arrow-rain.js'),'utf8').replace("'../../core/index.js'",JSON.stringify(pathToFileURL(resolve(review,'source/pixelfx-work/src/core/index.js')).href)).replace("'../../../../../ballistics.mjs'",JSON.stringify(pathToFileURL(resolve(review,'ballistics.mjs')).href)).replace('if(age<.40)','if(false)');
writeFileSync(source,code);const mod=await import(pathToFileURL(source).href);const inst=createFx(mod,{x:0,y:0,seed:13});inst.update(1.3);
const W=72,H=80,N=43,COLS=8,fullW=256,fullH=144;
for(const layer of ['back','front']){
 const full=createFx(mod,{x:0,y:0,seed:13});full.update(1.3);const sheet=new Uint8ClampedArray(W*COLS*H*Math.ceil(N/COLS)*4);
 for(let i=0;i<N;i++){
  if(i)full.update(1/60);const f=createFrame(fullW,fullH);full.draw(f,layer);const rgba=composite(f,new Uint8ClampedArray(fullW*fullH*4));
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){const s=((y+64)*256+x+130)*4,d=((Math.floor(i/COLS)*H+y)*COLS*W+i%COLS*W+x)*4;sheet.set(rgba.subarray(s,s+4),d);}
 }
 writeFileSync(resolve(out,`cross-impact-${layer}.png`),encodePNG(W*COLS,H*Math.ceil(N/COLS),sheet));
}
// Same approved head/shaft/fletching, authored at 1 logical pixel and facing right.
const f=createFrame(24,16),p=painterFor(f),C=['#24333e','#647987','#b0c0c0','#ece7d2'].map(hex),Wc=hex('#b49368'),x=19,y=8;
p.line(x-9,y,x-2,y,C[0]);p.line(x-8,y-1,x-3,y-1,Wc);p.poly([[x,y],[x-4,y-2],[x-3,y],[x-4,y+2]],C[0]);p.poly([[x,y],[x-3,y-1],[x-2,y]],C[3]);p.line(x-3,y,x-3,y+1,C[1]);p.line(x-9,y,x-11,y-2,C[2]);p.line(x-8,y,x-10,y+2,C[3]);writeFileSync(resolve(out,'arrow.png'),encodePNG(24,16,composite(f,new Uint8ClampedArray(24*16*4))));
const stem=createFrame(10,4),s=painterFor(stem);s.line(1,1,8,1,Wc);s.line(1,2,8,2,C[0]);s.line(0,0,1,1,C[2]);writeFileSync(resolve(out,'arrow-stem.png'),encodePNG(10,4,composite(stem,new Uint8ClampedArray(10*4*4))));
console.log('Approved post-contact FX and direction-independent arrow/stem exported.');
