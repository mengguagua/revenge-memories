import {createFrame,createFx,clearFrame,composite,hex,rgb,scale,mix,smooth,backdrop,clamp,rand,painterFor} from './core/index.js';
import * as whale from './fx/tide/starwhale.js';
import {seascape,reflect} from './seascape.mjs';
import {target} from './target.mjs';
const width=256,height=128,FPS=60;
const f=createFrame(width,height),ground=backdrop('ground',256,128,106);
const DARK=hex('#101322'),LIGHT=hex('#dcdfe4');
let field;
export function setCoast(pixels){
  field=new Uint32Array(pixels);
  for(let i=0;i<field.length;i++)field[i]=mix(field[i],hex('#090d21'),.41);
}
function figure(f,t){
  const p=painterFor(f),d=t-whale.IMPACT,id=Math.floor(d*target.fps+.0001),[shake,tint]=target.track[id]||[0,1];
  const light=smooth(1.34,1.68,t)*(1-smooth(1.72,2.28,t));
  const px=184+shake,py=106;
  p.ellipse(px+1,py,13,2,hex('#1a2036'),.76);
  for(const [dx,dy,col] of target.samples){
    const x=px+dx,y=py+dy;
    const idx=y*width+x;
    f.light[idx]=0;
    f.color[idx]=mix(scale(col,tint),hex('#a7f5ee'),(.035+.19*light)*(1-clamp(dx/15)*.7))
  }
}
export function render(i,mode='sea',glow=true){
  let t=Math.max(0,Math.min(192,Math.round(i)))/FPS;
  clearFrame(f);
  const fx=createFx(whale,{x:184,y:106,seed:61});
  fx.update(t);
  fx.draw(f,'back');
  if(mode==='battle')figure(f,t);
  fx.draw(f,'front');
  if(mode==='sea')reflect(f,t);
  const bg=mode==='sea'?seascape(t):mode==='battle'?field:mode==='ground'?ground:mode==='light'?LIGHT:mode==='clear'?null:DARK;
  return composite(f,new Uint8ClampedArray(width*height*4),bg,glow?1:0);
}
