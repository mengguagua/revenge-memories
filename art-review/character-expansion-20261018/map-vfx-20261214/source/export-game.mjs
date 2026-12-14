// Run from map-vfx-20261214: node source/export-game.mjs [case ...]
// Reuse the approved draw functions, not the captured frame or the example targets.
// The exported tracks are transparent, anchored to a cell / caster / weapon tip.
import fs from 'node:fs';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {createFrame,painterFor,col} from './paint.mjs';
import {contact,ring,star,flare,arc,sparks,charge,sky,gold,frost,rose,smooth,fall,ease} from './paint.mjs';
import {grade,shadeOf} from './grade.mjs';
import {blade,bows,arrow} from './blades.mjs';
import {missile} from './volley.mjs';
import {ward} from './ward.mjs';
import {fire,heal,projectileHead} from './spells.mjs';
import {chantFrame} from './chant.mjs';
import {transitionPose} from './transition.mjs';
import {jobs} from './frames.mjs';

const actual='../../../actual/',base='assets/map-vfx-20261214/',dir=actual+base;
const manifest=actual+'data/map_vfx_20261214.json',inventory='qa/game-assets.json';
fs.mkdirSync(dir,{recursive:true});
const filter=process.argv.slice(2),partial=filter.length>0;
const data=partial&&fs.existsSync(manifest)?JSON.parse(fs.readFileSync(manifest)):{root:'res://'+base,cases:{}};
const stats=partial&&fs.existsSync(inventory)?JSON.parse(fs.readFileSync(inventory)):{};
const ice=col('081122 112b42 23506c 397da0 65b9cb a9e2eb e5faff');
const steel=col('0c1021 15213d 28345f 3f5a92 7899cb b0c6e7 e5f2ff');
const sun=col('4a1428 c03628 f26419 ffa72d ffda60 fff595 fffff4');
const density=2;
function webp(name,width,height,buffer,kind,report){
 const file=dir+name;
 execFileSync('magick',['-size',width+'x'+height,'-depth','8','rgba:-','-define','webp:lossless=true','-define','webp:method=5',file],{input:buffer});
 report.push({name,kind,width,height,bytes:fs.statSync(file).size});
}
// Bake the reviewed light onto straight-alpha pixels. Glow-only samples carry
// their own opacity, not a patch cut from one particular terrain.
function rgba(f,front){
 const buf=Buffer.alloc(f.color.length*4);
 const energy=front?.65:.8,inside=front?.33:.32;
 const quant=(v,step)=>Math.min(255,Math.round(v/step)*step);
 for(let i=0;i<f.color.length;i++){
  const c=f.color[i],l=f.light[i],pos=i*4;
  if(!c&&!l)continue;
  const peak=Math.max(l&255,l>>8&255,l>>16&255);
  if(c){
   for(let k=0;k<3;k++)buf[pos+k]=quant((c>>(8*k)&255)+inside*(l>>(8*k)&255),4);
   buf[pos+3]=255;
  }else if(peak>=10){
   const alpha=Math.min(1,energy*peak/166);
   for(let k=0;k<3;k++)buf[pos+k]=quant(88+energy*(l>>(8*k)&255)/alpha,12);
   buf[pos+3]=quant(255*alpha,8);
  }
 }
 return buf
}
function tight(buf,w,h,ox,oy){
 let x0=w,x1=0,y0=h,y1=0;
 for(let i=0;i<w*h;i++)if(buf[i*4+3]){
  const x=i%w,y=Math.floor(i/w);
  x0=Math.min(x,x0);x1=Math.max(x,x1);y0=Math.min(y,y0);y1=Math.max(y,y1)
 }
 if(x0===w)return null;
 assert(x0>0&&x1<w-1&&y0>0&&y1<h-1,'clipped artwork at '+[x0,x1,y0,y1]);
 const width=x1-x0+1,height=y1-y0+1,out=Buffer.alloc(width*height*4);
 for(let y=0;y<height;y++)buf.copy(out,y*width*4,((y0+y)*w+x0)*4,((y0+y)*w+x1+1)*4);
 return {w:width,h:height,dx:x0+ox,dy:y0+oy,buf:out}
}
function pack(name,frames,spec,report){
 const limit=name==="saint"?706:768;
 let page=null;
 for(const entry of frames.sort((a,b)=>b.h-a.h)){
  if(page&&page.x+entry.w+2>limit){page.x=0;page.y=page.bottom}
  if(!page||page.y+entry.h+2>limit){
   page={x:0,y:0,bottom:0,right:0,rows:[],idx:spec.pages.length};
   spec.pages.push(page);
  }
  page.rows.push(entry);
  entry.rect.push(page.idx,page.x+1,page.y+1,entry.w,entry.h,entry.dx,entry.dy);
  page.x+=entry.w+2;page.right=Math.max(page.right,page.x);page.bottom=Math.max(page.bottom,page.y+entry.h+2)
 }
 spec.pages=spec.pages.map(P=>{
  const w=P.right,h=P.bottom,buf=Buffer.alloc(w*h*4);
  for(const e of P.rows){
   const [,x,y]=e.rect;
   for(let row=0;row<e.h;row++)e.buf.copy(buf,((row+y)*w+x)*4,row*e.w*4,(row+1)*e.w*4)
  }
  const file=name+'-'+P.idx+'.webp';webp(file,w,h,buf,'effect',report);return file
 });
}
// 60 Hz phase clock, retaining only poses that differ. Review-only idle holds
// do not extend the cast: the transitions use the lead-in and recovery ticks.
function actor(j,spec,report){
 const all=[],map=new Map(),ticks=[],ticksLeft=[];
 for(const seq of [ticks,ticksLeft]){
 for(let i=0;i<j.frames;i++){
  const tail=j.frames-1-i,t=i/60;
  let f,turning=false;
  if(i<9||tail<9){
   const u=Math.min(i,tail);
   const pose=u===0?0:8+Math.round(15*u/9);
   turning=pose<18;
   f=transitionPose(j,pose)
  }else{
   const local=i<13?.06+(i-9)*.04:tail<20?j.seconds-.33+(20-tail)*.026:t;
   f=chantFrame(j,local)
  }
  // Keep the exact sword-rest pose, leg line and foot pixels for both casts.
  // The head and sleeves turn about the same shoulder axis as the reviewed rig.
  if(seq===ticksLeft&&!turning){
   const left=f.color.slice();
   for(let y=0;y<77;y++)for(let x=0;x<125;x++)left[y*128+x]=f.color[y*128+124-x];
   f={color:left}
  }
  const buf=Buffer.from(f.color.buffer),digest=createHash('sha256').update(buf).digest('hex');
  if(!map.has(digest)){map.set(digest,all.length);all.push(buf)}
  const index=map.get(digest);
  if(i===0||seq.at(-1)[1]!==index)seq.push([i,index])
 }
 assert.equal(seq[0][1],seq.at(-1)[1]);
 }
 const columns=Math.ceil(Math.sqrt(all.length)),W=columns*128,H=128*Math.ceil(all.length/columns),pixels=Buffer.alloc(W*H*4);
 all.forEach((buf,i)=>{for(let r=0;r<128;r++)buf.copy(pixels,((Math.floor(i/columns)*128+r)*W+i%columns*128)*4,r*512,(r+1)*512)});
 const file=j.key+'-cast.webp';webp(file,W,H,pixels,'map actor',report);
 spec.actor={path:'res://'+base+file,columns,frames:all.length,frame_size:[128,128],tile_origin:[8,8],native_density:4,ticks,ticksLeft};
}
function exportCase(job){
 const {key,advanced,release,seconds}=job;
 const j={key,advanced,release,seconds,from:[0,0],center:[0,0],launch:[0,0],targets:[]};
 const caster={...j,part:'caster'},target={...j,part:'target'},wave={...j,part:'sweep'};
 const spec={shade:shadeOf(j),density,pages:[],tracks:{}},frames=[],report=[],cache=new Map();
 const single={...j,targets:[{pos:[0,3.5],hit:0}]};
 function clip(id,first,until,draw,{front=false,fps=60,bounds=[-88,-90,176,180]}={}){
  const [ox,oy,w,h]=bounds;
  const start=Math.round(first*60),keys=[];
  for(let tick=start;tick<Math.round(until*60);tick+=60/fps){
   const f=createFrame(w,h,ox,oy),p=painterFor(f);
   draw(p,tick/60);grade(j,f);
   const e=tight(rgba(f,front),w,h,ox,oy);
   if(!e){keys.push([]);continue}
   const hash=createHash('sha256').update(e.buf).update([e.w,e.h,e.dx,e.dy].join(',')).digest('hex');
   if(!cache.has(hash)){e.rect=[];cache.set(hash,e.rect);frames.push(e)}
   keys.push(cache.get(hash))
  }
  if(keys.length)spec.tracks[id]={start,fps,frames:keys}
 }
 const flash=(C,small)=>clip('hit',0,.45,(p,t)=>contact(p,single,t,C,small),{front:true});
 if(key==='hunapu_base'||key==='hunapu_advanced'){
  clip('cast',0,.54,(p,t)=>{blade(p,caster,t,false);blade(p,caster,t,true)},{front:true});
  const span={bounds:[-100,-140,372,280]};
  clip('travel',.30,seconds,(p,t)=>blade(p,wave,t,false),span);
  if(!advanced){
   clip('glint',.30,1,(p,t)=>blade(p,wave,t,true),{...span,front:true});flash(frost,false)
  }else clip('hit',0,.40,(p,t)=>blade(p,{...single,part:'sweep'},t,true),{front:true})
 }else if(key==='hunapu_bow'){
  clip('cast',0,.74,(p,t)=>{bows(p,caster,t,false);bows(p,caster,t,true)});
  clip('near',0,.01,p=>missile(p,0,0,0,24,steel,1,.9),{front:true});
  clip('far',0,.01,p=>missile(p,0,0,0,38,ice,1,1.06),{front:true});
  clip('hit',0,.34,(p,t)=>{
   sparks(p,0,0,t,13,ice,79,23,.27,.23,0,2.36);
   flare(p,0,0,t,ice,0,14)
  },{front:true});
  clip('ripples',0,.30,(p,t)=>arc(p,0,16,6+9*ease.outCubic(t/.3),2+4*t/.3,.2,Math.PI*1.93,1.3,ice,fall(t,.075,.30),.26));
 }else if(key.startsWith('eileen')||key==='healer'||key==='saint'){
  const healing=!key.startsWith('eileen'),fn=healing?heal:fire;
  clip('cast',0,.54,(p,t)=>{fn(p,caster,t,false);fn(p,caster,t,true)},{front:true});
  clip('orb',.30,.72,(p,t)=>projectileHead(p,[0,0],t,healing,advanced,fall(t,.58,.72)));
  clip('impact',healing?.53:.42,seconds,(p,t)=>fn(p,target,t,false),{bounds:[-142,-185,284,320]});
  if(healing)clip('shine',.52,seconds,(p,t)=>fn(p,target,t,true),{front:true});
  else{flash(advanced?sun:gold,true);actor(job,spec,report)}
 }else if(key==='bastion'){
  clip('impact',0,1.17,(p,t)=>ward(p,j,t,false),{bounds:[-140,-140,280,280]});
  clip('cast',0,.37,(p,t)=>ward(p,j,t,true),{front:true});
  clip('taunt',.52,1,(p,t)=>ward(p,{...j,targets:[{pos:[0,0],taunted:true,hit:-1}]},t,true),{front:true});
  flash(gold,true)
 }else if(key==='cross_rain'){
  clip('cast',0,.72,(p,t)=>bows(p,caster,t,false));
  clip('release',0,.68,(p,t)=>bows(p,caster,t,true),{front:true});
  clip('impact',.54,2.44,(p,t)=>bows(p,target,t,false),{bounds:[-105,-120,210,240]});
  for(const main of [false,true]){
   const C=main?gold:sky;
   clip(main?'center':'side',0,.01,p=>{arrow(p,0,0,0,29,C,1,main);star(p,0,0,main?4:2.5,C,.86)},{front:true});
   clip(main?'goldRipple':'ripples',0,.45,(p,t)=>ring(p,0,15,7+13*ease.outCubic(t/.46),3+4*t/.46,(1.78+t)*9,C,fall(t,.11,.42),1.6,2))
  }
  flash(gold,true)
 }else throw Error(key);
 pack(key,frames,spec,report);
 data.cases[key]=spec;stats[key]=report;
 console.log(key,frames.length,'unique regions,',spec.pages.length,'pages,',report.reduce((a,b)=>a+b.bytes,0),'bytes, largest',Math.max(...report.map(e=>e.bytes)));
 fs.writeFileSync(inventory,JSON.stringify(stats,null,2)+'\n');
 fs.writeFileSync(manifest,JSON.stringify(data)+'\n');
}
if(filter.includes('--actors-only')){
 for(const j of jobs.filter(j=>j.actor==='eileen')){
  const report=stats[j.key].filter(entry=>entry.kind!=='map actor');
  actor(j,data.cases[j.key],report);
  stats[j.key]=report;
 }
 fs.writeFileSync(inventory,JSON.stringify(stats,null,2)+'\n');
 fs.writeFileSync(manifest,JSON.stringify(data)+'\n');
}else for(const j of jobs)if(!partial||filter.includes(j.key))exportCase(j);
