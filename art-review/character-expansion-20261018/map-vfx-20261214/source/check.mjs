import {padding} from './transition.mjs';
import {execFileSync as run} from 'node:child_process';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {jobs,tmp,frame,readImage} from './frames.mjs';
import {compose} from './composite.mjs';
const data=[],all=[...jobs,{key:'Starwhale-Battle',frames:192,seconds:3.2}];
let n=0;
for(const j of all){
 const file='media/'+j.key+'.mp4',s=JSON.parse(run('ffprobe',['-v','error','-show_streams','-of','json',file])).streams;
 const vid=s.find(v=>v.codec_type==='video'),aud=s.find(v=>v.codec_type==='audio');
 const count=j.frames+2*padding(j);assert.equal(+vid.nb_frames,count);assert.equal(vid.r_frame_rate,'60/1');assert.equal(+vid.duration,count/60);
 assert.equal(vid.width,j.width?j.width*8:1536);assert.equal(vid.height,j.height?j.height*4:768);
 assert.equal(aud.codec_name,'aac');assert.equal(+aud.sample_rate,48000);
 let buf=run('ffmpeg',['-v','error','-i',file,'-f','s16le','-ac','1','-ar','48000','pipe:1']);
 let peak=0;for(let i=0;i<buf.length;i+=2)peak=Math.max(peak,Math.abs(buf.readInt16LE(i)));
 assert(peak>450&&peak<32767);
 let rec={file,frames:count,seconds:count/60,skillSeconds:j.seconds,w:vid.width,h:vid.height,bytes:fs.statSync(file).size,peak:Math.round(20*Math.log10(peak/32768)*10)/10};
 if(j.width){
  const [x,y,w,h]=j.rect,plate=readImage(tmp+j.key+'-closed.png'),p=frame(j,'original',j.frames-1);
  for(let r=0;r<h;r++)assert(p.subarray(r*w*4,(r+1)*w*4).equals(plate.subarray(((r+y)*2556+x)*4,((r+y)*2556+x+w)*4)));
  const i=Math.ceil(60*j.targets[0].hit)+5,skin=frame(j,'plate',i),fx=compose(j,i);
  const colors=['d98f8c','e8aaa5','b2e6bc'].map(c=>parseInt(c,16));let check=0;
  for(let q=0;q<skin.length;q+=4)if(colors.includes(skin.readUIntBE(q,3))){assert.equal(fx.readUIntBE(q,3),skin.readUIntBE(q,3));check++}
  assert(check>0);n+=count;rec.textPixels=check;
 }
 console.log(file,count,rec.peak);
 data.push(rec)
}
const graphics=[];
for(const f of fs.readdirSync('media').filter(f=>f.endsWith('.webp'))){
 const file='media/'+f,bytes=fs.statSync(file).size,usage=f.endsWith('-banner.webp')?'标题区':f.endsWith('-fx.webp')?'招式选择':'固定战斗全景';
 const [w,h]=String(run('magick',['identify','-format','%w %h',file])).trim().split(' ').map(Number);
 graphics.push({file,usage,w,h,bytes});assert(bytes<(usage==='招式选择'?20000:200000))
}
assert.equal(JSON.parse(fs.readFileSync('qa/records.json')).errors.length,0);
console.log('MAP paired frames',n,'graphics',graphics.length);
fs.writeFileSync('qa/check.json',JSON.stringify({video:data,graphics,pairedFrames:n},null,2))
