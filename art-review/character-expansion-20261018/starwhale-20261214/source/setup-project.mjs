import {readFileSync,writeFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {encodePNG} from './png.mjs';
const base='../../../actual/';
const data=JSON.parse(readFileSync(base+'data/reviewed_animations.json'));
const actor=data.battle['6_enemy'],i=actor.sequences.idle[0], [w,h]=actor.frame_size,track=data.variants[actor.reviewed_reactions.hit];
const load=(path,args)=>execFileSync('/opt/homebrew/bin/magick',[path,...args,'-depth','8','rgba:-']);
const coast=load(base+'assets/critical-cinema/backgrounds/coast.png',['-sample','256x144','-crop','256x128+0+8','+repage']);
const fighter=load(base+actor.path.slice(6),['-crop',w+'x'+h+'+'+(i%actor.columns*w)+'+'+(Math.floor(i/actor.columns)*h),'+repage','-sample','80x64']);
const samples=[];
for(let y=0;y<64;y++)for(let x=0;x<80;x++){
  const c=fighter.readUInt32LE((y*80+x)*4);
  if(c>>>24>120)samples.push([x-40,y-64,c]);
}
const left=Math.min(...samples.map(p=>p[0])),right=Math.max(...samples.map(p=>p[0]));
const info={samples,track:track.frames.map(f=>[f.shake||0,f.tint??1]),fps:track.native_fps};
writeFileSync('source/target.mjs','// Class 6 at its reviewed native 4:1 density. Frame '+i+' and the existing contact offsets.\nexport const target='+JSON.stringify(info)+';\n');
writeFileSync('media/coast.png',encodePNG(256,128,coast));
writeFileSync('qa/coast.rgba',coast);
writeFileSync('qa/mapping.json',JSON.stringify({name:'星鲸破潮',type:'独立创作的水系召唤演出，未关联角色技能或数值',stage:[256,128],anchor:[184,106],fps:60,seed:61,duration:3.2,events:[{t:0,pose:'聚星'},{t:.40,pose:'破水'},{t:1.14,pose:'展鳍'},{t:1.47,pose:'转身俯冲'},{t:1.70,pose:'一次入水撞击'},{t:2.08,pose:'浪冠翻卷'},{t:3.2,pose:'透明结束'}],battleComparison:{background:'actual/assets/critical-cinema/backgrounds/coast.png',use:'fixed 256×128 combat backdrop, uniform downsample to 256×144 then equal 8px bleed removed on top/bottom',actor:actor.path,role:'enemy class 6 as a size reference only',idle:i,atlasDensity:4,hit:actor.reviewed_reactions.hit,damageEvents:0,visualContact:1.70,bounds:[left,right]}},null,2))
