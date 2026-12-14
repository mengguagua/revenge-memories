import {jobs,tmp,store} from './frames.mjs';
import {transitionPose} from './transition.mjs';
import {chantFrame} from './chant.mjs';
import {execFileSync} from 'node:child_process';
const W=800,H=360,buf=Buffer.alloc(W*H*4);
for(let k=0;k<2;k++)for(let n=0;n<20;n++){
 const j=jobs[2+k],i=n+8,f=i<24?transitionPose(j,i):chantFrame(j,[.11,.205,.28,.43][n-16]);
 const left=n%10*80,top=(2*k+Math.floor(n/10))*90;
 for(let y=0;y<90;y++)for(let x=0;x<80;x++)buf.writeUInt32LE(f.color[(y+12)*128+x+22]||(k?0xffbac4ce:0xff6d6051),4*((top+y)*W+left+x))
}
store(tmp+'arc/poses-eileen.png',W,H,buf);
execFileSync('magick',[tmp+'arc/poses-eileen.png','-sample','180%',tmp+'arc/poses-zoom.png'])
