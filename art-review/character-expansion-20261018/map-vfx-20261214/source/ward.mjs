import {col,clamp,rand,smooth,lerp,ease,TAU,PI,sin,cos,sqrt,hypot,atan2,min,max,abs,floor,pow,round,exp,flame,rose,dawn,azure,gold,sky,jade,earth,uv,fall,env,polar,shift,shape,edge,bez,trace,ribbon,star,arc,ring,seal,sparks,flare,contact,charge,feather} from './paint.mjs';
const steel=col('101933 1b2a46 27416b 4275a3 83bcd7 bde1ed fdf8e8');
export function ward(p,j,t,front){
 const x=j.from[0]*2,y=j.from[1]*2,d=t-.32,a=env(t,.045,.25,.62,1.13);
 if(front){
  charge(p,x,y-8,t,.01,.25,gold,48,22);contact(p,j,t,gold,true);
  for(let h of j.targets)if(h.taunted){
   const k=env(t,.52,.57,.72,.98),px=h.pos[0]*2+10,py=h.pos[1]*2;
   if(k>.01){p.glow(px,py,14,rose[3],k*.72);star(p,px+4,py-5,k*3.6,rose,k)}
  }
  return
 }
 if(a>.01){
  arc(p,x,y+10,24,8,0,TAU,2,steel,a);
 }
 if(d<-.09)return;
 const v=ease.outCubic(uv(d,-.09,.12)),r=10+45*v+10*uv(d,.18,.77),h=y+7;
 const b=env(d,-.09,.018,.34,.80);
 if(b<.015)return;
 for(let n=0;n<16;n++){
  let angle=n*TAU/16+.079,q=rand(n,9),M=shift(x,h,angle),len=r*(.87+.36*q);
  let path=[[9,0],[16,2],[23,-2],[len*.61,-2],[len*.71,3],[len*.78,0],[len,3]];
  for(let i=0;i<3;i++)edge(p,M,path.map(([u,v])=>[u,v+i]),i===0?earth[0]:i===1?earth[4]:earth[2],b);
  edge(p,M,[[23,-2],[30,-8],[35,-8],[len*.86,-14]],earth[1],b);
 }
 ring(p,x,h,r,r*.74,t*.6,gold,b,2.8,8);
 if(d>=0)ring(p,x,h,4+r,3+r*.8,-t*2.3,earth,fall(d,.10,.49),3.5,6);
 for(let i=0;i<17;i++){
  let theta=TAU*i/17,px=x+r*cos(theta),py=h+r*.76*sin(theta),q=rand(i,2);
  let lift=env(d,-.01,.12+q*.10,.22+q*.09,.64+q*.1);
  if(lift<.01)continue;
  let R=shift(px,py,.34*cos(theta),.9+.16*q),L=(6+13*q)*lift;
  shape(p,R,[[-8,1],[-8,-L],[-1,-L-3],[6,-L],[7,2],[0,4]],earth[0],b);
  shape(p,R,[[-6,1],[-7,-L],[0,-L+2],[1,3]],earth[2],b);
  shape(p,R,[[0,-L+2],[5,-L],[6,1],[0,3]],earth[1],b);
  shape(p,R,[[-7,-L],[-1,-L-3],[6,-L],[0,-L+2]],earth[4],b);
  edge(p,R,[[-6,-L],[0,-L+2],[5,-L]],gold[5],b);
  edge(p,R,[[-1,-L+1],[-2,-L*.56],[2,-L*.4],[0,1]],gold[3],b);
  if(i%3===0)star(p,...R(0,-L),3.1*lift,gold,b)
 }
 for(let i=0;i<42;i++){
   let q=rand(i,6),u=uv(d,.07*q,.36+.45*q),ang=i*2.399,l=28+(30+35*q)*ease.outCubic(u),K=sin(PI*u);
   if(K<.02)continue;
   const P=polar(x,h,l,ang,.71);P[1]-=K*(13+24*rand(i,91));
   let M=shift(...P,7*u+i,K*(.28+rand(4,i)*.75));
   if(i%3){shape(p,M,[[-4,1],[-2,-4],[2,-3],[4,1],[2,4]],earth[1]);shape(p,M,[[-3,1],[-2,-3],[2,-2]],earth[4]);edge(p,M,[[-3,0],[-2,-3],[2,-3]],gold[5])}
   else star(p,...P,K*3,gold,b)
 }
}
