// Original native-map recipe using the MIT PixelFX painter. Arrow construction is
// informed by projectiles/arrow; geometry is authored for 16px map tiles, not scaled down.
import {hex,clamp} from '../../core/index.js';
export const meta={name:'Cross arrow rain',desc:'One physical volley over five 16px cells; all land together, no extra hits.',tags:['arrow','map','one-shot'],size:[88,120],origin:[44,96],duration:.72,loop:false,fps:30,bg:'dark',options:{seed:13,palette:['#24333e','#647987','#b0c0c0','#e7e5cf'],wood:'#b49368',dust:'#ad9b7b'}};
const points=[[0,0],[0,-16],[16,0],[0,16],[-16,0]];
function arrow(p,x,y,C,W){
 p.line(x+3,y-12,x+.5,y-2,C[0]);p.line(x+4,y-12,x+1,y-2,W);
 p.line(x+2,y-11,x,y-13,C[2]);p.line(x+3,y-9,x+5,y-11,C[3]);
 p.poly([[x-2,y-4],[x,y],[x+3,y-3],[x+1,y-3]],C[0]);p.line(x-1,y-3,x,y-1,C[3]);
}
export function drawBack(p,t,o){
 if(t<.25||t>=meta.duration)return;const u=clamp((t-.25)/.47),C=o.palette.map(hex),D=hex(o.dust);
 for(const [x,y] of points){
  if(u<.62){p.ellipse(x,y+1,3+u*7,1+u*2,D,(1-u)*.34);p.line(x-3-u*5,y+2,x+3+u*5,y+2,C[1],(1-u)*.4);}
  for(let i=0;i<3;i++){const sign=i%2?-1:1;const dx=sign*(2+i*2+u*4),dy=-Math.sin(u*Math.PI)*(2+i);if(u<.8)p.line(x+dx,y+dy,x+dx+1,y+dy,D,(1-u)*.7);}
 }
}
export function draw(p,t,o){
 if(t<0||t>=meta.duration)return;const C=o.palette.map(hex),W=hex(o.wood);
 for(let i=0;i<points.length;i++){
  const [x,y]=points[i],local=t;const fall=clamp(local/.25);let tipY=y-4-(1-fall)*48,tipX=x+(1-fall)*15;
  if(t<.25){
   p.line(tipX+3,tipY-17,tipX+5,tipY-25,C[1],.6);p.line(tipX+6,tipY-8,tipX+7,tipY-14,C[2],.45);arrow(p,tipX,tipY,C,W);
  }else{
   const u=(t-.25)/.47;
   if(u<.40){const r=1+u*10;p.line(x-r,y-5,x+r,y-5,C[3],1-u*2);p.line(x,y-5-r,x,y-5+r,C[2],1-u*2);}
   if(u<.65){p.line(x+2,y-11,x,y-3,W,1-u);p.line(x+2,y-11,x+3,y-12,C[2],1-u);}
  }
 }
}
