// The extra 24 frames on either side are for reviewing transitions at map
// scale. The engine cast itself still spans exactly 75 or 87 ticks.
import {frame,readImage,tmp} from './frames.mjs';
import {arm,chantFrame,pieces} from './chant.mjs';
import {createFrame,painterFor,col,clamp,smooth,lerp,round,shift,shape,edge,PI,sin,cos,bez,trace} from './paint.mjs';
export const padding=j=>j.actor==='eileen'?24:0;
const [ink,deep,blue,white,trim,leather,skin,light,wine,shade,hair]=col('172638 31445d 3976b5 e4e1c8 a7d7e5 bd9d68 dda77d f3c697 9e4247 89516d 822f45');
const rigs=new Map();
const view=b=>new Uint32Array(b.buffer,b.byteOffset,b.length/4);
function rig(j){
 if(rigs.has(j.key))return rigs.get(j.key);
 const sprite=view(readImage('../../../actual/assets/map-skills-20261029/'+j.key+'-actor.png'));
 const idle=createFrame(128,128);
 for(let y=0;y<128;y++)idle.color.set(sprite.subarray(2048*y,2048*y+128),128*y);
 const info={idle,terrain:view(readImage(tmp+j.key+'-terrain.png')),ready:chantFrame(j,0)};
 rigs.set(j.key,info);return info
}
function putSword(p,up,hx,hy,a,remaining){
 if(remaining<.02)return;
 const M=shift(hx,hy,a);
 const L=8+(up?35:30)*remaining,w=up?3:2.55;
 shape(p,M,[[4,-w],[L-5,-w],[L+.5,-.8],[L+.5,.7],[L-6,w],[4,w]],ink);
 shape(p,M,[[6,-w+1],[L-5,-w+1],[L-1,0],[L-6,w-1],[6,w-1]],trim);
 edge(p,M,[[7,0],[L-2,0]],up?white:0xffedd197);
 edge(p,M,[[-6,-1],[5,-1],[5,1],[-6,1]],ink);
 p.line(...M(-6,0),...M(5,0),deep);
 p.disc(...M(-6,0),2.1,ink,1);p.px(...M(-6,0),trim);
 shape(p,M,[[3,-5],[6,-5],[7,5],[3,5]],ink);
 edge(p,M,[[5,-4],[5,4]],up?wine:blue);
 p.disc(...M(4,0),1.45,leather,1);
}
function turnHair(p,x,y,turn){
 // The long lock hangs behind the neck at mid-turn instead of flipping sides.
 const d=cos(PI*turn),lift=sin(PI*turn);
 const root=[x+6*d,y+4],end=[x+29*d+3*lift,y+22+5*lift];
 const path=bez(root,[x+13*d,y+13],[x+32*d+5*lift,y+8],end);
 for(let step=0;step<3;step++)for(let n=0;n<=22;n++){
   const u=n/22,[px,py]=path(u);
   const w=5.5-u*1.5-3*smooth(.7,.99,u);
   if(step===0)p.disc(px,py,w+1,ink,1);
   else if(step===1)p.disc(px,py,w,wine,1);
   else if(n>9)p.px(px-d*(w-1),py+1,hair)
 }
}
function face(p,j,cx,cy,turn){
 const up=j.advanced,A=pieces(up);
 const side=turn<.50?1:-1;
 // Establish the same hair mass on either side of the front-facing frame.
 const g=shift(cx,cy);
 shape(p,g,[[-10,3],[-10,-4],[-6,-9],[1,-10],[7,-8],[11,0],[11,8],[4,6],[0,8],[-8,6]],ink);
 shape(p,g,[[-9,3],[-9,-4],[-5,-8],[1,-9],[6,-7],[10,0],[10,6],[4,5],[0,7],[-7,5]],wine);
 if(turn<.30||turn>.70){
  for(const [x,y,v] of A.head)if(x<72&&x>=52){
   p.px(cx+(x-62)*side,cy+y-(up?48:50),v)
  }
  if(turn>.7)p.line(cx+3,cy-1,cx+3,cy+1,ink);
 }else{
  const f=shift(cx+round((turn-.5)*11),cy);
  shape(p,f,[[-6,-2],[6,-2],[6,2],[3,6],[-2,6],[-6,3]],ink);
  shape(p,f,[[-5,-3],[5,-3],[5,2],[2,5],[-2,5],[-5,2]],skin);
  for(let s of [-1,1])p.line(...f(s*4,1),...f(s*2,1),ink);
  shape(p,f,[[-7,-4],[6,-5],[7,0],[4,-2],[2,-1],[0,-2],[-2,0],[-5,-1],[-6,2]],wine)
 }
}
export function transitionPose(j,n){
 const {idle,ready}=rig(j);
 if(n<=8)return idle;
 if(n>=23)return ready;
 const up=j.advanced,f=createFrame(128,128),p=painterFor(f);
 const grip=smooth(8,17,n),turn=smooth(13,23,n),bend=round(2*sin(PI*turn));
 const s=round(62+2*(turn-.5)),v=(up?48:50)+bend;
 const armX=round(lerp(up?44:49,52,grip)),armY=round(lerp(up?42:43,56,grip));
 const hx=round(lerp(armX,57,turn)),hy=round(lerp(armY,72,turn));
 const ang=lerp(up?-.50:-.46,.66,grip);
 const rt=round(lerp(up?74:72,79,turn)),ry=round(lerp(up?72:73,68,turn));
 // Lower the hand without a slashing arc; the blade passes behind the mantle.
 putSword(p,up,hx,hy,ang,1-smooth(14,18,n));
 turnHair(p,s,v,turn);
 arm(p,up,[69,58+bend],[round(lerp(73,75,turn)),65],[rt,ry],.52,false,false);
 p.poly([[53,56],[69,55],[72,69],[52,69]],ink);
 for(let y=54;y<128;y++)for(let x=39;x<90;x++){
  const idx=128*y+x;
  if(y<66&&(x<53||x>69))continue;
  if(y<77&&(x<45||x>82))continue;
  const useIdle=y>=77||turn<.48;
  const c=useIdle?idle.color[idx]:ready.color[idx];
  if(y<75&&x>=71&&x<=75&&c===(skin>>>0))continue;
  if(c)p.px(x,y,c)
 }
 p.disc(62,58+bend,2.4,ink,1);p.disc(62,58+bend,1.4,leather,1);
 const elbow=[round(lerp((up?43:47)-3*sin(grip*PI),50,turn)),round(lerp(53+7*grip,66,turn))];
 arm(p,up,[54,58+bend],elbow,[hx,hy],ang,true,false);
 face(p,j,s,v,turn);
 if(n<15){
  p.disc(hx,hy,3,ink,1);p.disc(hx,hy,2,skin,1);
  p.disc(hx+1,hy-1,1,light,1)
 }
 return f
}
export function bookend(j,i){
 const pre=i<0,n=pre?i+padding(j):padding(j)-1-(i-j.frames);
 const ref=frame(j,'plate',pre?0:j.frames-1);
 if(n<=8)return [ref,ref];
 const out=Buffer.from(ref),rgba=view(out),{terrain}=rig(j),f=transitionPose(j,n);
 const [x,y]=j.from,W=j.width*4;
 for(let r=0;r<128;r++)for(let u=0;u<128;u++){
   if(r>=78&&r<=89&&u>=36&&u<92)continue;
   const q=(4*y-64+r)*W+4*x-64+u;
   rgba[q]=f.color[r*128+u]||terrain[q]
 }
 return [ref,out]
}
