// Advanced Eileen: one travelling helix rises from the original damage ring.
// All geometry stays behind the map units. The upper aperture leaves the
// top-row damage digits clear throughout their upward travel.
import {col,rand,smooth,lerp,ease,TAU,PI,sin,cos,max,min,abs,pow,uv,fall,env,bez,trace,star} from './paint.mjs';

const ochre=col('3a1927 6d2e37 a03e36 de6936 f6984a ffd98a fff7cd');
const copper=col('331830 61273e 9b3948 cf5439 eb874a f9c174 ffeabe');
const light=col('662e2a 934c32 bf6037 de8947 ffc467 ffe9ad fffff3');

// Swept flame profile. Each band has a continuous illuminated lip and a
// darker burn line. A change in width moves the edge rather than dithering it.
function curl(p,F,width,C,power=1,N=40){
 const rim=[],face=[],mid=[],shadow=[],back=[];
 const rails=[rim,face,mid,shadow,back];
 for(let i=0;i<=N;i++){
  const u=i/N,[x,y]=F(u),[a,b]=F(u+.001),r=width(u)/max(.0001,Math.hypot(x-a,y-b));
  const nx=(y-b)*r,ny=(a-x)*r;
  for(let n=0;n<5;n++){
   let v=[-1,-.69,-.25,.38,1][n];
   rails[n].push([x+nx*v,y+ny*v])
  }
  if(i%4===1)p.glow(x,y,10,C[3],.30*power);
 }
 const paint=(hi,lo,c)=>p.poly([...hi,...lo.slice().reverse()],C[c],min(1,power*1.8));
 paint(rim,back,1);paint(rim,shadow,3);paint(rim,mid,4);paint(rim,face,5);
 p.polyline(rim,C[6],power);p.polyline(back,C[2],power);
}
function corona(p,x,y,t,open,life){
 const spin=t*5.32,tilt=-.241+.034*sin(9*t);
 const radius=83*open,depth=24*open;
 const orbit=(a,r=1,dy=0)=>{
  const dx=cos(a)*radius*r;
  return [x+dx,y+sin(a)*depth*r+tilt*dx+dy]
 };
 if(radius<3)return;
 p.glow(x,y,radius*1.16,ochre[3],.27*life);
 // Three uneven streams move along the inclined upper ellipse.
 for(let i=0;i<3;i++){
  const angle=spin+i*TAU/3;
  const path=u=>orbit(angle+u*2.27,.88+u*.13+.023*sin(8*u+spin),3*sin(u*PI+i)*open);
  const width=u=>open*(.45+(5.9+1.25*sin(11*u+spin))*pow(sin(PI*u),.67))*(.81+.24*u);
  curl(p,path,width,i===1?ochre:copper,life,56);
  const f=u=>orbit(angle+.15+u*1.96,.68+u*.12,.8*sin(8*u+spin));
  trace(p,f,0,1,light[5],life,48);
  for(let j=0;j<3;j++){
   let a=angle+.49+j*.48;
   const H=(r,o=0)=>orbit(a+o,r);
   let gem=[H(.55),H(.69,-.044),H(.80),H(.69,.044)];
   p.poly(gem,ochre[4],life);p.line(...gem[0],...gem[2],light[6],life)
  }
  if(open>.18){
   const r=orbit(angle+.52,1.08);
   const glow=4.4*open*(.80+.20*sin(18*t+2*i));
   star(p,...r,glow*1.75,light,life*smooth(.18,.6,open),.68)
  }
  const out=u=>orbit(angle-.29+u*1.93,1.11+.045*u);
  trace(p,out,0,1,light[5],life*.82,52);
  if(i!==1)star(p,...out(.86),open*(4.8+1.6*cos(spin+i)),light,life,1.16)
 }
 // Individual licks start on the moving rim, slow near their tops and detach.
 for(let n=0;n<16;n++){
  const v=rand(212,n),a=n*2.4+spin*.55;
  const h=(8+v*13+3*sin(t*21+n))*open;
  const G=orbit(a,.96);
  const F=bez(G,orbit(a-.19,1.03,-h*.34),orbit(a+.02,.98,-h*.62),orbit(a-.27,1.05,-h));
  if(sin(a)>.32&&abs(cos(a))<.70)continue;
  curl(p,F,u=>open*(1-u)**.88*(1.9+3.65*v)*(.85+.25*sin(8*u+t*20)),n%3?ochre:light,life,14)
 }
}
export function sunring(p,x,y,d,r){
 if(d<=0||d>.815)return;
 const rise=ease.outCubic(uv(d,0,.315)),drain=smooth(.39,.79,d);
 const lift=95*rise+17*drain;
 const yTop=y+5-lift,life=env(d,0,.095,.525,.80);
 const top=smooth(.078,.275,d)*(1-smooth(.456,.72,d));
 // A single rising scroll. Its upper end joins the suspended ring.
 const W=(u,offset=0)=>{
  const theta=-1.85+6.6*d+u*TAU*.91;
  const R=lerp(r*.91,79,u)-12*sin(PI*u)+offset;
  const dx=cos(theta)*R;
  // Dip the rear turn behind the unit, keeping the aperture open.
  const dip=18*max(0,-sin(theta))**3*sin(PI*u)*rise;
  return [x+dx,y+4-lift*u+sin(theta)*lerp(52,24,u)-lerp(.08,.24,u)*dx+dip]
 };
 if(life>.01){
  const begin=drain*.96,end=min(1,.2+.8*rise);
  const s=u=>lerp(begin,end,u);
  const F=u=>W(s(u)),width=u=>life*(.4+5.4*pow(sin(u*PI),.61))*(1+.16*sin(16*u-12*d));
  // The narrow light streaks separate from the main current during release.
  if(begin<end&&life>.07){
   curl(p,F,width,copper,life,120);
   for(let n=0;n<3;n++){
    const g=u=>W(s(u),(n%2?1:-1)*(5+3*n+sin(11*u+d*9)*3+9*drain));
    trace(p,g,.13*n,.96-.046*n,n%2?ochre[4]:light[5],life*.86,98);
   }
   for(let i=0;i<12;i++){
    const q=(d*1.74+rand(i,67))%1;
    const P=W(s(q),10*sin(i*72.5+9*d));
    star(p,...P,(i%3?2:4)*life*sin(PI*q),light,life)
   }
  }
 }
 if(top>.03)corona(p,x,yTop,d,top,life*smooth(.03,.23,top));
 // Isolated cinders travel past the upper edge rather than staying on the ring.
 for(let i=0;i<34;i++){
  const v=rand(i,260),u=uv(d,.09+.32*rand(i,90),.53+.27*v);
  const k=sin(u*PI)**.82*life;
  if(k<.025)continue;
  const angle=i*2.4+.82*u,rx=45+49*v;
  const px=x+rx*cos(angle)+4*sin(7*u+i),py=y+12-136*ease.outQuad(u)+19*sin(angle);
  p.line(px,py,px+2*sin(angle),py+5*k,ochre[4],k);p.dot(px,py,light[6],k);
  if(i%5===0)star(p,px,py,3.5*k,light,k)
 }
}
