import {writeFileSync,mkdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {resolve,dirname} from 'node:path';
import * as mod from '../source/pixelfx-work/src/fx/revenge/cross-arrow-rain.js';
import {createFrame,clearFrame,createFx,composite} from '../source/pixelfx-work/src/core/index.js';
import {encodePNG} from '../source/pixelfx-work/tools/lib/png.mjs';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'..'),W=88,H=120,FPS=30,N=23,COLS=8;
const inst=createFx(mod,{x:44,y:96,seed:13}),sheets={};for(const layer of ['back','front'])sheets[layer]=new Uint8ClampedArray(COLS*W*Math.ceil(N/COLS)*H*4);
let last=0;
for(let i=0;i<N;i++){
 const t=Math.min(.72,i/FPS);if(i)inst.update(t-last);last=t;
 for(const layer of ['back','front']){
  const f=createFrame(W,H);inst.draw(f,layer);const a=composite(f,new Uint8ClampedArray(W*H*4));
  if(i===N-1&&a.some((v,k)=>k%4===3&&v!==0))throw Error('last frame is not empty');
  for(let y=0;y<H;y++){const to=(((Math.floor(i/COLS)*H+y)*COLS*W)+(i%COLS)*W)*4;sheets[layer].set(a.slice(y*W*4,(y+1)*W*4),to);}
 }
}
for(const layer of ['back','front'])writeFileSync(resolve(root,'assets',`rain-${layer}.png`),encodePNG(COLS*W,Math.ceil(N/COLS)*H,sheets[layer]));
writeFileSync(resolve(root,'source/fx-meta.json'),JSON.stringify({native_frame:[W,H],anchor:[44,96],fps:FPS,frames:N,columns:COLS,duration:.72,loop:false,seed:13,global_start:.35,global_contact:.60,last_frame_empty:true,source:'source/pixelfx-work/src/fx/revenge/cross-arrow-rain.js'},null,2));
console.log('Native rain baked: 23 frames, 2 layers, clean end.');
