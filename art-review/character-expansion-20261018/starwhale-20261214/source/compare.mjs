// Reference only. Neither Starwhale nor its stage imports code from this effect.
import {createFrame,createFx,clearFrame,composite,backdrop} from './core/index.js';
import * as wave from './fx/water/wave-crash.js';
const frames=[],fx=createFx(wave,{x:128,y:106}),f=createFrame(256,128),bg=backdrop('ground',256,128,106);
export function refFrame(n){
  while(frames.length<=n){
    if(frames.length)fx.update(1/60);
    fx.draw(clearFrame(f));frames.push(composite(f,new Uint8ClampedArray(256*128*4),bg));
  }
  return frames[n];
}
