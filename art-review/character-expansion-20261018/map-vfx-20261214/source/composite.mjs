import {grade,shadeOf} from './grade.mjs';
import {castPlate} from './chant.mjs';
import {frame,jobs,tmp,readImage,store} from './frames.mjs';
import {env,smooth,createFrame,painterFor,hex} from './paint.mjs';
import {blade,bows} from './blades.mjs';
import {fire,heal} from './spells.mjs';
import {ward} from './ward.mjs';
const effects={hunapu_base:blade,hunapu_advanced:blade,hunapu_bow:bows,eileen_base:fire,eileen_advanced:fire,healer:heal,saint:heal,bastion:ward,cross_rain:bows};
const terrains=new Map();
const view=b=>new Uint32Array(b.buffer,b.byteOffset,b.length>>2);
const text=new Set('d98f8c e8aaa5 38262d b2e6bc 243b31'.split(' ').map(c=>hex(c)>>>0));
export const sample={hunapu_base:.62,hunapu_advanced:.67,hunapu_bow:.595,eileen_base:.78,eileen_advanced:.97,healer:.81,saint:.88,bastion:.61,cross_rain:1.86};
export function compose(j,i){
 const t=i/60,w=j.width*2,h=j.height*2,W=w*2,H=h*2,raw=frame(j,'plate',i),rgba=view(raw),draw=effects[j.key];
 
 if(!terrains.has(j.key))terrains.set(j.key,view(readImage(tmp+j.key+'-terrain.png')));
 const terrain=terrains.get(j.key);
 if(j.actor==='eileen')castPlate(j,t,rgba,terrain);
 if(!i||i===j.frames-1)return raw;
 const back=createFrame(w,h),front=createFrame(w,h);
 draw(painterFor(back),j,t,false);draw(painterFor(front),j,t,true);
 grade(j,back);grade(j,front);
 const v=env(t,.02,.24,j.seconds-.37,j.seconds-.026),shade=shadeOf(j)*v;
 const protectedUI=new Uint8Array(w*h);
 // Units that are outside the actual target list always read in front of the wave.
 for(const [x,y] of j.other){
  if(j.key.startsWith('hunapu_'))for(let r=-27;r<=13;r++)protectedUI.fill(1,(2*y+r)*w+2*x-14,(2*y+r)*w+2*x+15);
 }
 for(const [x,y] of [j.from,...j.other,...j.targets.map(x=>x.pos)]){
  for(let r=6;r<14;r++)protectedUI.fill(1,(2*y+r)*w+2*x-15,(2*y+r)*w+2*x+15);
  if(t>=j.status&&j.status>0)for(let r=0;r<13;r++)protectedUI.fill(1,(2*y+r)*w+2*x+4,(2*y+r)*w+2*x+17)
 }
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
   const p=y*W+x,s=(y>>1)*w+(x>>1),value=rgba[p],unit=value!==terrain[p];
   let R=value&255,G=(value>>8)&255,B=(value>>16)&255;
   const f=front.color[s],l=front.light[s],b=back.color[s],g=back.light[s];
   if(unit){
    if(protectedUI[s]||text.has(value)||(!f&&!l&&!g))continue;
    const extra=.085;
    R+=extra*(g&255);G+=extra*((g>>8)&255);B+=extra*((g>>16)&255);
   }else{
    if(b){R=b&255;G=(b>>8)&255;B=(b>>16)&255}
    else{R*=1-shade;G*=1-.94*shade;B*=1-.72*shade}
    if(g){
      R+=(g&255)*(b?.32:.8);G+=((g>>8)&255)*(b?.32:.8);B+=((g>>16)&255)*(b?.32:.8)
    }
   }
   if(f){
    const a=unit?.65:1;
    R=R*(1-a)+(f&255)*a;G=G*(1-a)+((f>>8)&255)*a;B=B*(1-a)+((f>>16)&255)*a;
   }
   if(l){
    const a=unit?.35:f?.33:.65;
    R+=(l&255)*a;G+=((l>>8)&255)*a;B+=((l>>16)&255)*a;
   }
   rgba[p]=0xff000000|(Math.min(255,B+.5)<<16)|(Math.min(255,G+.5)<<8)|Math.min(255,R+.5)
 }
 return raw;
}
