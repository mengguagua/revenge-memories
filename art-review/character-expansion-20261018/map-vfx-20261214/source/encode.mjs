import {bookend,padding} from './transition.mjs';
import {shadeOf} from './grade.mjs';
import {jobs,frame,store,tmp} from './frames.mjs';
import {compose,sample} from './composite.mjs';
import {spawn,execFileSync} from 'node:child_process';
import {once} from 'node:events';
import fs from 'node:fs';
import assert from 'node:assert/strict';
const assets='../../../actual/assets/';
function soundtrack(j){
 const cues=j.cues.length?j.cues.map(([time,name,gain])=>[time,name.startsWith('res://')?'../../../actual/'+name.slice(6):assets+'profession-map-20261118/'+name,gain]):
 j.audit.sounds.map(({key,time})=>[time,assets+'sfx/'+(key.startsWith('map_')?'map-20261029/rm_'+key+'.ogg':key==='hit'?'20261024/rm_sfx_03.ogg':'battle-fx/'+key+'.wav'),key==='hit'?.34:.72]);
 let inputs=[],chains=[],mix='';
 for(let i=0;i<cues.length;i++){
  const [time,name,gain]=cues[i];assert(fs.existsSync(name),name);inputs.push('-i',name);
  chains.push('['+(i+1)+':a]aresample=48000,aformat=channel_layouts=stereo,volume='+gain+',adelay='+Math.round((time+padding(j)/60)*48000)+'S:all=1[c'+i+']');mix+='[c'+i+']'
 }
 chains.push(mix+'amix=inputs='+cues.length+':normalize=0,alimiter=limit=0.93:level=0:latency=1,apad,atrim=0:'+(j.seconds+padding(j)/30)+',afade=t=out:st='+(j.seconds+padding(j)/60-.065).toFixed(3)+':d=0.065[a]');
 return [...inputs,'-filter_complex',chains.join(';'),'-map','0:v','-map','[a]']
}
async function film(j){
 const w=j.width*4,h=j.height*4,k=j.key,fn='media/'+k+'.mp4';
 const ff=spawn('/opt/homebrew/bin/ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-video_size',2*w+'x'+h,'-framerate','60','-i','pipe:0',...soundtrack(j),'-vf','scale=out_color_matrix=bt709','-pix_fmt','yuv420p','-c:v','libx264','-preset','fast','-crf','12','-tune','animation','-g','12','-bf','0','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','160k','-ar','48000','-movflags','+faststart',fn+'.working.mp4'],{stdio:['pipe','ignore','inherit']});
 const done=once(ff,'close');
 const pad=padding(j);
 for(let i=-pad;i<j.frames+pad;i++){
  const [a,b]=(i<0||i>=j.frames)?bookend(j,i):[frame(j,'original',i),compose(j,i)];
  const out=Buffer.allocUnsafe(a.length*2),row=w*4;
  // The padded demo must begin and finish with the exact in-game armed pose.
  if(i===-pad||i===j.frames+pad-1){
    assert(b.equals(frame(j,'plate',i<1?0:j.frames-1)));
  }
  if(pad&&(i===0||i===j.frames-1)){
    assert(b.equals(bookend(j,i===0?-1:j.frames)[1]));
  }
  for(let y=0;y<h;y++){a.copy(out,2*y*row,y*row,(y+1)*row);b.copy(out,(2*y+1)*row,y*row,(y+1)*row)}
  if(!ff.stdin.write(out))await once(ff.stdin,'drain')
 }
 ff.stdin.end();const [code]=await done;assert.equal(code,0);
 fs.renameSync(fn+'.working.mp4',fn);
 console.log(k,j.frames+2*pad,fs.statSync(fn).size)
}
const wall=JSON.parse(fs.readFileSync('qa/surround.json')).jobs;
const webp=(src,name)=>execFileSync('cwebp',['-quiet','-lossless','-m','5',src,'-o','media/'+name+'.webp']);
const files=process.argv.slice(2),data=[];
for(let j of jobs){
 let k=j.key;
 let {name,stage,map,actor,caster,seconds,frames,release,rect,screen,status}=j;
 const banner=['bastion','cross_rain'].includes(k)?.4:['saint','healer'].includes(k)?0:.52;
 const view=wall.find(a=>a.key===k).viewRect;
 const still=k==='hunapu_bow'?'hunapu_advanced':k;
 data.push({key:k,lead:padding(j),from:j.from,shade:shadeOf(j),name,stage,map,actor,caster,seconds,frames,release,rect,screen,status,banner,view,still,peak:sample[k],hit:Math.min(...j.targets.map(h=>h.hit))});
 if(!files.length||files.includes(k)){
   if(still===k&&!fs.existsSync('media/'+k+'.webp'))webp(tmp+k+'-closed.png',k);
   
   await film(j)
 }
}
fs.writeFileSync('source/records.js','window.MAPS='+JSON.stringify(data,null,1)+';\n');
await import('./headers.mjs')
