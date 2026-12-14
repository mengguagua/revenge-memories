import {col,clamp,rand,smooth,lerp,ease,PI,sin,cos,atan2,min,max,uv,fall,env,shift,shape,edge,bez,trace,ribbon,star,arc,sparks,flare} from './paint.mjs';
// Spectral bow follows the map hand at (+16, -7). String and shaft contract
// together, and each arrow stays on its own tangent even after contact.
const ice=col('081122 112b42 23506c 397da0 65b9cb a9e2eb e5faff');
const steel=col('0c1021 15213d 28345f 3f5a92 7899cb b0c6e7 e5f2ff');
const violet=col('10142b 1e2144 363767 625984 958ec2 c7bfeb eeeeff');
export function missile(p,x,y,theta,length,C,k=1,big=1,fade=1){
 const M=shift(x,y,theta,k);
 const r=4.8*big,b=10*big,L=length,F=L-9*big;
 const line=(u,v,d,e,c)=>p.line(...M(u,v),...M(d,e),c,fade);
 // Dark outline and light split down the length keep the shaft visible over ice.
 for(let s of [-1.7,-1,0,1,1.7])line(-L,s,-b*.58,s,ice[0]);
 line(-L,-.62,-b*.54,-.62,C[6]);line(-L,.31,-b*.6,.31,C[4]);
 for(let s of [-1,1]){
  const arrowhead=[[1,0],[-b-2,s*(r+1.1)],[-b*.77,0]];
  shape(p,M,arrowhead,C[0],fade);edge(p,M,[...arrowhead,[1,0]],C[0],fade);
  shape(p,M,[[0,0],[-b,s*r],[-b*.65,0]],s>0?C[3]:C[5],fade);
  line(-b,s*r,0,0,s>0?C[4]:C[6]);
  const vanes=[[-L+1,0],[-L-3,s*r],[-L+3,s*r],[-F,0]];
  shape(p,M,vanes,C[2],fade);edge(p,M,vanes,C[0],fade);
  line(-L-1,s*(r-1),-L+3,s*(r-1),C[4]);line(-L+3,s*(r-1),-F,0,C[5]);
  line(-L+2,s*2,-L+4,0,C[5]);
 }
 line(-b*.8,0,0,0,C[6]);line(-b-1,-1,-b-1,1,C[5]);
 line(-F+1,-1,-F+1,1,C[4]);line(-L,0,-L+5,0,C[5]);
 p.glow(x,y,9,C[4],.40*fade);
}
function drawnBow(p,x,y,t,R){
 const pull=smooth(.08,.32,t),k=env(t,.035,.205,R+.025,R+.32);
 if(k<.01)return;
 const recoil=t>R?sin((t-R)*74)*fall(t,R,R+.22)*3:0;
 const flex=pull*fall(t,R-.03,R+.005);
 const half=(24+15*smooth(.045,.19,t))+3*(1-flex);
 const nock=[x-5-21*flex+recoil,y];
 let P=(u,v)=>[x+u,y+v];
 for(let s of [-1,1]){
  const tip=P(-12+2*flex,s*half);
  const A=bez(P(-1,0),P(8+recoil,s*8),P(9+recoil,s*17),P(-5,s*(half-11)));
  const B=bez(A(1),P(-10,s*(half-7)),P(-13,s*(half-4)),tip);
  for(let delta of [-1,1])p.line(tip[0]+delta,tip[1],nock[0]+delta,y,steel[0],k);
  p.line(...tip,...nock,ice[5],k);
  ribbon(p,A,u=>(1.4+1.6*sin(u*PI))*k,steel,k,21,.19);
  ribbon(p,B,u=>(2.3-1.6*u)*k,ice,k,14,.19);
  trace(p,A,.08,.98,ice[4],k,22);
  const near=A(.74),end=A(.94);
  shape(p,P,[[near[0]-x-2,near[1]-y],[near[0]-x+3,near[1]-y-s*4],[end[0]-x+1,end[1]-y+s*2]],ice[4],k);
  star(p,...tip,3.2*k,ice,k);
  p.glow(...A(.4),9,ice[4],.3*k)
 }
 const ready=k*fall(t,R-.012,R+.018);
 if(ready>.01){
   const length=35;
   missile(p,nock[0]+length,y,0,length,ice,1,1,ready);
   p.glow(x+10,y,13,ice[4],ready*.54);
   star(p,nock[0]+length,y,3.2*ready,ice,ready)
 }
}
export function volley(p,j,t,front){
 const x=j.from[0]*2+17,y=j.from[1]*2-7,R=j.release;
 if(!front){
  drawnBow(p,x,y,t,R);
  for(let n=0;n<14;n++){
   let q=uv(t,.03+.15*rand(n,9),R),k=sin(PI*q),a=n*2.4+.22*q;
   if(k<=.025)continue;
   let r=(1-q)*(25+12*rand(n,20)),px=x+cos(a)*r,py=y+sin(a)*r*1.3;
   p.line(px,py,px+cos(a)*3,py+sin(a)*3,steel[4],k);p.dot(px,py,ice[6],k)
  }
 }else if(t>=R&&t<R+.095){
  let u=uv(t,R,R+.095);star(p,x+2,y,6*(1-u),ice,1-u,1.4)
 }
 if(t<R||j.part==='caster')return;
 for(let i of [3,4,0,1,2]){
  const h=j.targets[i],X=h.pos[0]*2,Y=h.pos[1]*2-(i===4?1:7),dt=t-h.hit;
  const near=i<2,center=i===2,C=center?ice:near?steel:ice,L=near?24:center?35:38;
  const u=clamp((t-R)/(h.hit-R)),dx=X-x,dy=Y-y;
  const g=near?3:center?5:i===3?69:4;
  const path=q=>[x+dx*q,y+dy*q-g*q*(1-q)];
  const [tx,ty]=path(u),th=atan2(dy-g*(1-2*u),dx);
  if(dt<0){
   const z=smooth(.0,.28,u),scale=near?.24+.66*z:.32+.68*z;
   const flight=clamp((Math.hypot(tx-x,ty-y)+4)/(L*scale));
   if(!center&&flight<.18)continue;
   if(!front){
    const base=shift(tx,ty,th,scale*flight);
    for(let sign of [-1,1]){
      const trail=bez(base(-L+4,sign*2),base(-L-3,sign*4),base(-L-8,sign*2),base(-L-16,sign*1));
      trace(p,trail,.06,1,C[4],v=>z*(1-v),14)
    }
    if(!near){
     const path=bez(base(-5,0),base(-L*.50,1),base(-L*.8,-1),base(-L-9,0));
     ribbon(p,path,q=>3.9*z*sin(PI*q),C,z*.57,18,.22)
    }
    p.glow(tx,ty,14,C[4],.48*z);
    p.glow(...base(-L*.45,0),13,ice[4],.21*z)
   }else missile(p,tx,ty,th,L,C,scale*flight,near?.9:1.06,.70+.30*z)
   continue
  }
  if(dt>.32)continue;
  const hit=fall(dt,.032,.142),remain=fall(dt,.084,.227);
  if(!front){
   const v=uv(dt,0,.28);
   arc(p,X,Y+16,6+9*ease.outCubic(v),2+4*v,.2,PI*1.93,1.3,C,fall(v,.25,1),.26);
   sparks(p,X,Y,dt,13,i%2?ice:violet,75+i,23,.27,.23,th,2.36)
  }else{
   if(remain>0){
    const w=th+.04*sin(dt*107)*hit;
    missile(p,X+cos(w)*3,Y+sin(w)*3,w,L,C,(near?.81:.86)*(.88+.12*remain),near?.82:.94,remain);
   }
   // A short impact tick, aligned with the shot, leaves the tail visible.
   if(hit>0){
    const A=shift(X,Y,th,hit);
    p.glow(X,Y,16,ice[4],.72*hit);
    for(let d of [-1,1]){
     shape(p,A,[[0,0],[6,d*2],[11,d*10],[2,d*3]],C[4],hit);
     edge(p,A,[[0,0],[11,d*10]],ice[6],hit)
    }
    star(p,X,Y,hit*4,C,hit)
   }
  }
 }
}
