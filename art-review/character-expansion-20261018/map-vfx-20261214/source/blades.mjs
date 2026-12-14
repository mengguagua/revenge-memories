import {moonsweep} from './moonsweep.mjs';
import {clamp,rand,smooth,mix,lerp,ease,TAU,PI,sin,cos,sqrt,hypot,atan2,min,max,abs,floor,pow,round,exp,frost,gold,sky,earth,uv,fall,env,polar,shift,shape,edge,bez,trace,ribbon,star,arc,ring,seal,sparks,flare,contact,charge,feather} from './paint.mjs';

import {volley} from './volley.mjs';
// The weapon has a single sweep. The crescent crosses a new column on each
// already-recorded depth event. The drag and dust carry on after its edge breaks.
export function blade(p,j,t,front){
 if(j.advanced)return moonsweep(p,j,t,front);
 const C=frost,B=frost,x=j.from[0]*2,y=j.from[1]*2,end=64;
 const glint=gold,grit=earth;
 if(j.part!=='sweep'&&!front){
  let k=env(t,.02,.13,.34,.52);
  if(k>0){
   ring(p,x,y+9,19+10*k,4+3*k,t*10,B,.93*k,2,3);
  }
 }
 if(j.part!=='sweep'&&front){
   charge(p,x+12,y-21,t,.04,.305,C,35,22);
   if(t>.21&&t<.47){
     const u=uv(t,.21,.44),a=env(t,.21,.30,.39,.47);
     const fn=v=>polar(x+3,y-7,25,-2.38+2.93*u-1.79*v,1);
     ribbon(p,fn,v=>a*(1-v)*4.8,C,a,14,.64);star(p,...fn(0),a*4.6,C,a)
   }
   contact(p,j,t,frost)
 }
 if(j.part==='caster'||t<.30||t>j.seconds-.012)return;
 const nt=uv(t,.30,.48),travel=t<.48?9+8*nt:(t-.48)*32/.045+17*fall(t,.48,.525);
 const dist=t<.48?travel:min(end+13,travel);
 const a=env(t,.302,.426,.69,1.04);
 const span=52*(.5+.5*ease.outCubic(nt))*(1+.11*uv(t,.6,1)),trail=34;
 const xx=x+dist+4+uv(t,.68,1.13)*20,yy=y-7;
 if(!front&&a>.01){
   // Three curved facets catch the leading light, and a fine second rim peels off.
   const F=(s,q=0)=>[xx-trail*(s*s)*(.68+.32*nt)-q-.8*cos(PI*s*2),yy+s*span+.18*q*s];
   const peel=uv(t,.66,1.14);
   const open=smooth(.39,.55,t),weight=open*fall(t,.68,.98);
   // A broad wind-wall curls around the moving edge. Every band bends back
   // at the same front, then fragments along the long direction of travel.
   if(weight>0){
    const W=31*(.2+.8*weight),lo=[],hi=[];
    for(let i=0;i<=52;i++){
     const s=i/26-1,depth=(1-s*s);
     lo.push(F(s,-5*depth));
     hi.push(F(s,W*depth*(.91+.14*sin(s*22+t*6)+.10*sin(s*46-t*21))));
    }
    p.poly([...lo,...hi.reverse()],B[0],.87*weight);
    for(let i=0;i<4;i++){
     const fn=v=>{let s=v*2-1;return F(s,(.72-i*.19)*W*(1-s*s)+1.6*sin(17*s+15*t+i))};
     ribbon(p,fn,u=>8*pow(sin(PI*u),.54)*weight,B,.97*weight,38,.31)
    }
    for(let s of [-1,1]){
     for(let j=0;j<7;j++){
      let m=.27+j*.093,A=F(s*m,-3),w=36*(1.3-.44*m);
      let f=bez(A,[A[0]-7,A[1]+s*12],[A[0]-w*.6,A[1]-s*14],[A[0]-w,A[1]+s*(6*sin(6*t+j)-9)]);
      trace(p,f,.14,.97,j%2?B[3]:B[5],weight*.91,24)
     }
     const rim=bez(F(s*.04,-8),F(s*.71,-15),F(s*.96,-12),F(s*1.09,12));
     ribbon(p,rim,u=>weight*2.7*sin(PI*u),B,weight,34,.36);
     {
       const lip=bez(F(.98*s),F(s*1.04,15),F(.81*s,26),F(.74*s,11));
       ribbon(p,lip,u=>weight*(1-u)*4,B,weight,17,.47)
     }
    }
   }
   for(let i=0;i<9;i++){
    const g=i/8*1.85-.925,delay=rand(91,i);
    const h=F(g),z=h[0]-(10+delay*33)*(1-.59*peel);
    const b=bez(h,[h[0]-22,h[1]-g*3],[z-17,h[1]-g*15],[max(x-16,z-23),yy+g*span*.47+sin(4*i+t*15)*5]);
    ribbon(p,b,v=>(2+delay*3)*(1-v)**1.35,B,.77*a,15,.58)
   }
   for(let i=0;i<3;i++){
     const o=[13,5,0][i]+(i===1?4:0)*peel;
     const fn=u=>F(u*2-1,o);
     const r=[8,10,6][i];
     ribbon(p,fn,u=>r*a*pow(sin(u*PI),.62),B,a*(i===0?.74:.99),38,.93);
   }
   for(const s of [-1,1]){
     const tip=F(s),outer=F(.58*s,-(4+3*peel));
     const path=bez(tip,[tip[0]+28,tip[1]-s*12],outer,[xx+5,yy]);
     trace(p,path,.04,.94,B[6],a*.91,22);
     star(p,...tip,4.2*a,C,a);
   }
   p.glow(xx,yy,32,B[3],a*.53)
 }
 if(front&&a>0){
  const k=a*fall(t,.58,.96);let slice=(v)=>[xx-4-trail*(v*2-1)**2,yy+span*(v*2-1)];
  trace(p,slice,.07,.93,C[6],k*.8,34);
  star(p,xx-1,yy,9*k,C,k,1.98);
 }
 if(front)return;
 for(let i=0;i<28;i++){
  const d=t-.42-rand(i,1)*.25,u=d/(.26+rand(i,23)*.36);if(u<0||u>1)continue;
  const k=fall(u,.48,1),a1=rand(4,i)*2-1,b=x+rand(i,11)*end+8+ease.outCubic(u)*54;
  const h=y+a1*42+9+u*u*16-15*sin(u*PI);
  if(i%3===0){const tr=shift(b,h,.7+i+u*6,k);shape(p,tr,[[-4,1],[-1,-3],[3,-2],[4,1],[1,3]],grit[1]);edge(p,tr,[[-3,0],[-1,-3],[2,-2]],grit[4])}
  else{p.line(b-8*(1-u),h-1,b,h,B[4],k);p.dot(b,h,glint[6],k)}
 }
}
export function arrow(p,x,y,theta,len,C,k,chief){
 const M=shift(x,y,theta,k),b=chief?4:3;
 edge(p,M,[[-len,0],[-1,0]],C[0]);edge(p,M,[[-len,-.9],[-3,-.9]],C[5]);
 shape(p,M,[[0,0],[-b*2.3,-b],[-b*1.6,0],[-b*2.3,b]],C[1]);
 shape(p,M,[[0,0],[-b*1.96,-b+.3],[-b*1.32,0],[-b*2,b-.3]],C[4]);
 edge(p,M,[[-b*2.2,-b],[0,0],[-b*2.2,b]],gold[5]);edge(p,M,[[-b*2,0],[0,0]],C[6]);
 for(let side of [-1,1]){
  shape(p,M,[[-len,0],[-len-3,3*side],[-len+2,3*side],[-len+6,0]],C[3]);
  edge(p,M,[[-len-3,side*3],[-len+2,side*3],[-len+6,0]],gold[4]);
 }
 p.glow(x,y,9,C[4],.65*k)
}
export function bows(p,j,t,front){
 if(j.key==='hunapu_bow')return volley(p,j,t,front);
 const C=sky,B=gold;
 const x=j.from[0]*2,y=j.from[1]*2,release=j.release;
 const m=j.launch.map(n=>n*2),c=j.center.map(n=>n*2);
 if(!front){
  const w=env(t,.04,.17,release,release+.23);
  if(w>.01&&j.part!=='target'){
    const slope=-PI*.355;
    for(let i=0;i<3;i++){const rad=24+6*i;arc(p,x+4,y-8,rad,rad,slope-1.14,slope+1.14,u=>(1.1+3*sin(PI*u))*w,i===1?B:C,w*(i===1?.98:.78),.6)}
    for(let d of [-1,1]){
      const P=polar(x+4,y-8,30,slope+1.14*d);star(p,...P,4.2*w,B,w);
      for(let i=0;i<5;i++){
        const angle=slope+d*(.75+i*.085),pt=polar(x+4,y-8,30,angle),tip=polar(...pt,15+3*i,angle+d*(1.38+i*.04));
        const f=bez(pt,polar(...pt,9,angle+.7*d),polar(...tip,-7,angle+d*2.1),tip);
        feather(p,f,2.9*w,i%2?B:C,w*.9)
      }
    }
  }
   if(j.part==='caster')return;
   let k=env(t,.54,1.03,1.74,2.17);
   if(k>0){
    const R=52-17*smooth(1.23,1.78,t)+16*smooth(1.78,2.1,t);
    seal(p,c[0],c[1]+6,R,t*1.4,C,k*.69,8,.51);
    for(let d of [0,PI/2,PI,PI*1.5]){
     const end=polar(...c,44,d),head=polar(...c,34,d);
     p.line(...head,...end,gold[4],k);star(p,...end,k*3,B,k)
    }
   }
   // Each spoke is limited to the four orthogonal impact cells.
   if(t>=1.70&&t<2.42){
    let a=env(t,1.70,1.785,1.95,2.42),depart=uv(t,1.78,2.4);
    for(let d of [0,PI/2,PI,PI*1.5]){
     const base=shift(c[0],c[1]-5,d),f=u=>base(51*u,0);
     ribbon(p,f,u=>a*(1.5+8*sin(u*PI)),C,a,14,.74);
     for(let i of [-1,1]){
      let F=u=>base(51*u,(4+7*sin(u*PI))*i*a);
      trace(p,F,0,1,gold[4],.90*a);
     }
     const tip=base(47+depart*11,0);star(p,...tip,6*a,B,a);
     // Four crystalline arrowheads grow out of the four impact tiles.
     const open=ease.outCubic(uv(t,1.78,1.94)),spread=11+12*open;
     for(let side of [-1,1]){
      const apex=base(42+spread*.82,0),tail=base(35,14*side*open);
      p.poly([tail,apex,base(45,0)],C[2],a);
      p.poly([base(39,9*open*side),apex,base(46,0)],C[4],a);
      p.line(...tail,...apex,B[4],a);p.line(...apex,...base(47,0),C[6],a);
      const v=base(50,side*15*open);
      p.line(...base(40,side*18*open),...v,C[4],a);star(p,...v,a*2.7,C,a);
     }
     if(t>=1.78)sparks(p,...base(38,0),t-1.78,17,C,Math.round(d*80)+1,35,.51,.48,d,1.32)
    }
    seal(p,c[0],c[1]-5,16+8*depart,t*2,B,a,4);
   }
 }
 if(front){
  charge(p,...m,t,.07,release,C,13,23);
  flare(p,...m,t-release,B,-1.14,16);
 }
 for(let i=0;i<j.targets.length;i++){
  const hit=j.targets[i],end=[hit.pos[0]*2,hit.pos[1]*2-8],d=t-hit.hit;
  const u=clamp((t-release)/(hit.hit-release)),v=hit.hit-release,main=hit.pos[0]===j.center[0]&&hit.pos[1]===j.center[1];
  const rise=j.gravity*v*v;
  const path=q=>[lerp(m[0],end[0],q),lerp(m[1],end[1],q)-rise*q*(1-q)];
  const theta=atan2(end[1]-m[1]-rise*(1-2*u),end[0]-m[0]);
  const head=path(u),A=main?B:C;
  if(t>=release&&d<0){
   if(!front){
     const tail=.265,q=max(0,u-tail);
     const fn=r=>path(lerp(u,q,r));
     ribbon(p,fn,r=>(main?5.1:3.4)*(1-r)**1.35,A,.88,16,.47);
     for(let n=0;n<6;n++){const r=(n+.4)/6,V=fn(r);star(p,V[0]+sin(i*6+n*3+14*t)*3,V[1]+cos(n+i*13+17*t)*4,(1-r)*2.5,A,1-r)}
     if(u>.63)trace(p,r=>{const [xx,yy]=fn(r);return[xx+(i%2?1:-1)*6*r,yy]},.16,.9,C[5],.67)
   }else{
     arrow(p,...head,theta,29,A,.76+.24*smooth(0,.17,u),main);
     if(main||u>.69)star(p,...head,(main?4:2.5)+sin(u*15)*1,A,.86)
   }
  }
  if(d>=0&&d<.46&&!front){
    const k=fall(d,.11,.42),g=shift(...end,theta);
    edge(p,g,[[-14,0],[0,0]],A[2],k);
    ring(p,end[0],end[1]+15,7+13*ease.outCubic(d/.46),3+4*d/.46,t*9,A,k,1.6,2)
  }
 }
 if(front)contact(p,j,t,gold,true)
}
