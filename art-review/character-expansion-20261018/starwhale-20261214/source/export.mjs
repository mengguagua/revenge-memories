import fs from 'node:fs';
import {spawnSync} from 'node:child_process';
import {render,setCoast} from './view.mjs';
import {soundtrack} from './sound.mjs';
import {encodePNG} from './png.mjs';
const file=fs.readFileSync('qa/coast.rgba');
setCoast(new Uint32Array(file.buffer,file.byteOffset,file.length/4));
const [l,r]=soundtrack(),mix=Buffer.alloc(l.length*8);
for(let i=0;i<l.length;i++){mix.writeFloatLE(l[i],8*i);mix.writeFloatLE(r[i],8*i+4)}
fs.writeFileSync('/private/tmp/starwhale-sound-20261214.f32',mix);
const pages=['sea','battle','ground','light','clear'];let poster;
for(const mode of pages){
 const keys=[12,32,47,65,77,90,99,102,111,124,136,157];let frames=[];
 for(let i=0;i<192;i++){
   if(mode!=='sea'&&!keys.includes(i))continue;
   const px=render(i,mode,true),data=Buffer.from(px);
   if(i===65&&mode==='sea')poster=encodePNG(256,128,px);
   if(keys.includes(i))fs.writeFileSync('qa/'+mode+'-'+i+'.png',encodePNG(256,128,px));
   if(mode==='sea')frames.push(data)
 }
 if(mode==='sea'){
  const result=spawnSync('/opt/homebrew/bin/ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pixel_format','rgba','-video_size','256x128','-framerate','60','-i','pipe:0','-f','f32le','-ar','48000','-ac','2','-i','/private/tmp/starwhale-sound-20261214.f32','-vf','scale=1280:640:flags=neighbor:out_color_matrix=bt709','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-pix_fmt','yuv420p','-c:v','libx264','-crf','13','-preset','medium','-movflags','+faststart','-c:a','aac','-b:a','192k','media/Starwhale.mp4'],{input:Buffer.concat(frames)});
  if(result.status!==0)throw new Error(String(result.stderr))
 }
}
fs.writeFileSync('media/poster.png',poster);
