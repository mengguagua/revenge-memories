// Run in the review directory after source/in-game.sh. Use the game viewport
// unchanged apart from nearest-neighbour presentation scale and a separate slate.
import fs from 'node:fs';
import {execFileSync as call} from 'node:child_process';
import assert from 'node:assert/strict';
const temp='/private/tmp/map-vfx-integration-1214/';
const read=name=>JSON.parse(fs.readFileSync(name));
const {records,errors}=read('qa/in-game.json');
const {jobs}=read('qa/records.json');
assert.deepEqual(errors,[]);
const order=[0,1,4,2,3,5,6,7,8], parts=[],sounds=[];
const assets='../../../actual/assets/';
const ff=(...a)=>call('ffmpeg',['-loglevel','error','-nostdin','-y',...a],{maxBuffer:5000000});
let count=0;
for (const i of order){
 const j=jobs[i], r=records.find(a=>a.case===j.key),p=temp+j.key;
 const id=String(parts.length+1).padStart(2,'0');
 assert.equal(fs.statSync(p+'.rgba').size,r.width*r.height*r.frames*4);
 assert.equal(r.width*5,r.height*8);
 const title=j.caster+'  ·  '+j.name+(j.key==='hunapu_bow'?'（持弓）':'');
 call('magick',['-size','960x64','xc:#111c29','-font','/System/Library/Fonts/STHeiti Medium.ttc','-pointsize','27','-fill','#eef6f5','-gravity','center','-annotate','+0+0',title,'-pointsize','18','-fill','#a9e4d7','-gravity','West','-annotate','+24+0','MAP    '+id+' / 09','-gravity','East','-annotate','+24+0',r.duration.toFixed(2)+' s','-depth','8',p+'-caption.png']);
 ff('-f','rawvideo','-pixel_format','rgba','-video_size',r.width+'x'+r.height,'-framerate','60','-i',p+'.rgba','-loop','1','-framerate','60','-i',p+'-caption.png','-filter_complex','[0:v]scale=960:600:flags=neighbor,setsar=1,format=rgb24[game];[1:v]format=rgb24[title];[title][game]vstack=inputs=2:shortest=1,scale=out_color_matrix=bt709,format=yuv420p[v]','-map','[v]','-frames:v',String(r.frames),'-c:v','libx264','-preset','fast','-crf','13','-tune','animation','-bf','0','-video_track_timescale','60000','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-an',p+'.mp4');
 parts.push('file '+p+'.mp4');
 // Godot capture runs with Dummy audio. Mix each game's real SFX files at
 // the measured 60 Hz event ticks, with no padding between adjacent moves.
 const inputs=[],layers=[],mix=[];
 for(const [n,{key,time}] of r.sounds.entries()){
  const cue=j.cues[n];
  const file=cue?(cue[1].startsWith('res://')?'../../../actual/'+cue[1].slice(6):assets+'profession-map-20261118/'+cue[1]):assets+'sfx/'+(key.startsWith('map_')?'map-20261029/rm_'+key+'.ogg':key==='hit'?'20261024/rm_sfx_03.ogg':'battle-fx/'+key+'.wav');
  const gain=cue?cue[2]:(key==='hit'?.34:.72);
  inputs.push('-i',file);
  layers.push('['+n+':a]aresample=48000,aformat=channel_layouts=stereo,volume='+gain+',adelay='+Math.round(time*48000)+'S:all=1[c'+n+']');
  mix.push('[c'+n+']');
 }
 layers.push(mix.join('')+'amix=inputs='+mix.length+':normalize=0,alimiter=limit=0.93:level=0:latency=1,apad,atrim=end_sample='+r.frames*800+',afade=t=out:st='+(r.duration-.065).toFixed(3)+':d=0.065[a]');
 const audio=ff(...inputs,'-filter_complex',layers.join(';'),'-map','[a]','-f','s16le','-ar','48000','-ac','2','pipe:1');
 assert.equal(audio.length,3200*r.frames);sounds.push(audio);count+=r.frames;
 console.log(title,r.frames);
}
fs.writeFileSync(temp+'sound.raw',Buffer.concat(sounds));
fs.writeFileSync(temp+'list.txt',parts.join('\n')+'\n');
ff('-f','concat','-safe','0','-i',temp+'list.txt','-f','s16le','-ar','48000','-ac','2','-i',temp+'sound.raw','-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','192k','-movflags','+faststart','-t',String(count/60),'media/MAP-InGame.mp4');
console.log(count+' frames');
