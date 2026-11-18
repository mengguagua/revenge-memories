import {writeFileSync} from 'node:fs';import {fileURLToPath} from 'node:url';import {resolve,dirname} from 'node:path';
import * as mod from '../source/pixelfx-work/src/fx/revenge/cross-arrow-rain.js';
import {TIMING} from '../ballistics.mjs';
import {createFrame,createFx,composite} from '../source/pixelfx-work/src/core/index.js';
import {encodePNG} from '../source/pixelfx-work/tools/lib/png.mjs';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'..'),[W,H]=mod.meta.size,FPS=mod.meta.fps,N=Math.round(mod.meta.duration*FPS)+1,COLS=8;
const inst=createFx(mod,{x:0,y:0,seed:13}),sheets={};for(const layer of ['back','front'])sheets[layer]=new Uint8ClampedArray(COLS*W*Math.ceil(N/COLS)*H*4);
let last=0;
for(let i=0;i<N;i++){const t=Math.min(mod.meta.duration,i/FPS);if(i)inst.update(t-last);last=t;
 for(const layer of ['back','front']){const f=createFrame(W,H);inst.draw(f,layer);const a=composite(f,new Uint8ClampedArray(W*H*4));if(i===N-1&&a.some((v,k)=>k%4===3&&v!==0))throw Error('last frame is not empty');for(let y=0;y<H;y++){const to=(((Math.floor(i/COLS)*H+y)*COLS*W)+(i%COLS)*W)*4;sheets[layer].set(a.slice(y*W*4,(y+1)*W*4),to);}}}
for(const layer of ['back','front'])writeFileSync(resolve(root,'assets',`rain-${layer}.png`),encodePNG(COLS*W,Math.ceil(N/COLS)*H,sheets[layer]));
writeFileSync(resolve(root,'source/fx-meta.json'),JSON.stringify({native_frame:[W,H],anchor:[0,0],fps:FPS,frames:N,columns:COLS,duration:mod.meta.duration,loop:false,seed:13,global_start:TIMING.release,global_contact:TIMING.impact,last_frame_empty:true,continuous_parabola:true,velocity_aligned:true,source:'source/pixelfx-work/src/fx/revenge/cross-arrow-rain.js'},null,2));console.log('Native ballistic rain:',N,'frames, 2 layers, clean end.');
