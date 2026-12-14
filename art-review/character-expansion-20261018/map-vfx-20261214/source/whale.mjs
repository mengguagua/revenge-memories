import {render,setCoast} from '../../starwhale-20261214/source/view.mjs';
import {soundtrack} from '../../starwhale-20261214/source/sound.mjs';
import {readFileSync,writeFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
const sea=readFileSync('../starwhale-20261214/qa/coast.rgba');
setCoast(new Uint32Array(sea.buffer,sea.byteOffset,sea.byteLength/4));
const [L,R]=soundtrack(),audio=Buffer.alloc(L.length*8);
for(let i=0;i<L.length;i++){audio.writeFloatLE(L[i],i*8);audio.writeFloatLE(R[i],i*8+4)}
const wav='/private/tmp/starwhale-battle-20261214.f32';
writeFileSync(wav,audio);
const frames=Array.from({length:192},(_,i)=>Buffer.from(render(i,'battle',true)));
execFileSync('/opt/homebrew/bin/ffmpeg',['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','256x128','-r','60','-i','pipe:0','-f','f32le','-ar','48000','-ac','2','-i',wav,'-vf','scale=1536:768:flags=neighbor:out_color_matrix=bt709','-pix_fmt','yuv420p','-c:v','libx264','-preset','slow','-crf','12','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','192k','-movflags','+faststart','media/Starwhale-Battle.mp4'],{input:Buffer.concat(frames)});
