// Promoted Hunapu: one continuous travelling cut. One tile is 32 samples.
// Sweep curves share a single moving edge; air and snow peel off behind it.
import {col,rand,smooth,lerp,ease,PI,TAU,sin,cos,min,max,abs,floor,pow,exp,uv,fall,env,polar,shift,shape,edge,bez,trace,star,arc,sparks,flare,round} from './paint.mjs';
const mist=col('10132b 24294e 393977 7460b4 a89bed c9c9fb eff5ff');
const ice=col('091129 13234a 244071 396c9e 6fa9d5 b0e1fb e7fbff');
const sheen=col('1f2358 343769 55548c 8785c6 b4b6ec d5e4fc f3fdff');
const night=col('0b1026 161e39 222b54 334679 514e94 837ac6 ada4df');
const spike=(p,x,y,r,a,c,k,slender=.16)=>{
 const f=shift(x,y,a);
 shape(p,f,[[-r,0],[0,-r*slender],[r*.64,0],[0,r*slender]],c,k)
};
function stroke(p,A,B,start,end,c,k=1,n=66){
 if(k<=0||start>=end)return;
 let l=[],r=[];
 for(let i=0;i<=n;i++){let s=lerp(start,end,i/n);l.push(A(s));r.push(B(s))}
 p.poly(l.concat(r.reverse()),c,k)
}
function wisp(p,F,width,C,k,steps=34){
 if(k<.04||width<=.08)return;
 let l=[],r=[],m=[];
 for(let i=0;i<=steps;i++){
  const s=i/steps,[x,y]=F(s),[xx,yy]=F(s+.001);
  const h=width*pow(sin(PI*s),.81)*(1.22-.44*s)/Math.max(1e-6,Math.hypot(xx-x,yy-y));
  l.push([x-(yy-y)*h,y+(xx-x)*h]);r.push([x+(yy-y)*h,y-(xx-x)*h]);m.push([x,y])
 }
 p.poly(l.concat([...r].reverse()),C[2],k);
 p.poly(l.concat([...m].reverse()),C[4],k);
 p.polyline(l,C[5],k);p.polyline(m.slice(5,-7),C[6],k*.82);
}
function charge(p,x,y,t,front){
 // Sword raised at .12; its point drops to (x+17,y-11) on the release.
 const u=uv(t,.06,.28),a=env(t,.01,.13,.29,.414);
 if(a<=0)return;
 const pivot=[x+(t<.04?14:t<.12?17:t<.28?14:t<.32?14:17),y+(t<.04?-21:t<.12?-11:t<.28?-18:t<.32?-21:-11)];
 if(!front){
  for(let i=0;i<2;i++){
   let b=-1.12+3.6*u+i*PI;
   arc(p,x,y+9,25-7*u,7-2*u,b,b+2.48,s=>sin(PI*s)*1.9*a,i?ice:mist,a,.33)
  }
  for(let i=0;i<15;i++){
   const q=uv(t,.03+.099*rand(i,31),.306),r=(1-q*q)*(14+21*rand(i,41)),b=i*2.4+q*1.1;
   const A=polar(...pivot,r,b,.8),B=polar(...pivot,r+(1-q)*7,b-.16,.8);
   p.line(...A,...B,ice[4],a*.68);p.dot(...A,mist[6],a)
  }
 }else{
  p.glow(...pivot,17,ice[4],a*.54);
  star(p,...pivot,(2+5*u)*a,ice,a,.72);
  if(t>.255){
   const v=uv(t,.255,.39),P=q=>polar(x+1,y-8,22,-1.79+v*2.42-q*1.66,1);
   wisp(p,P,3*a,ice,a,18)
  }
 }
}
function position(t){
 if(t<.48)return 16+10*smooth(.31,.48,t);
 if(t<=.66)return 26+121*uv(t,.48,.66)**1.04;
 return 147+32*ease.outCubic(uv(t,.66,1.04))
}
function slash(p,x,y,t){
 const birth=smooth(.306,.533,t),shatter=smooth(.698,1.14,t);
 const k=env(t,.305,.389,.81,1.061);
 if(k<=.015)return;
 const dive=smooth(.46,.86,t),X=x+position(t),Y=y-7+6*dive;
 const h=(.17+.83*birth)*(1+.055*shatter),span=min(.15+.85*birth,(X-x+17)/121);
 // A windswept, off-axis crescent. Its upper tip trails almost all the way
 // back to the swordsman. The blade rolls underneath in the follow-through.
 const tilt=.06+.21*dive+.17*shatter;
 function curve(s,z=0){
  const b=lerp(-1.74,1.45,s)+tilt;
  const m=max(0,sin(PI*s));
  const width=(2.5+33*birth)*(.49+.51*span)*(1-.91*shatter)*m**.8*(.73+.52*s);
  const r=z*width;
  return [X+span*(92*(cos(b)-1)+23*sin(b)-12*(1-s)**3)-r*cos(b),Y+h*(73*sin(b)+7*(s-.5))-r*sin(b)*.81]
 }
 const trail=uv(t,.312,.508),start=.022+.42*shatter+.35*(1-birth),end=min(.997,.43+.567*trail)-.13*shatter;
 const face=z=>s=>curve(s,z);
 const band=(a,b,lo,hi,c,alpha=1)=>stroke(p,face(a),face(b),max(lo,start),min(hi,end),c,alpha*k,88);
 if(end<=start)return;

 // A few dark brush strokes track the blade, staying clear of the open centre.
 for(let i=0;i<4;i++){
  const lo=[.09,.275,.48,.59][i]+.053*sin(11*t+i),hi=lo+[.21,.33,.31,.3][i];
  const l=max(start,lo),r=min(end,hi);
  if(l>=r)continue;
  const w=u=>curve(lerp(l,r,u),1.05+.13*i+.10*sin(u*5+i+t*5));
  wisp(p,w,[1.1,2.5,1.5,1.7][i]*birth*(1-shatter),i%2?night:mist,k*.97)
 }
 // Snow rolls off the inner edge in small, tapering eddies.
 if(t>.48&&t<.90)for(let i=0;i<9;i++){
   let u=rand(i,233),s=.22+.59*u,q=uv(t,.475+.1*u,.86+.09*u);
   let a=sin(PI*q),P=curve(s,.79),d=(16+rand(i,35)*37)*a;
   let w=bez(P,[P[0]-d*.42,P[1]-7],[P[0]-d*.72,P[1]+9*sin(i+t*11)],[P[0]-d,P[1]+12*sin(i*4+6*t)]);
   if(a>.2)trace(p,w,.17,.94,i%2?mist[5]:ice[3],a*.65,21)
 }
 // A thin lavender echo separates from the edge. Its break follows the
 // same strike, never crossing the first blade or triggering a second hit.
 for(let q of [0,1]){
  const A=s=>{
   const b=lerp(max(start,.04+.28*q),min(end,.71+.26*q),s);
   const [px,py]=curve(b,0),angle=-1.74+3.19*b+tilt,rr=(q?8:4)+13*shatter;
   return [px+rr*cos(angle),py+rr*sin(angle)];
  };
  if(end>.35+.23*q)wisp(p,A,(q?.8:1.6)*k,q?ice:mist,k*(q?.59:.94),55)
 }
 // Midnight inside, silvery edge, strands of air swept back along the cut.
 band(.02,1.02,.0,1,night[0]);
 band(.01,.85,.016,.983,night[2]);
 band(.23,.77,.081,.935,night[4]);
 band(.025,.59,.025,.971,mist[2]);
 band(.03,.37,.02,.986,mist[3]);
 band(.024,.211,.02,.986,ice[4]);
 band(.01,.12,.015,.993,ice[5]);
 band(-.015,.047,.02,.994,sheen[6]);
 const silk=[
  [.038,.578,.93,.31,1,2.45],[.143,.72,.92,.51,0,1.47],[.214,.92,.97,.56,1,1.75],
  [.391,.84,.69,.12,0,1.4],[.275,.64,.44,.15,0,.64],[.40,.986,.98,.25,1,1.9]
 ];
 for(let i=0;i<silk.length;i++){
   let [a,b,r,l,mode,width]=silk[i];
   a=max(start,a+.031*sin(t*12+i));b=min(end,b+.024*sin(i*3-t*8));if(a>=b)continue;
   let W=q=>curve(lerp(a,b,q),lerp(r,l,q)+sin(PI*q)*(.11*sin(10*t+i)-.09));
   wisp(p,W,width*k*(1-shatter*.71),mode?mist:ice,k,48)
 }
 for(let i=0;i<26;i++){
  let s=lerp(.07,.96,rand(i,7)),l=.017+rand(92,i)*.12;
  if(s<start||s+l>end)continue;
  const z=.27+.68*rand(i,20),c=i%3?night[1]:mist[4];
  trace(p,u=>curve(s+l*u,z-.15*u),0,1,c,k*.82,10)
 }
 // The highlight travels down the arc in the direction of the hand.
 let gloss=lerp(.13,.89,uv(t,.425,.935));
 for(let i=0;i<54;i++){
  let s=lerp(start,end,i/53),P=curve(s,.036);
  let m=exp(-((s-gloss)**2)/.015);
  p.glow(...P,10+m*10,i<24?mist[3]:ice[4],k*(.155+.32*m)*span*min(1,(end-start)*2.2))
 }
 trace(p,face(0),start,end,ice[6],k,130);
 if(gloss<end&&gloss>start&&t>.488){
  const P=curve(gloss,.013);
  spike(p,...P,13*k,-.22,ice[6],k,.072);star(p,...P,6.8*k,sheen,k,1.48)
 }
 // Dissolve by opening gaps from the tips instead of fading a single decal.
 for(let i=0;i<18;i++){
  let v=rand(i,45),s=.065+.89*v,dd=t-(.48+.29*rand(i,57)),q=uv(dd,0,.36);
  if(s>end||s<start||q===0||q===1||s<.22||s>.86)continue;
  let P=curve(s,1+q*.36),a=-1.74+3.19*s+tilt;
  let W=[P[0]-q*22,P[1]+14*q*sin(a)];
  let f=bez(P,[P[0]-10,P[1]+6*sin(a)],W,[W[0]-9,W[1]+8*cos(a)]);
  trace(p,f,0,1,ice[i%3?4:6],k*sin(q*PI),13)
 }
}
function spray(p,x,y,t){
 for(let n=0;n<63;n++){
  const start=.475+.23*rand(29,n),q=uv(t,start,start+.23+.36*rand(n,93));
  if(q<=0||q>=1)continue;
  const d=position(start),m=rand(n,19)*2-1,dx=rand(4,n)*49+10;
  const cx=x+d-28*m*m+dx*ease.outCubic(q),cy=y-5+m*(43+18*q)+19*q*q-12*sin(PI*q);
  const a=sin(PI*q)**.62;
  if(n%5===0){
   const k=shift(cx,cy,1.15*n+q*4,a*(.4+rand(n,146)*.8));
   shape(p,k,[[-5,0],[2,-2],[5,1],[-2,2]],night[0]);
   shape(p,k,[[-5,0],[2,-2],[1,0],[-2,1]],ice[4]);edge(p,k,[[-5,0],[2,-2]],ice[6]);
  }else{
   p.line(cx-(1-q)*dx*.31,cy+2-4*q,cx,cy,n%3?mist[4]:ice[5],a);
   p.dot(cx,cy,ice[6],a);
   if(n%6===1)star(p,cx,cy,a*3.5,ice,a)
  }
 }
}
export function moonsweep(p,j,t,front){
 const x=j.from[0]*2,y=j.from[1]*2;
 if(j.part!=='sweep')charge(p,x,y,t,front);
 if(j.part==='caster')return;
 if(front){
  for(let i=0;i<j.targets.length;i++){
   const h=j.targets[i],d=t-h.hit;
   if(d<0||d>.38)continue;
   const [X,Y]=[h.pos[0]*2,h.pos[1]*2-7],k=fall(d,.018,.145);
   if(k>.02){
    const angle=-.79+.06*i;
    p.glow(X,Y,18,ice[5],k*.81);spike(p,X,Y,22*k,angle,ice[4],k,.15);
    spike(p,X,Y,18*k,angle,ice[6],k,.086);
    star(p,X,Y,6*k,sheen,k,1.22)
   }
   sparks(p,X,Y,d,12,ice,34+i,27,.33,.69,-.21,2.7)
  }
  return
 }
 slash(p,x,y,t);spray(p,x,y,t)
}
