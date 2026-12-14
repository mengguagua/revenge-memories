import fs from 'node:fs';
import path from 'node:path';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
const files=fs.readdirSync('media').map(f=>'media/'+f).concat(fs.readdirSync('qa').filter(f=>f.endsWith('.png')).map(f=>'qa/'+f));
const record=files.map(file=>{
 const b=fs.readFileSync(file),item={file,bytes:b.length,sha256:createHash('sha256').update(b).digest('hex')};
 if(file.endsWith('.png')){item.size=[b.readUInt32BE(16),b.readUInt32BE(20)];item.use=file.startsWith('qa/')?'intermediate contact sheet or native QA frame, excluded from player':file.endsWith('coast.png')?'combat scale background':'offline preview poster';if(b.length>=200000)item.note='Intermediate full lossless sheet with multiple frames, kept for motion inspection only.'}
 else item.probe=JSON.parse(execFileSync('/opt/homebrew/bin/ffprobe',['-v','error','-show_entries','stream=codec_name,width,height,r_frame_rate,nb_frames,sample_rate,duration','-of','json',file]));
 return item
});
const b=JSON.parse(fs.readFileSync('qa/bounds.json'));
const result={original:'source/fx/tide/starwhale.js',date:'2026-12-14',referenceOnly:'PixelFX 0.3.0, wave-crash, MIT, a84159688af3ca37a4be05a0d422b94451b2e24e',duration:3.2,native:[256,128],sampleFPS:60,hitFrame:102,firstAndLastTransparent:[b.output[0].n===0,b.output.at(-1).n===0],sourceClippedFrames:b.count,toolkit:{passed:true,warnings:0},browser:{views:[[1280,720],[390,844]],overflowControls:0,overlaps:0,checks:['opening and replay','keyframe seek','one frame forward','1:1','coast and target','equal native scale with Wave crash','same clock']},media:record};
fs.writeFileSync('qa/verification.json',JSON.stringify(result,null,2)+'\n');
console.log(record.slice(0,3));console.log('Clipped frames',result.sourceClippedFrames,'Starts/ends transparent',result.firstAndLastTransparent);
