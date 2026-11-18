// Pickup glints adapted from Sprite Fusion's open-source pickup
// (https://www.spritefusion.com/pixel-art-vfx/pickup), MIT, Copyright (c) 2026 Hugo Duprez.
import { hex,clamp,TAU } from '../../core/index.js';
import { glint } from './_lib.js';
export const meta={name:'Map treasure opening',desc:'Native map-scale warm light, six sparks and quiet afterglow.',size:[40,40],origin:[20,34],duration:2,loop:false,fps:20,bg:'ground',options:{seed:3}};
const C=['#8a5b2a','#cf9d47','#f0cb77','#fff1bc','#fff9df'].map(hex);
export function draw(p,t){
 if(t>=2)return;
 const u=clamp(t/.3,0,1),fade=clamp((1.7-t)/.9,0,1);
 if(t<.38){
  const a=1-t/.38;
  p.glow(0,-8,9,C[2],.34*a);
  p.line(-4,-8,4,-8,C[3],a);
  p.line(0,-13,0,-4,C[4],a);
 }
 for(let i=0;i<6;i++){
  const age=t-i*.025;if(age<0||age>1.35)continue;
  const k=age/1.35,a=(i/6)*TAU-.65;
  const r=3+11*(1-Math.pow(1-clamp(k*1.8,0,1),3));
  const x=Math.round(Math.cos(a)*r),y=Math.round(-9+Math.sin(a)*r-k*4);
  const size=k<.62?2:1;
  glint(p,x,y,size,i%2?C[3]:C[2],fade*.35);
 }
 for(let i=0;i<4;i++){
  const age=t-.2-i*.11;if(age<0||age>1.25)continue;
  const x=Math.round((i%2?1:-1)*(3+i)),y=Math.round(-7-age*10);
  p.dot(x,y,age<.7?C[3]:C[1],clamp((1.25-age)*1.6,0,1));
 }
}
