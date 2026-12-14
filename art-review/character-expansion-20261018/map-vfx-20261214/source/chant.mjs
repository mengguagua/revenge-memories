// Eileen's own map atlas, at its native four samples per map pixel. The hand
// poses follow the two casting sequences in critical-cinema-20261103/assets/v2.
// Foot position, status overlay and all unit state still come from the engine.
import {readImage} from './frames.mjs';
import {createFrame,painterFor,col,smooth,lerp,round,sin,cos,clamp,atan2,shift,shape,edge} from './paint.mjs';
const material=new Map();
const [ink,deep,blue,white,trim,leather,skin,light,wine,shade,hair]=col('172638 31445d 3976b5 e4e1c8 a7d7e5 bd9d68 dda77d f3c697 9e4247 89516d 822f45');
export function pieces(up){
 if(material.has(up))return material.get(up);
 const src=readImage('../../../actual/assets/map-skills-20261029/eileen_'+(up?'advanced':'base')+'-actor.png');
 // Existing native elbow and hairline cuts from prepare_actions_v5.
 const limit=up?[50,47,45,43,41,36,36,35,35,31,31,31,31,31,31,31,31]:[46,43,42,42,37,36,35,35,35,35,35,35,35];
 let atlas={head:[],bust:[],skirt:[],feet:[]};
 for(let y=0;y<128;y++)for(let x=0;x<128;x++){
  let v=src.readUInt32LE(4*(y*2048+x));if(!(v>>>24))continue;
  const i=y-16-(up?19:24);
  if(i<0||x<=16+(limit[i]??-17))continue;
  if(y<=54 && x<52)continue;
  if(x>69 && y>59 && y<66 && v!==(wine>>>0))continue;
  if(x>=77 && y<70 && v!==(wine>>>0))continue;
  if(y>=77)atlas.feet.push([x,y,v]);
  else if(y<=(up?52:54)||(x>=70&&v===(wine>>>0)&&y<=(up?69:72))||(x>=(up?73:79)&&y<=(up?69:72)&&v===(ink>>>0)))atlas.head.push([x,y,v]);
  else if(y<(up?65:66)){
    if(x<=(up?54:52)&&y<(up?62:61))continue;
    if(x>=(up?72:70)&&y>=60)continue;
    atlas.bust.push([x,y,v]);
  }else atlas.skirt.push([x,y,v]);
 }
 material.set(up,atlas);return atlas
}
// time, head offset, near elbow and hand, far elbow and hand, hand rotation.
function keys(end){
 return [
 [0, 0, 0, 50,66,57,72, 75,65,79,68, .58,.35],
 [.06, 0,1, 53,66,65,60, 77,64,69,59,-.48,-2.2],
 [.135,0,2, 58,64,71,55, 78,62,73,53,-.86,-1.97],
 [.2,-1,-1, 47,54,45,40, 78,54,79,40,-1.85,-1.26],
 [.265,-1,-3, 47,46,41,31, 78,46,84,31,-1.95,-1.2],
 [.31, 0,-3, 48,46,43,30, 78,46,85,32,-1.84,-1.12],
 [.385,2,0, 55,66,63,62, 82,55,96,49,-.91,-.5],
 [.57,2,0, 54,66,62,62, 82,56,96,51,-.95,-.55],
 [end-.33,1,0, 53,66,61,63, 82,56,95,52,-1.1,-.56],
 [end-.17,0,1, 51,66,59,64, 79,63,89,60,-.57,-.16],
 [end-.065,0,0, 50,66,57,72, 75,65,79,68,.58,.35]
 ]
}
function pose(t,end){
 const K=keys(end);let i=K.findIndex(k=>k[0]>t);
 if(i<1)return K.at(-1);
 const u=smooth(K[i-1][0],K[i][0],t);
 return K[i-1].map((v,n)=>n>=11?lerp(v,K[i][n],u):round(lerp(v,K[i][n],u)))
}
export function arm(p,up,a,b,c,angle,near,open){
 const sleeve=up?ink:wine,rim=up?deep:shade,band=up?white:leather;
 function bar([x,y],[xx,yy],r1,r2,C){
  const d=Math.hypot(xx-x,yy-y),M=shift(x,y,atan2(yy-y,xx-x));
  shape(p,M,[[0,-r1],[d,-r2],[d,r2],[0,r1]],C);
  p.disc(x,y,r1,C,1);p.disc(xx,yy,r2,C,1)
 }
 bar(a,b,5,4,ink);bar(b,c,4,3,ink);
 bar(a,b,3.8,2.9,sleeve);bar(b,c,2.9,2,up?deep:skin);
 const dx=c[0]-b[0],dy=c[1]-b[1],m=shift(...b,atan2(dy,dx));
 const L=Math.hypot(dx,dy);
 shape(p,m,[[L-6,-3],[L-2,-3],[L-2,3],[L-6,3]],up?white:shade);
 edge(p,m,[[L-6,-3],[L-6,3]],band);
 const M=shift(...c,angle,1);
 const pts=open?[[0,-2],[3,-4],[5,-4],[4,-2],[8,-2],[8,0],[6,1],[6,3],[3,3],[0,2]]:[[0,-2],[4,-2],[5,1],[4,3],[0,2]];
 shape(p,M,pts,skin);edge(p,M,[...pts,pts[0]],ink);
 edge(p,M,[[1,-1],[4,-1],[open?6:4,-1]],light);
 if(open)edge(p,M,[[2,-2],[4,-3]],light);
 const M2=shift(...a,0,1);
 shape(p,M2,[[-6,0],[-3,-5],[3,-4],[6,1],[2,5],[-4,4]],ink);
 shape(p,M2,[[-5,0],[-3,-4],[2,-4],[5,1],[2,4],[-4,3]],white);
 if(up)shape(p,M2,[[-3,0],[0,-3],[4,0],[2,3],[-3,2]],blue);
 else edge(p,M2,[[-3,2],[2,3],[4,1]],leather)
}
export function chantFrame(j,t){
 const up=j.advanced,f=createFrame(128,128),p=painterFor(f);
 const A=pieces(up),[,dx,dy,ex,ey,hx,hy,fx,fy,gx,gy,r1,r2]=pose(t,j.seconds);
 const open=t>.17&&t<j.seconds-.14;
 const lift=smooth(.08,.29,t)*(1-smooth(j.seconds-.34,j.seconds-.07,t));
 const plot=(x,y,c)=>p.px(round(x),round(y),c);
 // The legs and boot line do not translate. Wrap the cloak behind the body.
 for(const [x,y,c] of A.feet)plot(x,y,c);
 for(const [x,y,c] of A.skirt){
   let pix=c;
   if(x>=68&&x<76&&(c===(skin>>>0)||c===(leather>>>0)))pix=up?deep:white;
   if(y>=66&&x>=70&&x<78&&y<75)pix=x<72?ink:white;
   if(x>=70&&y<75&&x>70+(y-65)*1.2)continue;
   if(x<55&&y<69)continue;
   if(x<53&&y<68)continue;
   if(x>=68&&x<=73&&y>=70&&y<77)pix=x===68?ink:white;
   plot(x,y,pix)
 }
 const root=shift(dx,dy);
 shape(p,root,[[58,48],[51,49],[44,54],[37,56-3*lift],[32,59-4*lift],[34,65-4*lift],[53,58],[59,52]],ink);
 shape(p,root,[[58,47],[51,49],[44,54],[37,57-3*lift],[33,60-4*lift],[35,63-4*lift],[53,57],[58,52]],wine);
 for(const [x,y,c] of A.head)if(x>=70){
  const q=clamp((x-70)/25);
  plot(124-x+dx,y+dy-q*lift*(7+3*sin(t*13+x*.2)),c)
 }
 arm(p,up,[69+dx,58+dy],[fx,fy],[gx,gy],r2,false,open);
 p.poly([[53,55+dy],[69+dx,53+dy],[71,67],[54,68]],ink);
 for(const [x,y,c] of A.bust){
   const u=clamp((67-y)/11);plot(124-x+dx*u,y+dy*u,c)
 }
 p.line(57,65,66,65,shade);p.line(58,66,68,66,ink);
 p.disc(64+dx,58+dy,2.5,ink,1);p.disc(64+dx,58+dy,1.5,leather,1);p.px(64+dx,57+dy,white);
 for(const [x,y,c] of A.head)if(x<70)plot(124-x+dx,y+dy,c);
 // Hair closes over the old grip gap, then lifts slightly as the hands open.
 let top=up?38:40;
 p.poly([[55+dx,top+3+dy],[60+dx,top+dy],[66+dx,top+2+dy],[70+dx,top+6+dy],[61+dx,top+6+dy],[57+dx,top+6+dy]],wine);
 p.polyline([[54+dx,top+4+dy],[57+dx,top+1+dy],[63+dx,top+dy],[67+dx,top+2+dy],[70+dx,top+6+dy]],ink);
 if(t>=.07&&t<.29){p.line(63+dx,49+dy,66+dx,49+dy,ink);p.line(63+dx,50+dy,66+dx,50+dy,skin)}else{p.line(65+dx,49+dy,65+dx,51+dy,ink);p.px(64+dx,49+dy,light)}
 arm(p,up,[55+dx,58+dy],[ex,ey],[hx,hy],r1,true,open);
 // Close the silhouette at the elbow and waist without changing the boot line.
 const pixels=f.color.slice();
 for(let y=18;y<77;y++)for(let x=18;x<109;x++){
   const i=y*128+x,v=pixels[i];
   if(!v||v===(ink>>>0))continue;
   for(let n of [-128,128,-1,1])if(!pixels[i+n])f.color[i+n]=ink
 }
 return f
}
export function castPlate(j,t,rgba,terrain){
 const f=chantFrame(j,t),[x,y]=j.from,W=j.width*4;
 for(let r=0;r<128;r++)for(let u=0;u<128;u++){
   if(r>=78&&r<=89&&u>=36&&u<92)continue;
   const i=(4*y-64+r)*W+4*x-64+u;
   rgba[i]=f.color[r*128+u]||terrain[i]
 }
}
