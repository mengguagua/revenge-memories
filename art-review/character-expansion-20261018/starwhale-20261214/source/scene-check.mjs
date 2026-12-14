import {createFrame,createFx,composite,hex,painterFor,clearFrame} from './core/index.js';
import * as m from './fx/tide/starwhale.js';
import {seascape,reflect} from './seascape.mjs';
import {encodePNG} from './png.mjs';
import fs from 'node:fs';
const times=process.argv.slice(2).map(Number);
if(!times.length)times.push(.19,.48,.62,.95,1.21,1.45,1.6,1.70,1.88,2.03,2.24,2.62);
const W=256,H=128,Z=2,cols=3,stride=W*Z+2,width=stride*cols,height=(H*Z+2)*Math.ceil(times.length/cols);
const out=Buffer.alloc(width*height*4);
for(const [i,t] of times.entries()){
 const f=createFrame(W,H),fx=createFx(m,{x:184,y:106});fx.update(t);fx.draw(f);reflect(f,t);
 const raw=composite(f,Buffer.alloc(W*H*4),seascape(t));
 for(let y=0;y<H*Z;y++) for(let x=0;x<W*Z;x++)out.writeUInt32LE(raw.readUInt32LE((Math.floor(y/Z)*W+Math.floor(x/Z))*4),((Math.floor(i/cols)*(H*Z+2)+y)*width+i%cols*stride+x)*4);
}
fs.writeFileSync('qa/scene.png',encodePNG(width,height,out));
