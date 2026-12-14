import {sunring} from './sunring.mjs';
import {col,clamp,rand,smooth,lerp,ease,TAU,PI,sin,cos,sqrt,hypot,atan2,min,max,abs,floor,pow,round,exp,flame,rose,dawn,azure,gold,sky,jade,earth,uv,fall,env,polar,shift,shape,edge,bez,trace,ribbon,star,arc,ring,seal,sparks,flare,contact,charge,feather} from './paint.mjs';

const ember=col('441832 962247 c43049 e94339 ff7828 ffc143 fffbc2');
const sun=col('4a1428 c03628 f26419 ffa72d ffda60 fff595 fffff4');
const opal=col('163353 176482 2898aa 72d5cc b6f2ce fefed4 ffffff');

// Separate emission, travelling head and target layers for the live map.
export function projectileHead(p,P,t,heal,up,a,C=heal?(up?sky:jade):(up?ember:flame),B=heal?(up?gold:opal):(up?sun:gold)){
 star(p,...P,(heal?(up?10:7):(up?7:5))*a,B,a,1.6);
 if(heal){
  for(let s of [-1,1])for(let l=0;l<3;l++){
   let f=bez(P,[P[0]-6,P[1]-s*(6+l)],[P[0]-13,P[1]-s*(5+l*4)],[P[0]-26+4*l,P[1]-s*(11+l*4+sin(t*24)*5)]);
   feather(p,f,(3.4-l*.3)*a,l===1?B:C,a)
  }
 }
}
function cast(p,j,t,front,heal){
 if(j.part==='target')return;
 const up=j.advanced,x=j.from[0]*2,y=j.from[1]*2,cx=j.center[0]*2,cy=j.center[1]*2;
 const C=heal?(up?sky:jade):(up?ember:flame),B=heal?(up?gold:opal):(up?sun:gold);
 const m=heal?[x+14,y-18]:[x,y-25],end=[cx,cy-6];
 const k=env(t,.01,.15,.31,.52);
 if(!front&&k>.01){
   ring(p,x,y+10,24*k+3,7*k+1,t*10,C,k,1.6,3);
   if(up)ring(p,x,y+9,20*k,5*k,-t*6,B,k,1.6,3)
 }
 if(heal&&front)charge(p,...m,t,.03,.3,B,2,24);
 if(!heal&&t>.035&&t<.49){
   // Light gathers between the raised palms. No blade arc or sword flash.
   const lift=smooth(.09,.26,t),light=env(t,.04,.24,.30,.414);
   const X=x+(1-lift)*7,Y=y-4-21*lift;
   if(!front){
    for(let i=0;i<13;i++){
     const v=uv(t,.03+.09*rand(i,3),.30),theta=2.4*i+v*.7;
     const d=(1-v)*(20+12*rand(4,i));
     const ax=X+cos(theta)*d,ay=Y+sin(theta)*d*.73;
     p.line(ax,ay,ax+cos(theta)*2,ay+sin(theta)*2,C[4],light);
     p.dot(ax,ay,B[6],light)
    }
    p.glow(X,Y,21,B[4],.55*light);
    if(up)ring(p,x,y+8,18+5*lift,6,.6-t*5,B,light*.85,1.3,3)
   }else{
     const b=env(t,.17,.26,.3,.36);
     if(b>.01){
      tongue(p,X,Y+2,12*b,3.6*b,t*12,C,b,-2);
      star(p,X,Y,5.1*b,B,b,1.15)
     }
     if(t>.32){const u=env(t,.32,.39,.41,.49);star(p,x+17,y-9,3*u,B,u)}
   }
 }
 if(j.part==='caster'||front||t<.30||t>.72)return;
 const u=uv(t,.30,.58),tip=u,tail=uv(t,.44,.72),wave=heal?42:15;
 const path=(v,o=0)=>[lerp(m[0],end[0],v),lerp(m[1],end[1],v)-sin(PI*v)*wave+o];
 const a=fall(t,.58,.72);
 for(let n=0;n<3;n++){
   let f=r=>{const q=lerp(tip,tail,r);return path(q,sin(q*PI)*(n===0?0:sin(q*13-9*t+n*PI)*(up?11:7)))};
   ribbon(p,f,v=>pow(1-v,.91)*(n?2.15:5)*a,n?B:C,a,38,n?.15:.66)
 }
 projectileHead(p,path(tip),t,heal,up,a,C,B);
 for(let n=0;n<32;n++){
  let q=lerp(tail,tip,rand(n,7)),v=rand(n,9);
  let pos=path(q,(v-.5)*(heal?32:25)*sin(q*PI));star(p,...pos,a*(n%4?1.3:3.2),n%2?C:B,a)
 }
}
function tongue(p,x,y,h,w,t,C,k,lean){
 let f=v=>[x-v*lean+w*sin(v*7-t)*sin(v*PI),y-h*v];
 ribbon(p,f,v=>w*pow(1-v,.8)*(.74+.48*sin(v*PI*1.7)),C,k,14,.38);
 const f2=bez([x-w,y],[x+w*.4,y-h*.32],[x-lean*.6-w,y-h*.47],[x-lean*.8+w*.2,y-h*.64]);
 ribbon(p,f2,v=>w*.68*(1-v),sun,k,10,.32)
}
export function fire(p,j,t,front){
 cast(p,j,t,front,false);
 if(j.part==='caster')return;
 const up=j.advanced,x=j.center[0]*2,y=j.center[1]*2,d=t-.58;
 const C=up?ember:flame,B=up?rose:flame;
 if(front){contact(p,j,t,up?sun:gold,true);return}
 if(t<.42)return;
 let a=env(d,0,.08,.32,up?.80:.62),b=env(d,-.16,-.02,.16,up?.65:.54);
 const r=(up?81:53)*(.16+.84*ease.outCubic(uv(d,-.045,.16)))+6*smooth(.22,.6,d),sy=up?.88:.78;
 if(b>0){
   p.glow(x,y,r*1.47,C[3],.39*b);
   for(let n=0;n<3;n++)ring(p,x,y+3,r*(.72+n*.14),r*(.72+n*.14)*sy,t*(n%2?6:-5)+n,n===1?C:sun,b*.78,n===1?4:1.4,5);
 }
 if(d<0)return;
 for(let n=0;n<(up?33:24);n++){
   let q=rand(n,8),ang=n*2.4+t*(2+q),k=a*env(d,0,.04+q*.13,.20+q*.22,up?.78:.58);
   const R=r*(.77+q*.19),P=polar(x,y+5,R,ang,sy);
   let h=(up?35:28)*(.6+q*.7)*(.81+.19*sin(n+23*t));
   if(k>.01)tongue(p,...P,h*k,(4+q*4)*k,t*20+n,n%3===0?B:C,k,cos(ang)*9+sin(ang)*15)
 }
 for(let n=0;n<4;n++){
   const theta=n*TAU/4+t*4.3,F=v=>polar(x,y+4,r*(.72+.41*v),theta+2.35*v,sy);
   ribbon(p,F,v=>sin(PI*v)*6*a,n%2?C:sun,a,32,.58);
   star(p,...F(.96),6*a,sun,a)
 }
 if(up)sunring(p,x,y,d,r);
 for(let i=0;i<68;i++){
  let q=rand(i,15),v=uv(d,q*.21,.38+.41*rand(i,12)),k=sin(v*PI)*a;
  const ang=i*2.4+v*.4,P=polar(x,y,r*(.64+q*.58),ang,.84);
  let px=P[0]+6*sin(i+d*11),py=P[1]-(up?91:67)*v;
  if(k<.02)continue;
  p.line(px,py,px+q*3,py-4*k,C[4],k);p.dot(px,py,sun[6],k);if(i%6===1)star(p,px,py,k*3.8,sun,k)
 }
}

function petal(p,root,theta,len,w,k,C,B){
 const m=shift(...root,theta),a=bez(m(0,0),m(len*.23,-w),m(len*.67,-w*1.24),m(len,0)),b=bez(m(0,0),m(len*.23,w*.64),m(len*.58,w*1.23),m(len,0));
 let lo=[],hi=[],spine=[];
 for(let i=0;i<=18;i++){let v=i/18;lo.push(a(v));hi.push(b(v));spine.push(m(len*v,w*.24*sin(v*PI)))}
 p.poly([...lo,...hi.reverse()],C[1],k);p.poly([...lo,...spine.reverse()],C[4],k);
 p.polyline(lo,C[6],k);p.polyline(hi,C[3],k);p.polyline(spine,B[5],k);
 for(let i=0;i<2;i++)trace(p,bez(m(2,0),m(len*.35,-w*(.45+i*.28)),m(len*.55,-w*(.58+i*.15)),m(len*(.8+i*.13),-.2*w)),.12,.97,i?C[3]:B[5],k,16);
 p.glow(...a(.79),len*.39,C[4],k*.32)
}
function lotus(p,x,y,t,k,bloom){
 p.glow(x,y-12,49,sky[4],k*.38);
 const root=[x,y];
 // Back chalice, inner pearl and two opening rows in front of it.
 for(let i=-3;i<=3;i++){
   const theta=-PI/2+i*(.14+.23*bloom),h=(41-abs(i)*2+3*sin(11*t+i))*bloom;
   petal(p,root,theta,h,10*bloom,k,i%2?sky:opal,gold)
 }
 for(let s of [-1,1]){
   let c=shift(x,y,0,bloom,s);
   for(let n=0;n<4;n++){
    let path=bez(c(1,0),c(27,-15+n),c(33,-5+n*3),c(59-n*6,-27+12*n+sin(t*15+n)*4));
    feather(p,path,(7.7-n*.6)*bloom,n%2?gold:opal,k)
   }
 }
 for(let i=-2;i<=2;i++)petal(p,root,-PI/2+i*(.23+.52*bloom),(24+abs(i)*7)*bloom,(10-abs(i))*bloom,k,opal,gold);
 for(let i=-1;i<=1;i++)petal(p,root,-PI/2+i*1.22,(14+abs(i)*9)*bloom,7*bloom,k,gold,sky);
 star(p,x,y-12,k*6,gold,k,1.1);star(p,x,y-47*bloom,k*5,gold,k);
}
export function heal(p,j,t,front){
 cast(p,j,t,front,true);
 if(j.part==='caster')return;
 const up=j.advanced,x=j.center[0]*2,y=j.center[1]*2,d=t-.58,C=up?sky:jade,B=up?gold:opal;
 let a=env(d,-.05,.08,up?.46:.31,up?.79:.59),v=ease.outCubic(uv(d,-.04,.27));
 if(a<.01)return;
 if(front){
   star(p,x,y-6,6.2*fall(d,.02,.18),B,a);
   arc(p,x,y+11,22,6,.01,PI-.01,1.6,C,a,.41);return
 }
 const R=(up?37:30)*(.31+.69*v),h=up?56:43;
 p.glow(x,y-12,R*1.7,C[4],.4*a);
 seal(p,x,y+10,R,t*2,C,a,8,.32);
 ring(p,x,y+10,R+6,12,-t*3,B,a,1.1,3);
 for(let s of [-1,1]){
   let M=shift(x,y+10,0,1,s),path=bez(M(0,1),M(52,4),M(up?56:42,-36),M(up?30:12,-h-12));
   const f=q=>path(q*v);
   ribbon(p,f,u=>a*(1-u)*3.1,C,a,25,.38);
   for(let n=0;n<6;n++){
    let u=.22+n*.137,root=path(u),e=clamp((v-u)*5.5),theta=-PI/2+s*(n%2?1.13:-.76)+.12*sin(t*13+n);
    if(e>0){
     petal(p,root,theta,(13+5*(n%2))*e,4.5*e,a,n%2?C:opal,B);
     if(n%2===0)star(p,...root,a*3.2,B,a)
    }
   }
   star(p,...f(1),5*a,B,a)
 }
 if(up){
   const yy=y-56-18*v-5*sin(d*7);
   const b=env(d,0,.14,.49,.78);
   if(b>.01){
    seal(p,x,yy-10,34*v,t*1.7,gold,b*.97,12,1);
    ring(p,x,yy-10,40*v,40*v,-t*1.8,sky,b*.71,1.4,3);
    lotus(p,x,yy+5,t,b,v)
   }
 }else if(d>0){
   for(let s of [-1,1]){
    const z=x+s*27,w=y-25-12*v+sin(d*13+s)*2.5;
    for(let n=-2;n<=2;n++)petal(p,[z,w],-PI/2+n*.61+s*.3,(10+4*abs(n))*v,4*v,a,opal,gold);
    star(p,z,w-4,a*4,gold,a)
   }
 }
 for(let i=0;i<37;i++){
   let u=uv(d,-.05+.21*rand(i,3),.29+rand(i,1)*.49),q=a*sin(u*PI),angle=i*2.399+u*1.33;
   let px=x+cos(angle)*(R+rand(i,6)*17),py=y+7+sin(angle)*10-u*(up?102:70);
   if(q<.01)continue;
   if(i%4===0)star(p,px,py,4*q,B,q);
   else{p.line(px,py,px,py+5*q,C[3],q*.74);p.dot(px,py,B[6],q)}
 }
}
