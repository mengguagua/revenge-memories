// All distances below use two effect samples per logical map pixel. A tile is 32.
import {createFrame,painterFor,createFx,composite,hex,clamp,rand,smooth,mix,lerp,ease,TAU} from '../../starwhale-20261214/source/core/index.js';
export {createFrame,painterFor,createFx,composite,hex,clamp,rand,smooth,mix,lerp,ease,TAU};
export const {PI,sin,cos,sqrt,hypot,atan2,min,max,abs,floor,pow,round,exp}=Math;
export const col=s=>s.split(' ').map(hex);
export const frost=col('14223f 214477 2a7caa 68bcd1 9becf0 ddffff fffffa');
export const dawn=col('371837 893649 cb5c38 f89844 ffd376 fff2be fffff5');
export const azure=col('161547 2c3f90 365fc8 579ce4 84ddec d0f8ff fffffd');
export const flame=col('3c1228 891e37 c3332b f06525 ffab39 ffe08b fff8dc');
export const rose=col('381b51 802b63 c6355d f46362 ffa961 ffe8ae fffdeb');
export const jade=col('0b2c3e 0c5157 118876 3bbe8e 75e5a2 c1f8bb ffffdf');
export const sky=col('0c2546 1a496b 178e9a 26cbb5 75ecdb ccfbea fffff4');
export const earth=col('2c1e30 543440 865045 b27545 dfaa5d ffd784 fff9d2');
export const gold=col('482036 864039 c47f43 eeba54 ffe18e fff5cc fffffe');
export const uv=(t,a,b)=>clamp((t-a)/(b-a)),fall=(t,a,b)=>1-smooth(a,b,t),env=(t,a,b,c,d)=>smooth(a,b,t)*fall(t,c,d);
export const polar=(x,y,r,angle,sy=1)=>[x+r*cos(angle),y+r*sy*sin(angle)];
export const shift=(x,y,rot=0,k=1,side=1)=>(u,v)=>[x+side*k*(u*cos(rot)-v*sin(rot)),y+k*(u*sin(rot)+v*cos(rot))];
export const points=(fn,P)=>P.map(v=>fn(...v));
export const shape=(p,fn,P,c,a=1)=>p.poly(points(fn,P),c,a);
export const edge=(p,fn,P,c,a=1)=>p.polyline(points(fn,P),c,a);
export function bez(a,b,c,d){return u=>{const v=1-u;return [0,1].map(i=>v*v*v*a[i]+3*v*v*u*b[i]+3*v*u*u*c[i]+u*u*u*d[i])}}
export function trace(p,fn,from,to,c,a=1,n=24){
 let prev=fn(from);for(let i=1;i<=n;i++){const u=lerp(from,to,i/n),pt=fn(u);p.line(...prev,...pt,typeof c==='function'?c(i/n):c,typeof a==='function'?a(i/n):a);prev=pt}
}
export function ribbon(p,fn,w,C,alpha=1,n=24,heat=1){
 if(alpha<=.01)return;
 const rails=[[],[],[],[],[]];
 for(let i=0;i<=n;i++){
   const u=i/n,A=fn(u),B=fn(u+.001),dx=B[0]-A[0],dy=B[1]-A[1],r=(typeof w==='function'?w(u):w)/max(.000001,hypot(dx,dy));
   for(let j=0;j<5;j++){const k=[-.98,-.61,-.3,.15,1][j];rails[j].push([A[0]-k*dy*r,A[1]+k*dx*r])}
   if(i%3===0&&heat>0)p.glow(...A,4+min(11,abs(r)*hypot(dx,dy)*.9),C[3],heat*alpha*.22)
 }
 const band=(a,b,c)=>p.poly(rails[a].concat([...rails[b]].reverse()),c,alpha);
 band(0,4,C[1]);band(0,3,C[3]);band(0,2,C[4]);band(0,1,C[5]);
 p.polyline(rails[0],C[6],alpha);p.polyline(rails[4],C[2],alpha*.93)
}
export function star(p,x,y,r,C=gold,k=1,aspect=.7){
 if(r<.35||k<.01)return;
 p.glow(x,y,2+r*1.8,C[3],k*.48);p.glow(x,y,1+r*.73,C[5],k*.68);
 if(r>2.2){
  const n=r*.22;p.poly([[x-r*aspect,y],[x-n,y-n],[x,y-r],[x+n,y-n],[x+r*aspect,y],[x+n,y+n],[x,y+r],[x-n,y+n]],C[4],k);
  p.line(x-r*aspect*.72,y,x+r*aspect*.72,y,C[6],k);p.line(x,y-r*.78,x,y+r*.78,C[6],k)
 }else p.dot(x,y,C[6],k);
}
export function arc(p,x,y,rx,ry,start,end,thick,C,k=1,heat=.42,drift=0){
 if(k<.01||rx<=0||ry<=0)return;
 let L=max(10,Math.ceil(abs(end-start)*max(rx,ry)*1.2));
 for(let j=0;j<=L;j++){
   let u=j/L,ang=lerp(start,end,u),c=cos(ang),s=sin(ang),r=typeof thick==='function'?thick(u):thick;
   let px=x+c*rx,py=y+s*ry+drift*c;
   if(r<.08)continue;
   for(let l=0;l<r;l+=.72){const a=l/r;p.blend(px-l*c,py-l*s,C[a<.20?6:a<.47?4:a<.7?3:2],k*(1-.36*a))}
   if(j%5===0)p.glow(px,py,5+min(6,r),C[3],heat*k*.45)
 }
}
export function ring(p,x,y,rx,ry,t,C,k=1,width=2,parts=3){
 for(let i=0;i<parts;i++){
  const a=t+i*TAU/parts;arc(p,x,y,rx,ry,a,a+TAU/parts*.94,u=>.6+width*pow(sin(u*PI),.75),C,k,.49);
  const tip=polar(x,y,rx,a,ry/rx);star(p,...tip,k*2.75,C,k)
 }
}
export function seal(p,x,y,r,t,C,k=1,N=8,sy=1){
 if(k<.02||r<2)return;
 p.glow(x,y,r*1.24,C[3],.24*k);
 arc(p,x,y,r,r*sy,0,TAU,1.6,C,.87*k,.48);
 arc(p,x,y,r-4,(r-4)*sy,0,TAU,1,C,.58*k,.22);
 for(let j=0;j<N;j++){
  const a=t+TAU*j/N,P=(len,ang=0)=>polar(x,y,len,a+ang,sy);
  const gem=[P(r-6),P(r,.068),P(r+4),P(r,-.068)];
  p.poly(gem,C[2],k);p.polyline([...gem,gem[0]],C[5],k);p.dot(...P(r),C[6],k);
  if(j%2===0)star(p,...P(r),k*3.7,C,k);
  for(let l=1;l<5;l++)p.line(...P(r-2,l*TAU/(5*N)),...P(r-.3,l*TAU/(5*N)),C[4],.7*k)
 }
}
export function sparks(p,x,y,t,n,C,seed=1,maxR=32,life=.42,dy=1,angle=0,spread=TAU){
 if(t<0||t>life*1.25)return;
 for(let i=0;i<n;i++){
  const d=t-rand(i,seed,71)*life*.12,q=d/(life*(.41+.62*rand(seed,i,79)));if(q<0||q>=1)continue;
  const a=angle+(rand(seed,i,81)-.5)*spread,r=maxR*(.24+.76*rand(i,seed,4)),v=dy*(q*q*maxR*.62-9*q);
  const len=r*ease.outCubic(q),past=r*ease.outCubic(max(0,q-.088));
  const px=x+cos(a)*len,py=y+sin(a)*len+v,k=fall(q,.42,1);
  p.line(x+cos(a)*past,y+sin(a)*past+v-2*q*dy,px,py,C[2],k);p.dot(px,py,C[5],k);
  if(i%4===0)p.glow(px,py,4,C[4],k*.39);
  if(i%9===0)star(p,px,py,2.1*k,C,k)
 }
}
export function flare(p,x,y,d,C,angle,len=24){
 if(d<0||d>.19)return;
 let k=fall(d,.02,.19),r=(.58+.42*ease.outCubic(uv(d,0,.07)))*len;
 p.glow(x,y,r,C[4],k*.8);p.glow(x,y,r*.55,C[5],k*.86);
 for(let j=0;j<6;j++){
  const a=angle+PI*j/3,r1=r*(j%3===0?1:.54),fn=shift(x,y,a);
  shape(p,fn,[[0,-2.5*k],[r1*k,0],[0,2.6*k]],C[4],k);p.line(x,y,...fn(r1*k*.87,0),C[6],k)
 }
 star(p,x,y,k*5.2,C,k)
}
export function contact(p,j,t,C,low=false){
 for(let i=0;i<j.targets.length;i++){
  const hit=j.targets[i],x=hit.pos[0]*2,y=hit.pos[1]*2-7,d=t-hit.hit;
  if(d<0||d>.5)continue;
  flare(p,x,y,d,C,low?-.40:-.99,low?16:21);
  sparks(p,x,y,d,low?11:19,C,90+i,low?24:32,.36,.84);
 }
}
export function charge(p,x,y,t,a,b,C,seed=3,r=24){
 if(t<a||t>=b+.10)return;
 let u=uv(t,a,b),k=env(t,a,a+.08,b,b+.10);
 for(let i=0;i<16;i++){
  const v=uv(t,a+rand(i,seed)*.14,b),ang=i*2.4+v*1.4,rr=r*(1-v*v);
  let pt=polar(x,y,rr,ang,.82),tail=polar(x,y,rr+4*(1-v),ang-.22,.82);
  p.line(...pt,...tail,C[3],k*(.52+.48*v));p.dot(...pt,C[6],k);
  if(i%4===0)p.glow(...pt,4,C[3],k*.28)
 }
 p.glow(x,y,r,C[3],k*.65);star(p,x,y,(3+u*5)*k,C,k);
}
export function feather(p,fn,w,C,k,seed=0){
 if(w<.2||k<.02)return;
 const l=[],r=[];
 for(let i=0;i<=16;i++){
  const v=i/16,[x,y]=fn(v),[x2,y2]=fn(v+.001),a=atan2(y2-y,x2-x),s=sin(a),c=cos(a);
  let a1=pow(sin(PI*pow(v,.76)),.86)*w*(i===10||i===13?.7:1);
  l.push([x-s*a1,y+c*a1]);r.push([x+s*a1*.73,y-c*a1*.73])
 }
 p.poly(l.concat([...r].reverse()),C[2],k);p.poly(l.concat(l.map((v,i)=>fn(i/16)).reverse()),C[4],k);
 p.polyline(l,C[5],k);p.polyline(r,C[3],k);trace(p,fn,.08,1,C[6],k,10);
 for(let i=5;i<14;i+=3)p.line(...fn(i/16),...l[i+2],C[3],k*.9);
 p.glow(...fn(.71),8,C[4],k*.2)
}
