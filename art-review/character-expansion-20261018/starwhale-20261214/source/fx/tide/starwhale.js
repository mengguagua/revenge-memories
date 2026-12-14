// Original celestial cetacean, articulated in arc-length coordinates.
// The independent water, light, and constellation layers share one contact clock.
import {hex, fit, clamp, smooth, TAU, rand, lerp, mix, ease, createFrame, painterFor, clearFrame} from '../../core/index.js';
export const meta = {
  name:'Starwhale', desc:'A sunken star calls a whale of blue glass. The constellation on its back pours into one gilded breaker.',
  tags:['tide','whale','summon','one-shot'],size:[256,128], origin:[184,106],duration:3.2,fps:60,loop:false,bg:'dark',
  options:{palette:['#10132e','#172454','#24448a','#2279b1','#26b5c9','#58e4dc','#acf9ed','#f0fff9'],gold:['#873e53','#da7454','#ffb95e','#ffe49b','#fff9df'],seed:61}
};
export const IMPACT=1.70, RISE=.40;
const {sin,cos,abs,atan2,sqrt,max,min,pow,floor,round,PI,exp}=Math;
const H=106, X=184, W=256;
const fade=(a,b,x)=>1-smooth(a,b,x);
const envelope=(x,a,b,c,d)=>smooth(a,b,x)*fade(c,d,x);
const line=(p,P,c,a=1)=>p.polyline(P,c,a);
// Scanline fill of thin, curved ribbons. Test pixel centres, as in Painter.poly,
// without walking an entire bounding box for every segment of a narrow wave.
function poly(p,P,c,a=1){
  if(p.sn!==0||p.cs!==1)return p.poly(P,c,a);
  let y0=1000,y1=-1000;
  for(let i=0;i<P.length;i++){y0=min(y0,P[i][1]);y1=max(y1,P[i][1])}
  const cuts=[];
  for(let y=Math.ceil(y0-.5);y<y1-.5;y++){
    const v=y+.5;cuts.length=0;
    for(let i=0,j=P.length-1;i<P.length;j=i++){
      const b=P[i],d=P[j];
      if((b[1]>v)!==(d[1]>v))cuts.push(b[0]+(v-b[1])*(d[0]-b[0])/(d[1]-b[1]));
    }
    if(cuts.length===2&&cuts[0]>cuts[1]){const t=cuts[0];cuts[0]=cuts[1];cuts[1]=t}
    else if(cuts.length>2)cuts.sort((x,y)=>x-y);
    for(let i=0;i<cuts.length;i+=2){
      const l=Math.ceil(cuts[i]-.5),r=Math.ceil(cuts[i+1]-.5);
      const sy=floor(p.ty+v),sx=floor(p.tx+(l+.5)*p.fx);
      for(let x=0;x<r-l;x++)p.put(sx+x*p.fx,sy,c,a);
    }
  }
}
const coords=(pts,F)=>pts.map(([x,y])=>F(x,y));
const polar=(x,y,r,a,k=1)=>[x+r*cos(a),y+k*r*sin(a)];
function jewel(p,x,y,r,warm,C,A,alpha=1,skew=1){
  if(r<.5||alpha<.02)return;
  const core=warm?A[4]:C[7],edge=warm?A[2]:C[5];
  p.glow(x,y,min(22,r*2.05+2),edge,.46*alpha);p.glow(x,y,min(11,r*.92+1),core,.59*alpha);
  if(r>=2){
    const w=r*.7*skew,h=r, n=r*.19;
    poly(p,[[x-w,y],[x-n,y-n],[x,y-h],[x+n,y-n],[x+w,y],[x+n,y+n],[x,y+h],[x-n,y+n]],edge,alpha);
    p.line(x-w*.8,y,x+w*.8,y,core,alpha);p.line(x,y-h*.8,x,y+h*.8,core,alpha);
  }p.dot(x,y,core,alpha);
}
function stroke(p,fn,n,c,a=1){
  let q=fn(0);
  for(let i=1;i<=n;i++){const r=fn(i/n);p.line(...q,...r,typeof c==='function'?c(i/n):c,a);q=r}
}
function fillet(p,fn,n,c,lo=0,hi=1,a=1){
  const L=[],R=[];
  for(let i=0;i<=n;i++){
    const u=i/n,[x,y,r]=fn(u),v=fn(u+.001),dx=v[0]-x,dy=v[1]-y,k=r/(Math.hypot(dx,dy)||1);
    L.push([x-dy*k*lo,y+dx*k*lo]);R.push([x-dy*k*hi,y+dx*k*hi])
  }
  poly(p,L.concat(R.reverse()),c,a)
}
// A fast breach, suspended high point, then a rapidly accelerating dive.
function phase(t){
  let q=(t-RISE)/(IMPACT-RISE);
  return q<0?q*1.55:q>1?1+(q-1)*1.82:q+.096*sin(TAU*q);
}
export function spine(t){
  const u=phase(t), nose=[61+123*u+19*sin(PI*clamp(u)),1-269*u*(1-u)+4*envelope(t,1.43,1.55,1.57,1.70)], pts=[];
  let x=nose[0],y=nose[1];
  for(let s=0;s<=116;s++){
    let a=atan2((u-.53-s*.00295)*525,148) + .08*sin(t*6-s*.062) + smooth(44,93,s)*(.39*sin(t*8.3-s*.069-.7)-.32*envelope(t,1.38,1.58,1.75,1.92));
    if(s>0){x-=cos(a);y-=sin(a)}
    pts.push([x,y,-sin(a),cos(a)]);
  }
  return (s,h=0)=>{
    const j=clamp(floor(s),0,115),f=s-j,q=pts[j],v=pts[j+1];
    return [lerp(q[0],v[0],f)+h*lerp(q[2],v[2],f),lerp(q[1],v[1],f)+h*lerp(q[3],v[3],f)]
  };
}
const shell=createFrame(W,H+1,0,-H), sc=painterFor(shell);
const BACK=[[0,0],[1,-3],[5,-6],[12,-9],[21,-12],[34,-14],[44,-13],[51,-11],[58,-9],[66,-7],[74,-5],[83,-4],[88,-3]];
const BELLY=[[88,2],[80,3],[72,5],[65,7],[57,10],[48,13],[40,15],[32,16],[23,15],[15,13],[8,10],[4,7],[1,4],[0,0]];
function whale(p,t,C,A,K){
  if(t<RISE-.04||t>2.1)return;
  const at=spine(t),q=sc.reset();clearFrame(shell);
  const fill=(a,c)=>poly(q,coords(a,at),c),wire=(a,c)=>line(q,coords(a,at),c);
  const J=(s,h,r,w)=>jewel(q,...at(s,h),r,w,C,A);
  // Flukes rotate about the caudal joint. The two lobes roll out of phase.
  const tail=at(84),prev=at(82),ang=atan2(prev[1]-tail[1],prev[0]-tail[0])+.28*sin(t*8-.3);
  const fluke=(d,h)=>[tail[0]-cos(ang)*d-sin(ang)*h,tail[1]-sin(ang)*d+cos(ang)*h];
  for(const side of [-1,1]){
    const f=(d,h)=>fluke(d+sin(t*7+.9)*h*.17,side*h*(.76+.13*side*cos(t*8))+.14*d*sin(t*10));
    const wing=[[0,-2],[6,0],[11,4],[16,10],[20,19],[20,24],[17,20],[13,18],[7,15],[3,11],[-1,5],[-2,1]];
    poly(q,coords(wing,f),C[1]);
    poly(q,coords([[0,0],[7,2],[13,7],[18,16],[18,20],[14,16],[8,14],[5,10]],f),C[3]);
    poly(q,coords([[0,2],[7,6],[13,11],[18,19],[15,16],[9,14],[2,8]],f),C[4]);
    line(q,coords(wing.slice(1,7),f),C[6]);line(q,coords(wing.slice(5),f),C[5]);
    line(q,coords([[1,3],[8,8],[14,13],[19,22]],f),A[3]);line(q,coords([[7,5],[12,9],[15,13]],f),C[5]);
    jewel(q,...f(20,23),2.9+1.2*sin(t*10+side),true,C,A)
  }
  // Small swept dorsal fin and the far flipper read behind the silhouette.
  fill([[48,-9],[54,-14],[58,-17],[64,-18],[61,-14],[60,-10],[64,-7]],C[2]);
  wire([[48,-10],[55,-15],[58,-17],[64,-18]],C[6]);wire([[64,-18],[61,-14],[61,-10]],C[4]);
  const far=sin(8*t+.7)*3;
  fill([[25,10],[28,18],[34,25+far],[44,29+far],[48,29+far],[42,24+far],[39,15],[36,8]],C[2]);
  fill([[28,13],[32,19],[38,24+far],[47,29+far],[41,23+far],[34,13]],C[3]);
  wire([[26,12],[29,19],[35,25+far],[42,28+far],[48,29+far]],C[5]);
  wire([[30,13],[34,19],[41,25+far],[47,29+far]],C[4]);
  // Long, low upper jaw and deep throat with separate ventral pleats.
  fill([...BACK,...BELLY],C[1]);
  fill([...BACK,[86,0],[70,1],[61,3],[49,2],[40,5],[29,4],[13,2],[5,4],[1,3]],C[2]);
  fill([...BACK,[83,-1],[68,-3],[56,-4],[49,-6],[42,-4],[36,-7],[22,-6],[16,-3],[10,-4],[4,-1]],C[3]);
  fill([[0,0],[1,-3],[6,-6],[14,-9],[26,-12],[33,-13],[46,-12],[58,-8],[64,-6],[56,-6],[43,-9],[29,-9],[17,-6],[13,-6],[6,-3]],C[4]);
  fill([[4,4],[13,4],[17,3],[24,5],[34,5],[44,6],[57,3],[69,1],[81,0],[87,1],...BELLY],C[3]);
  fill([[1,2],[4,3],[10,4],[16,4],[26,7],[37,7],[48,8],[59,5],[70,3],[79,3],[70,6],[54,11],[40,15],[32,16],[23,15],[15,13],[8,10],[4,7]],C[5]);
  fill([[3,5],[10,6],[18,6],[30,10],[42,10],[50,9],[43,12],[32,14],[19,13],[11,10]],C[6]);
  wire(BELLY,C[6]);wire(BACK,C[6]);wire(BACK.slice(1,7),C[7]);
  wire([[0,1],[5,3],[10,3],[16,2],[21,3]],C[0]);
  wire([[1,4],[6,5],[12,5],[18,4]],C[7]);
  for(let j=0;j<3;j++)wire([[5+3*j,6.3+j*1.7],[11+3*j,7.2+j*1.8],[18+4*j,7.2+j*2.2],[28+4*j,10+j*2.2],[38+4*j,10.3+j*1.4]],j===1?C[3]:C[4]);
  wire([[6,-2],[12,-4],[20,-5],[29,-8]],C[5]);
  wire([[8,-1],[15,-2],[18,-1],[23,-3],[28,-2],[31,0],[34,-1],[39,0],[47,-3],[52,-1],[59,-2],[67,-1],[74,-3]],C[3]);
  // One constellation, drawn as the animal turns, connected in body space.
  const stars=[[19,-6],[26,-8],[35,-5],[42,-8],[48,-5],[58,-3],[67,-4],[75,-2]];
  const wave=(t-.49)*82;
  for(let i=0;i<stars.length;i++){
    const [s,h]=stars[i];if(i)q.line(...at(...stars[i-1]),...at(s,h),wave>=s?A[2]:C[4],.82);
    const r=exp(-(((wave-s)/5)**2)),pulse=(i%3===0?1.85:.76)+r*2;
    J(s,h,pulse,true);
  }
  for(const [s,h] of [[9,-3],[13,-6],[22,-9],[33,-11],[37,-3],[45,-9],[47,2],[49,0],[54,-4],[61,0],[62,-4],[66,2],[69,-2],[79,-2]])q.px(...at(s,h),C[6]);
  // Brow, amber iris and a long thin gold marking behind it.
  wire([[16,0],[20,1],[23,0],[27,-2],[31,-2]],C[0]);
  wire([[17,-1],[21,0],[24,-1],[28,-3]],A[3]);
  const eye=at(19,1.2);q.circle(...eye,2.55,C[0]);q.circle(...eye,1.52,A[2]);q.dot(eye[0]+.5,eye[1]-.5,A[4]);q.glow(...eye,6,A[2],.37);
  wire([[23,2],[27,2],[31,0],[39,2],[46,0],[51,1],[57,0]],A[3]);
  // Variable swept forelimb. Its leading edge stays pinned under the shoulder.
  const shoulder=at(31,5),nxt=at(29,5);
  const theta=atan2(nxt[1]-shoulder[1],nxt[0]-shoulder[0])-.18-.39*sin(t*5.5+1.3);
  const fin=(s,h)=>[shoulder[0]-s*cos(theta)-h*sin(theta),shoulder[1]-s*sin(theta)+h*cos(theta)];
  const G=(a,c)=>poly(q,coords(a,fin),c),L=(a,c)=>line(q,coords(a,fin),c);
  const shape=[[0,0],[3,-2],[9,1],[19,7],[25,10],[33,11],[40,11],[37,14],[30,16],[23,16],[17,15],[10,12],[5,9],[2,5],[0,0]];
  G(shape,C[1]);G([[1,1],[5,0],[13,5],[25,11],[38,12],[29,15],[20,14],[10,10]],C[3]);
  G([[4,5],[10,9],[18,11],[24,12],[32,13],[39,11],[34,14],[26,15],[17,14],[8,10]],C[5]);
  L(shape.slice(6),C[7]);L(shape.slice(1,7),C[5]);L([[6,4],[14,8],[24,11],[31,12]],A[3]);
  for(let i=0;i<5;i++)q.dot(...fin(10+i*3,6.5+i*1.3),C[7]);
  jewel(q,...fin(39,12),3.6+1.2*sin(8*t),true,C,A);
  // Surface occlusion is applied to every joint. Atmospheric light stays separate.
  const strength=1-smooth(IMPACT+.065,IMPACT+.30,t);
  const y0=max(-H,floor(noseMin(at))-34);
  for(let y=y0;y<=0;y++){
    const off=(H+y)*W;
    for(let x=0;x<W;x++){
      const i=off+x,c=shell.color[i],l=shell.light[i];
      if(!c&&!l)continue;
      if(c){if(strength===1){const ix=p.cellX(x-X,y)-p.ox,iy=p.cellY(x-X,y)-p.oy;if(ix>=0&&ix<p.w&&iy>=0&&iy<p.h)p.L[iy*p.w+ix]=0;} if(strength===1)p.px(x-X,y,c);else p.blend(x-X,y,c,strength)}
      if(l)p.light(x-X,y,l,strength);
    }
  }
}
function noseMin(F){let v=0;for(let i=0;i<=110;i+=5)v=min(v,F(i)[1]);return v}
// Shallow ripples break into tangent highlights instead of shrinking to dotted circles.
function ripples(p,x,y,r,ry,a,C,A,t,seed,front=false,warm=false){
  if(r<1||a<=.018)return;
  const n=max(14,round(r*3.2));
  for(let i=0;i<n;i++){
    const q=i/n,theta=PI*q*(front?1:-1),dx=cos(theta),dy=sin(theta);
    let v=sin(theta*7+t*6+seed)+.56*sin(theta*18-t*4+2*seed)+.37*cos(theta*53+t*4);
    if(v<.35-a*1.4)continue;
    let xx=x+dx*r,yy=y+dy*ry+.38*sin(15*theta+seed);
    const col=warm?(v>.85?A[3]:A[2]):(v>.84?C[6]:v>.08?C[5]:C[3]);
    p.blend(xx,yy,col,a);if(dy*dy>.42&&v>.75)p.blend(xx,yy+1,C[4],a*.56);
    if(i%8===0&&v>.5)p.glow(xx,yy,5,col,.15*a)
  }
}
function water(p,x,y,r,t,C,A,a,seed){
  if(a<.01)return;
  const rr=r*.18;
  for(let j=-ceil(rr);j<=ceil(rr);j++){
    const k=j/rr;if(abs(k)>=1)continue;
    const width=r*sqrt(1-k*k),dx=sin(j*4+t*9)*1.3;
    for(let i=-floor(width);i<=width;i++){
      let c=sin(i*.18+t*4+j)+sin(i*.36-t*5+j*7),bright=cos(i*.085+t*9+j*3);
      const sh=abs(i)/width;
      const f=sh<.6?1:clamp((1-sh)*2.5);
      let col=c>.98&&bright>.23?C[4]:c>.5?C[3]:C[1];
      p.blend(x+i+dx,y+j,col,a*(.22+.46*f)*(1-k*k));
    }
  }
  for(let i=0;i<32;i++){
    let u=rand(seed,i,11),v=rand(seed,i,19),z=rand(seed,i,37);
    let x0=x+r*(2*u-1)*.95,y0=y+rr*(v*2-1)*sin(u*PI)*.92,alpha=(.5+.5*sin(10*t+z*TAU))*a;
    if(alpha<.07)continue;
    const size=(1+4*z)*a;
    for(let k=-size;k<=size;k++)p.blend(x0+k,y0,z<.1?A[2]:C[5],alpha*.75);
  }
}
const ceil=Math.ceil;
function orbit(p,x,y,r,t,a,C,A,segmented=true){
  // Incomplete azimuth marks, interrupted by a crescent cut from the disk.
  if(a<.015||r<3)return;
  for(let i=0;i<3;i++){
    const rr=r-[0,3.5,7.5][i],start=-PI*.65+t*(i===0?.30:-.48);
    if(rr<=0)continue;
    const cnt=ceil(rr*TAU);
    for(let j=0;j<cnt;j++){
      const g=TAU*j/cnt+start;
      let v=.5+.5*sin(g*5+t*3+i*7);
      if(i===0&&j%floor(cnt/8)>floor(cnt/8)-3)continue;
      if(i===1&&cos(6*g+2*t)<.25)continue;
      if(i===2&&cos(3*g+t*2)<.66)continue;
      p.blend(...polar(x,y,rr,g),i===2?C[4]:A[i?2:3],a*(i===0?.48:.29)*(.36+v));
      if(j%13===0&&i===0)p.glow(...polar(x,y,rr,g),6,A[2],.105*a);
    }
  }
  for(let i=0;i<24;i++){
    const g=i*TAU/24+t*.3,hot=i%6===0,v=i%3===0;
    const k=polar(x,y,r,g),h=polar(x,y,r+(v?4:1.8),g);
    if(v)jewel(p,...k,(hot?4.1:2.3)*a,true,C,A,a,.78);
    else p.line(...k,...h,A[2],a*.6);
  }
}
function sign(p,t,C,A,S){
  if(t>=.93)return;
  const a=envelope(t,0,.14,.39,.75),x=61-X;
  const r=(1-pow(1-clamp(t/.41),3))*36+max(0,t-.41)*35;
  p.glow(x,-3,35,C[4],a*.36);
  for(let row=0;row<2;row++){
    for(let j=0;j<6;j++){
      const g=j*TAU/6+t*(row?-3:3),len=.84*smooth(0,.23,t);
      const rr=r*(row?.78:1);
      stroke(p,u=>polar(x,0,rr,g+u*len,.24),13,row?C[5]:A[3],a*.9);
      const k=polar(x,0,rr,g,.24);jewel(p,...k,(row?2.4:3.3)*a,!row,C,A,a);
    }
  }
  for(let j=0;j<26;j++){
    let v=(t+rand(S,j)*.45)/.6;
    if(v>1)continue;
    let g=TAU*rand(j,13,S)+t*2.1,rad=35*(1-v)+3;
    let pt=polar(x,-5-(1-v)*18,rad,g,.44);
    p.line(...pt,...polar(x,-5-(1-v)*18,rad+3.8,g-.18,.44),j%3===0?A[2]:C[5],a*.72);
  }
  const drop=clamp(t/.395),y=-4-31*sin(PI*drop)**.65;
  let star=envelope(t,0,.19,.35,.445);
  p.glow(x,y,20,A[2],.48*star);
  if(star>.04){
    const trail=clamp((t-.16)/.24);
    p.glowLine(x,y,x,y-14*trail,4,A[2],.45*trail);
    jewel(p,x,y,star*(6+3*sin(t*8)),true,C,A,star,1.23);
    const rr=5.5+2.5*cos(7*t);for(let i=0;i<4;i++){
      const ang=TAU*i/4+t*5;
      p.line(...polar(x,y,rr,ang),...polar(x,y,rr,ang+PI/2),A[3],star*.8);
    }
  }
}
function astral(p,t,C,A,S){
  const a=envelope(t,.53,.96,1.30,1.67);if(a<=.01)return;
  const x=-74+13*smooth(.6,1.5,t),y=-53;
  const k=smooth(.56,1.06,t),r=(.35+.65*ease.outCubic(k))*(39-16*smooth(1.3,1.7,t));
  p.glow(x,y,52,C[3],a*.19);p.glow(x-9,y-8,35,A[1],a*.12);
  orbit(p,x,y,r,t,a,C,A);
  // A narrow, honey-coloured lunar sickle, with a cool penumbra.
  for(let j=-ceil(r);j<=r;j++)for(let i=-ceil(r);i<=r;i++){
    let d=sqrt(i*i+j*j),inner=sqrt((i-r*.26)**2+(j+r*.12)**2);
    if(d>r-9||inner<r-11)continue;
    let v=(d-(r-13))*.25;
    let c=d>r-10||inner<r-10?A[3]:A[2];
    p.blend(x+i,y+j,c,a*(.44+.34*clamp(v)));
  }
  for(let i=0;i<9;i++){
    const g=i*TAU/9+t*.23-1.8;let dist=r+3+rand(S,120+i)*6;
    const [sx,sy]=polar(x,y,dist,g);jewel(p,sx,sy,(1.5+rand(9,i)*2)*a,i%2===0,C,A,a);
  }
}
function wake(p,t,C,A,S){
  if(t<.405||t>2.15)return;
  const path=spine(t),a=envelope(t,.42,.75,1.58,1.98);
  for(let i=0;i<6;i++){
    const [x,y]=path(5+i*14);
    if(y<3)p.glow(x-X,y,29-i, i%2?C[4]:C[3],a*(.33+.09*cos(i+8*t)))
  }
  // Long ribbons come loose from a moving point, then fall under gravity.
  for(let i=0;i<5;i++){
    const old= i%2 ? 9:0,start=20+i*11,sw=i===0||i===3?-1:1;
    const P=(u)=>{
      const at=spineFast(t-u*.38,start+old,sw*(i===0?9:6));
      const x=at[0]-X-u*(12+i*1.2),y=at[1]+u*u*(31+i*3)+sw*6*sin(u*5+t*6+i);
      return [x,y]
    };
    const pts=Array.from({length:29},(_,j)=>P(j/28));
    for(let j=1;j<pts.length;j++){
      const q=j/28,[x,y]=pts[j],[bx,by]=pts[j-1];
      if(y>0||by>0||x<-X+2||bx<-X+2)continue;
      const alpha=a*(1-q)**.7,c=i%2===0?C[5]:A[2];
      if(i===0||i===2){p.line(bx,by+1,x,y+1,C[3],alpha*.9);p.line(bx,by+2,x,y+2,C[2],alpha*.8)}
      p.line(bx,by,x,y,c,alpha*.86);
      if(j%3===0)p.glow(x,y,6,c,alpha*.21)
    }
  }
  for(let i=0;i<84;i++){
    const birth=.44+rand(S,i,88)*1.22,dt=t-birth,life=.18+rand(S,i,8)*.56;
    if(dt<=0||dt>=life)continue;
    const s=rand(S,i,43)*78+3,[xx,yy]=spineFast(birth,s,rand(S,i,34)*22-11);
    if(yy>0)continue;
    const v=rand(i,S,42)*70-47,xx2=xx-X+v*dt,yy2=yy-(6+rand(S,i,7)*32)*dt+128*dt*dt;
    if(yy2>0||xx2<-X+4)continue;
    const k=sin(PI*dt/life),c=i%5===0?A[2]:C[5];
    p.line(xx2,yy2,xx2-v*.014,yy2+(.8-dt*3),c,k);p.glow(xx2,yy2,3,c,k*.25);
    if(i%9===0)jewel(p,xx2,yy2,3.3*k,true,C,A,k)
  }
}
// Sample a historical spine, with a coarser angular integral for detached trails.
function spineFast(t,s,h){
  const u=phase(t);let x=61+123*u+19*sin(PI*clamp(u)),y=1-269*u*(1-u)+4*envelope(t,1.43,1.55,1.57,1.70),a=0;
  for(let i=0;i<6;i++){
    const d=s*(i+.5)/6;
    a=atan2((u-.53-d*.00295)*525,148)+.08*sin(t*6-d*.062)+smooth(44,93,d)*(.39*sin(t*8.3-d*.069-.7)-.32*envelope(t,1.38,1.58,1.75,1.92));
    x-=cos(a)*s/6;y-=sin(a)*s/6;
  }
  return [x-sin(a)*h,y+cos(a)*h]
}
// The surface erupts twice: a small lift where the whale breaches, and one
// much larger crown at contact. Ballistic droplets keep their exact landing time.
function fountain(p,x,z,age,kind,front,C,A,S){
  const big=kind===1, L=big?1:.57;
  if(age<0||age>1.48)return;
  const seed=S+kind*484;
  for(let i=0;i<(big?152:64);i++){
    const depth=rand(seed,i,2);if(front!==(depth>.53))continue;
    const side=rand(seed,i,3)>.5?1:-1,q=rand(seed,i,4),v=rand(seed,i,5);
    const delay=rand(seed,i,6)*(big?.245:.19),d=age-delay;
    if(d<=0)continue;
    const horizontal=rand(seed,i,7),edge=i%4===0, height=(edge?10+q*28:12+q*q*76)*L;
    const life=sqrt(8*height/765),u=d/life;
    let reach= (big?(side===1?55:73):43)*(.26+.74*horizontal);
    reach*=edge?1:.42+.47*(1-q)+.18*rand(i,3);
    const start=x+side*(1+rand(seed,i,12)*9)*L,ground=z+(depth-.49)*(big?18:10);
    const tx=start+side*reach;
    if(u>=1){
      const a=(d-life)/.325;
      if(a>=1||i%3)continue;
      ripples(p,tx,ground,1+8*ease.outQuad(a),.4+1.75*a,(1-a)*.85,C,A,age,i,front,i%17===0);
      if(a<.36)p.blend(tx+side,ground-1.7*sin(a*8.7),C[6],.9-a);continue;
    }
    const dy=-4*height*u*(1-u),px=start+reach*side*(u*(1.33-.33*u)),py=ground+dy;
    const vx=side*reach*(1.33-.66*u)/life,vy=4*height*(2*u-1)/life,stretch=.006+.009*v;
    const tailX=px-vx*stretch,tailY=py-vy*stretch;
    const gold=i%12===0,bright=gold?A[3]:C[6],base=gold?A[1]:C[3],radius=big&&v>.8?1.42:v>.69?.86:.5;
    p.line(tailX,tailY,px,py,base,.93);
    if(radius>1)p.circle(px,py,radius,C[4]);
    p.dot(px,py,bright);if(v>.65)p.dot(px,py-.8,C[7]);
    if(v>.56)p.glow(px,py,4+v*2,bright,.23);
    if(gold&&v>.38)jewel(p,px,py,3.3*sin(PI*u),true,C,A)
  }
}
// Tapered, multi-tone fingers of the crown. Endpoints arc up and fall back.
// The lip breaks into independently moving curls, with open holes in the sheet.
function finger(p,x,z,age,D,side,width,height,reach,bend,C,A,s,front,hero=false) {
  const u=age/D;if(u<=0||u>=1)return;
  const pulse=sin(PI*pow(u,.75)), dr=pow(u,.66), ht=height*pulse;
  const thick=width*pow(pulse,.61)*(1-.45*u), w=reach*(.21+.86*dr),curl=bend*smooth(.12,.68,u);
  const fn=v=>{
    const r=1-v,swirl=v>.62?(v-.62)/.38:0;
    const cx=x+(hero?.095:.10)*ht*v+side*(w*(.14*v+.86*v*v)+curl*(sin(swirl*PI*.99))*v);
    const cy=z-ht*(1-r*r*(1-.09*v))+(ht*.21+curl*.5)*swirl*swirl*smooth(.16,.7,u)+sin(v*8+s)*v*1.8;
    const width=thick*(.08+.92*pow(max(0,r),1.27))*(1+.11*sin(13*v+s+age*11));
    return [cx,cy,width]
  };
  if(ht<.9)return;
  const mx=front?1:0;
  fillet(p,fn,18,C[1+mx],-.92,1);
  fillet(p,fn,18,C[2+mx],-.87,.64);
  fillet(p,fn,18,C[3+mx],-.75,.12);
  fillet(p,fn,18,C[4+mx],-.86,-.51);
  const offset=(v,k)=>{const [x,y,r]=fn(v),b=fn(v+.01),dx=b[0]-x,dy=b[1]-y,d=Math.hypot(dx,dy)||1;return [x-k*r*dy/d,y+k*r*dx/d]};
  for(let j=0;j<3;j++){
    let a=.04+rand(s,j,6)*.31,b=.5+rand(s,j,7)*.48;
    stroke(p,v=>offset(lerp(a,b,v),j*.41-.37),12,C[4+mx],.88);
  }
  stroke(p,v=>offset(v,-.91),20,front?C[6]:C[5]);
  stroke(p,v=>offset(.44+v*.56,.6),12,C[5+mx]);
  for(let j=0;j<9;j++){
    const v=.45+.55*j/8,[lx,ly]=offset(v,-.78-.45*rand(j,s));
    const sz=thick*(.052+rand(s,7,j)*.068)+.32;
    if(j>4||j%2===1){p.circle(lx,ly,sz+.3,C[5]);p.circle(lx,ly-.65,sz*.79,C[7])}
    if(j%3===0)p.glow(lx,ly,sz*3.3,C[5],.13*pulse)
  }
  const [ex,ey]=fn(1);
  if(hero&&u<.68)jewel(p,ex,ey,2.1+pulse*1.6,false,C,A,.82)
}
function crest(p,x,z,age,kind,front,C,A,S){
  const big=kind===1,f=big?1:.56;
  if(age<0||age>1.1)return;
  // Two separate lips on each side turn outwards, a thinner one breaks in front.
  for(let side of [-1,1]){
    const l=side<0?.85:1.03;
    const bank=front?
      [[.09,.53,12,29,39,7],[.052,.61,9,46,23,5],[.18,.39,9,19,44,5],[.0,.45,7,27,10,2]]:
      [[.018,.69,16,64,42,9],[.042,.78,13,81,23,6],[.115,.66,9,62,12,-3],[.083,.56,13,46,51,8],[.16,.54,7,37,28,4]];
    for(let i=0;i<bank.length;i++){
      let [d,D,b,h,w,bend]=bank[i];
      const v=rand(S,side,i,front?1:0),a=age-d*f-v*.05;
      if(big){if(i===2&&!front&&side<0)continue;h*=(side<0?.69:1.02);w*=side<0?1.12:1;D*=side<0?.87:1.05;if(!front&&i===1)w*=.8}
      finger(p,x+side*(i*2+1)*f,z+(front?2:-1),a,D*(.62+.38*f),side,b*f,h*f*(.86+.18*v)*l,w*f*l,bend*f,C,A,i*31+side,front,i===1);
    }
  }
}
function foam(p,x,z,age,kind,C,A,S){
  const big=kind===1;
  if(age<0||age>1.28)return;
  const f=big?1:.6;
  for(let i=0;i<(big?57:35);i++){
    let d=age-rand(S,i,63)*.34,life=.48+rand(S,i,2)*.56;if(d<0||d>=life)continue;
    let u=d/life,side=i%2?1:-1,dx=rand(S,i,43),w=5+dx*45*f;
    let px=x+side*w*ease.outQuad(u),py=z+(rand(S,i,53)-.4)*12*f-9*f*dx*sin(u*PI);
    let r=(2+rand(i,5)*7)*f*pow(sin(pow(u,.67)*PI),.63);
    if(r<.4)continue;
    p.disc(px,py,r+2,C[3],.09*(1-u));
    p.disc(px,py,r,C[4],.33*(1-u));p.disc(px-.6,py-r*.35,r*.75,C[5],.28*(1-u));
    if(i%2===0)p.line(px-r*.43,py-.68*r,px+.25*r,py-.68*r,C[6],.8*(1-u));
  }
}
function hit(p,d,C,A,S,front){
  if(d<0||d>1.5)return;
  // A single hot contact. The golden stroke is swallowed by the cool crown.
  if(!front){
    let a=exp(-d*12);
    p.glow(0,-9,49,C[4],a*.53);
    p.glow(-1,-11,31,A[2],a*.77);
    p.glow(0,-10,16,A[4],a*.94);
    if(d<.4){
      let k=d/.4;
      for(let i=0;i<17;i++){
        const theta=-PI*(.047+.90*(i+rand(i,S)) /17),len=(22+rand(S,i,13)*36)*(.42+.58*ease.outQuad(k)),half=(1-k)*(.013+.057*rand(i,1));
        const start=polar(0,-7,k*len,theta);
        const end=polar(0,-7,len,theta);
        poly(p,[start,polar(0,-7,len*.66,theta-half),end,polar(0,-7,len*.66,theta+half)],i%3===0?A[3]:C[6],fade(.1,.92,k));
      }
    }
  } else {
    let k=clamp(d/.34),a=1-k;
    if(d<.34){
      p.glowLine(-58*a,-6,56*a,-6,3,A[2],a*.55);
      p.line(-60*a,-6,56*a,-6,A[3],a*.94);
      jewel(p,0,-7,22*a*a,true,C,A,a,2.15);
      p.glow(0,-5,19,A[4],.51*a)
    }
    // Pairs of broad circles move apart in perspective, broken by flecks of foam.
    for(let i=0;i<4;i++){
      let v=clamp((d-i*.095)/(1.12-i*.05)),rr=5+(57-3*i)*ease.outCubic(v);
      if(v>0)for(let frontHalf of [true,false])ripples(p,-3,0,rr,rr*.21,(1-v)**.86,C,A,d*1.4,i+20,frontHalf,i===1)
    }
  }
}
function debris(p,t,C,A,S){
  // Flecks released from the crown drift and twinkle while the last rings flatten.
  for(let i=0;i<36;i++){
    const delay=rand(S,i)*.33,d=t-IMPACT-delay;if(d<0)continue;
    const v=rand(S,i,1),life=.43+.67*v;
    if(d>life)continue;
    const u=d/life,side=i%2?1:-1;
    const x=side*((i%3)*3+(9+rand(i,18)*44)*ease.outQuad(u))+sin(7*d+i)*1.6;
    const y=-(5+rand(S,i,5)*55)*ease.outCubic(u)+u*u*18-9;
    if(y>1)continue;
    let k=sin(PI*u)**1.33*fading(t),warm=i%3!==0,sz=(.8+rand(i,28)*2.9)*k;
    if(sz>1.3)jewel(p,x,y,sz,warm,C,A,k);
    else p.blend(x,y,warm?A[3]:C[5],k);
  }
}
const fading=t=>fade(2.86,3.17,t);
export function drawBack(p,t,o){
  if(t<=0||t>=meta.duration)return;
  const C=fit(o.palette,8),A=fit(o.gold,5),S=o.seed,d=t-IMPACT;
  const a=envelope(t,0,.26,.82,1.56);
  if(a>0)water(p,61-X,0,44,t,C,A,a,S);
  for(let i=0;i<3;i++){
    const k=clamp((t-.04-i*.2)/1.03);
    ripples(p,61-X,0,4+51*ease.outQuad(k),1+10*ease.outQuad(k),sin(PI*k)**.7,C,A,t,i,false,i===1)
  }
  sign(p,t,C,A,S);astral(p,t,C,A,S);wake(p,t,C,A,S);streamers(p,t,C,A,S);
  if(d>-.33){
    let k=envelope(d,-.33,.06,.46,1.44);
    water(p,-3,0,10+50*smooth(-.31,.26,d),t,C,A,k,S+1);
    p.glow(-4,-2,37,C[4],k*.46);
    if(d<0)ripples(p,0,0,33-29*smooth(-.33,0,d),6-5*smooth(-.33,0,d),k,C,A,t,1,false,true)
  }
  for(let kind=0;kind<2;kind++){
    const age=kind?d:t-.385,x=kind?0:61-X;
    if(kind){afterglow(p,d,C,A,S);hit(p,d,C,A,S,false)}
    fountain(p,x,-1,age,kind,false,C,A,S);crest(p,x,0,age,kind,false,C,A,S)
  }
  whale(p,t,C,A,S);
}
export function draw(p,t,o){
  if(t<=0||t>=meta.duration)return;
  const C=fit(o.palette,8),A=fit(o.gold,5),S=o.seed;
  for(let i=0;i<3;i++){
    const k=clamp((t-.04-i*.2)/1.03);
    ripples(p,61-X,0,4+51*ease.outQuad(k),1+10*ease.outQuad(k),sin(PI*k)**.7,C,A,t,i,true,i===1)
  }
  for(let kind=0;kind<2;kind++){
    const age=kind?t-IMPACT:t-.385,x=kind?0:61-X;
    if(kind){breaker(p,age,1,C,A,S);breaker(p,age,-1,C,A,S)}
    crest(p,x,1,age,kind,true,C,A,S);
    foam(p,x,1,age,kind,C,A,S);
    fountain(p,x,1,age,kind,true,C,A,S);
  }
  hit(p,t-IMPACT,C,A,S,true);debris(p,t,C,A,S);
}
// The impact pushes a low, asymmetric barrel along the surface. Every foam
// tooth moves with its parent crest, before it separates and begins to fall.
function breaker(p,age,side,C,A,S){
  const right=side===1, t=age-(right?.015:.058),u=t/(right?.91:.77);
  if(u<=0||u>=1)return;
  const surge=ease.outCubic(u), lift=pow(sin(PI*pow(u,.70)),1.45);
  const w=right?1:.89;
  const base=side*(3+surge*14),radius=(right?13:9)*lift;
  const x=base+side*(right?25:31)*surge,h=(right?43:28)*lift;
  const curl=smooth(.08,.70,u);
  function profile(v){
    if(v<.55){
      const k=v/.55;
      return [lerp(base,x-side*radius,k*k)-side*sin(k*PI)*3*lift,1-h*(1-(1-k)**1.4)+radius*k, (15-8*k)*lift]
    }
    const k=(v-.55)/.45,g=PI+(PI*(.56+1.30*curl))*k,r=radius*(1-.57*k);
    return [x+side*cos(g)*r,1-h+radius+sin(g)*r+pow(k,3)*8*max(0,(u-.39)*2),max(.4,7*lift*(1-.86*k))]
  }
  const border=(v,s)=>{const [x,y,r]=profile(v),[xx,yy]=profile(v+.0002),d=Math.hypot(xx-x,yy-y)||1;return [x-(yy-y)/d*r*s*side,y+(xx-x)/d*r*s*side]};
  function ridge(s1,s2,col,from=0,to=1){
    let L=[],R=[];
    for(let i=0;i<=30;i++){
      const v=lerp(from,to,i/30);L.push(border(v,s1));R.push(border(v,s2))
    }
    poly(p,L.concat(R.reverse()),col);
  }
  const P=(v,k)=>border(v,k);
  ridge(-1.1,1,C[1]);ridge(-1.04,.65,C[2]);ridge(-.82,.29,C[3]);
  ridge(-1.04,-.69,C[4]);ridge(-.98,-.81,C[5]);ridge(.35,.57,C[4],.05,.93);
  ridge(-.86,.7,C[5],.72,.99);
  stroke(p,v=>P(v,-1),30,C[6]);stroke(p,v=>P(.28+.70*v,-.4),22,C[4]);
  stroke(p,v=>P(.55+.45*v,.55),16,C[7]);
  for(let i=0;i<20;i++){
    let k=rand(i,S,44),v=.38+.59*i/20+sin(age*6+i)*.01,[xx,yy]=P(v,-1-k*.36),r=lift*(.55+k*1.9);
    if(r>.52){
      p.circle(xx,yy,r+.25,C[5]);p.circle(xx+side*.6,yy-.5,r*.77,C[7]);
      if(i%3===0){p.px(xx+side*1.7,yy-2,C[6]);p.glow(xx,yy,5,C[5],.16)}
    }
    if(i%2===0){
      let s=u-.14-.11*k,dt=clamp(s/.53);
      const ptx=xx+side*(1+10*dt*k),pty=yy-(3+4*k)*sin(PI*dt)+9*dt*dt;
      if(pty<-2&&dt<.97)p.circle(ptx,pty,.5+.65*k,C[6]);
    }
  }
}
function streamers(p,t,C,A,S){
  // A flowing wake running off the shoulder. Width depletes towards the tail.
  if(t<.5||t>1.86)return;
  const s=envelope(t,.50,.87,1.56,1.84);
  const F=spine(t);
  for(let k=0;k<2;k++){
    const curve=u=>{
      const [x,y]=spineFast(t-u*(.43+.09*k),20+27*u,-9-5*k-5*sin(u*PI));
      return [x-X-15*u, min(.2,y+u*u*(28-15*k)+3*sin(t*6+u*8+k*3)),s*pow(max(0,1-u),.67)*(k===0?3.3:1.8)]
    };
    let v=1;
    for(let j=1;j<=30;j++){
      const q=curve(j/30);if(q[0]<-X+7||q[1]>0||q[1]<-100){v=(j-1)/30;break}
    }
    if(v<=.08)continue;
    let fn=u=>curve(u*v);
    fillet(p,fn,18,k?C[3]:C[2],-.8,1,.78*s);
    fillet(p,fn,18,k?C[4]:C[3],-.3,.78,.9*s);
    stroke(p,u=>fn(u).slice(0,2),24,k?A[3]:C[6],s*.88);
    for(let i=0;i<8;i++){
      const u=i/8,[x,y]=fn(u);
      p.glow(x,y,6,C[4],s*.22);
      if(i%3===0&&u>.30)jewel(p,x,y,1.6*s,k===1,C,A,s)
    }
  }
}
function afterglow(p,d,C,A,S){
  if(d<0||d>1.15)return;
  const a=envelope(d,0,.10,.37,.93);
  for(let i=0;i<2;i++){
    const r=(15+ease.outQuart(clamp(d/.68))*40)*(i?.89:1);
    const ang=-PI+.08+min(.3,d*.32),end=-.18;
    for(let j=0;j<130;j++){
      const u=j/130,g=lerp(ang,end,u),l=sin(7*g+d*6+i*2);
      if(l<-.14+.55*i)continue;
      const v=a*(.4+.4*l);
      const [x,y]=polar(-2,-3,r,g,.94);
      p.blend(x,y,i?C[5]:A[2],v);
      if(j%7===0)p.glow(x,y,7,i?C[4]:A[2],v*.22);
      if(j%17===0&&l>.35&&!i)jewel(p,x,y,3*a,true,C,A,a)
    }
  }
  for(let j=0;j<26;j++){
    const life=.3+rand(S,j,123)*.5, u=clamp((d-rand(S,j,11)*.15)/life);
    if(u<=0||u>=1)continue;
    const theta=-.28-rand(S,j,31)*2.57,rad=17+ease.outCubic(u)*(23+rand(S,j,17)*32);
    const [x,y]=polar(-2,-4,rad,theta,.97);
    let dy=23*u*u,k=sin(PI*sqrt(u));
    if(y+dy>=0)continue;
    const [x1,y1]=polar(-2,-4,rad-9*(1-u),theta,.97);
    p.line(x,y+dy,x1,y1+dy-3*u,j%3===0?A[2]:C[6],k);
    if(j%4===0)jewel(p,x,y+dy,3.1*k,true,C,A,k);
  }
}
