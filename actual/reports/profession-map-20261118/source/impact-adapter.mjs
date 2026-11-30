// Native 16px-map VFX authored using the MIT PixelFX painter. Flight is shared with
// the preview's analytical ballistic model; there is no second falling-arrow emitter.
import {hex,clamp} from "file:///Users/gcc/gaocc/project/revenge-memories/art-review/bow-knight-map-20261113/source/pixelfx-work/src/core/index.js";
import {TIMING,ENDS,trajectory} from "file:///Users/gcc/gaocc/project/revenge-memories/art-review/bow-knight-map-20261113/ballistics.mjs";
export const meta={name:'Cross arrow rain / ballistic revision',desc:'Five continuous parabolic arrows, velocity-aligned heads, falling wakes, one contact per cell.',tags:['arrow','map','one-shot'],size:[256,144],origin:[0,0],duration:2,loop:false,fps:60,bg:'dark',options:{seed:13,palette:['#24333e','#647987','#b0c0c0','#ece7d2'],wood:'#b49368',dust:'#b9a080',hot:'#e5ce9c'}};
function arrow(p,a,C,W){
 const speed=Math.hypot(a.vx,a.vy),ux=a.vx/speed,uy=a.vy/speed,nx=-uy,ny=ux;
 const pos=(u,v)=>[a.x+ux*u+nx*v,a.y+uy*u+ny*v];
 p.line(...pos(-9,0),...pos(-2,0),C[0]);p.line(...pos(-8,-1),...pos(-3,-1),W);
 p.poly([pos(0,0),pos(-4,-2),pos(-3,0),pos(-4,2)],C[0]);
 p.poly([pos(0,0),pos(-3,-1),pos(-2,0)],C[3]);p.line(...pos(-3,0),...pos(-3,1),C[1]);
 p.line(...pos(-9,0),...pos(-11,-2),C[2]);p.line(...pos(-8,0),...pos(-10,2),C[3]);
}
function wake(p,i,time,C){
 const current=trajectory(i,time);if(!current.visible)return;
 // Short previous-position samples keep every wake behind the head and on its own parabola.
 for(let k=1;k<=4;k++){
  const a=trajectory(i,time-k*.028),b=trajectory(i,time-(k+1)*.028);if(time-(k+1)*.028<TIMING.release)continue;
  const angle=current.angle,px=-Math.sin(angle),py=Math.cos(angle),spread=current.vy>0?2.2:1;
  for(const sign of [-1,1])p.line(a.x+px*spread*sign,a.y+py*spread*sign,b.x+px*spread*sign,b.y+py*spread*sign,C[k===1?2:1],(current.vy>0?.85:.32)*(1-k/5));
 }
}
export function drawBack(p,t,o){
 const time=t+TIMING.release,age=time-TIMING.impact;if(age<0||t>=meta.duration)return;
 const C=o.palette.map(hex),D=hex(o.dust),H=hex(o.hot),u=clamp(age/.70);
 for(const [x,y] of ENDS){
  if(age<.38){const q=age/.38,rx=3+q*9,ry=1+q*3;for(let k=0;k<18;k++){const a=k*Math.PI/9;if(k%3===0&&q>.55)continue;p.line(x+Math.cos(a)*rx,y+12+Math.sin(a)*ry,x+Math.cos(a+.19)*rx,y+12+Math.sin(a+.19)*ry,q<.28?H:D,(1-q)*.8);}p.ellipse(x,y+12,4+q*5,1.2+q*2,D,(1-q)*.28);}
  for(let i=0;i<6;i++){const sign=i%2?1:-1,life=.34+i*.045;if(age>life)continue;const a=age/life,xx=x+sign*(2+i*.6+age*(10+i*3)),yy=y+12-Math.sin(a*Math.PI)*(2+i*.25);p.line(xx,yy,xx+sign*(1+a),yy,D,(1-a)*.7);}
 }
}
export function draw(p,t,o){
 if(t<0||t>=meta.duration)return;const time=t+TIMING.release,C=o.palette.map(hex),W=hex(o.wood),H=hex(o.hot);
 if(time<TIMING.impact){
  for(let i=0;i<ENDS.length;i++){const a=trajectory(i,time);wake(p,i,time,C);arrow(p,a,C,W);if(a.vy>65)p.glow(a.x,a.y,2.3,C[2],.08);}
  return;
 }
 const age=time-TIMING.impact;
 for(let i=0;i<ENDS.length;i++){
  const [x,y]=ENDS[i];
  if(age<.16){const q=age/.16,r=2+Math.sin(q*Math.PI)*4.5;for(const a of [0,.78,1.57,2.35]){const dx=Math.cos(a)*r,dy=Math.sin(a)*r;p.line(x-dx,y-dy,x+dx,y+dy,q<.4?C[3]:H,(1-q)*.9);}p.glow(x,y,7,H,.24*(1-q));}
  for(let k=0;k<7;k++){
   const life=.22+(k%3)*.085;if(age>=life)continue;const a=-2.9+k*.45+(i%2)*.12,speed=15+(k%3)*12,xx=x+Math.cos(a)*speed*age,yy=y+Math.sin(a)*speed*age+42*age*age;
   p.line(xx,yy,xx-Math.cos(a)*1.8,yy-Math.sin(a)*1.8,k%3===0?H:C[2],1-age/life);
  }
  if(false){const a=trajectory(i,TIMING.impact),k=1-age/.4,s=Math.hypot(a.vx,a.vy);p.line(x-a.vx/s*7,y-a.vy/s*7,x,y,W,k);p.line(x-a.vx/s*8,y-a.vy/s*8,x-a.vx/s*9,y-a.vy/s*9,C[2],k);}
 }
}
