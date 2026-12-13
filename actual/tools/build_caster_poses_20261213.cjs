// Rebuild the spellcaster poses from the retained transparent production sheets.
// NODE_PATH="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules" node actual/tools/build_caster_poses_20261213.cjs
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {inflateSync}=require('node:zlib'),{execFileSync}=require('node:child_process'),{PNG}=require('pngjs');
const root=path.resolve(__dirname,'..'), project=path.join(root,'../art-review/character-expansion-20261018');
const out=path.join(project,'poses-20261213'), src=path.join(out,'caster-source');
const assets=path.join(root,'assets/character-poses-20261213/caster');
const db=require('../data/animation_runtime/reviewed.json'),bin=fs.readFileSync(path.join(root,'data/animation_runtime/reviewed.bin'));
const palettes=require('../data/character_style_20261212.json');
const skill=require('../data/legacy/rules_full.json').items;
const manifest={replacements:{},tracks:{},notes:{},checked:['15_ally','15_enemy','16_ally','16_enemy','17_ally','17_enemy','18_ally','18_enemy','19_ally','19_enemy','3_enemy','5_enemy','11_enemy','21_enemy','cyclops','owl','prometheus','pseudo_titan','water_monkey'],extended:{}};
fs.mkdirSync(assets,{recursive:true});
const read=f=>PNG.sync.read(fs.readFileSync(f));
const channel=(p,x,y)=>(y*p.width+x)*4;
const blank=(width,height)=>new PNG({width,height});
const set=(p,x,y,c)=>p.data.writeUInt32BE(c,channel(p,x,y));
const get=(p,x,y)=>p.data.readUInt32BE(channel(p,x,y));
const color=c=>parseInt(c+'ff',16);
const paste=(p,s,x,y,w,h,u=x,v=y)=>PNG.bitblt(s,p,x,y,w,h,u,v);
const clone=p=>{const q=blank(p.width,p.height);paste(q,p,0,0,p.width,p.height);return q};
const source={};
const sheets={
  enemy:[[122,356],[532,356],[930,356],[1320,356],[1742,356],[118,773],[524,773],[924,773],[1306,773],[1736,773]],
  guard:[[491,648],[1159,648],[1838,648]]
};
const ramps={
  '17_enemy':'9b9eb4 172638 57577f d9d8c5 bac4d2 343c5d 8f7b8d',
  '19_enemy':'172638 a77d73 d7a481 353e60 26344d 55567d aaa4bf'
};
const groups={};
function actor(key){
  const d=db.metadata.battle[key], pathFrom=palettes[d.path]?.path||d.path;
  const file=path.join(root,pathFrom.slice(6)),original=read(file),[w,h]=d.frame_size,c=d.columns;
  const count=d.frames;
  const atlas=clone(original);
  assert.equal(original.width,w*c);
  assert.equal(original.height,Math.ceil(count/c)*h);
  const poses={};
  function draw(name,index,scale,baseX,baseY=255){
    const palette=ramps[key].split(' ').map(s=>[...Buffer.from(s,'hex'),color(s)]);
    const a=source[name]??=read(path.join(src,name+'.png')),q=blank(w,h),[cx,cy]=sheets[name][index];
    const cols={enemy:5,guard:3}[name],rows=sheets[name].length/cols;
    const x0=Math.round(index%cols*a.width/cols),x1=Math.round((index%cols+1)*a.width/cols);
    const y0=Math.round(Math.floor(index/cols)*a.height/rows),y1=Math.round((Math.floor(index/cols)+1)*a.height/rows);
    // Register the same feet on every pose. Coverage sampling keeps thin fingers and diagonal hems intact.
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
      const u=cx+(x-baseX)/scale,v=cy+(y-baseY)/scale;
      if(u<x0||u>=x1||v<y0||v>=y1)continue;
      let r=0,g=0,b=0,t=0;
      for(let j=-1;j<2;j++)for(let i=-1;i<2;i++){
        const px=Math.round(u+i/(scale*3)),py=Math.round(v+j/(scale*3));
        if(px<x0||px>=x1||py<y0||py>=y1)continue;
        const off=channel(a,px,py),alpha=a.data[off+3];
        r+=alpha*a.data[off];g+=alpha*a.data[off+1];b+=alpha*a.data[off+2];t+=alpha;
      }
      if(t<1200)continue;
      r/=t;g/=t;b/=t;
      let best,score=Infinity;
      for(const [R,G,B,value] of palette){
        const dist=2*(r-R)**2+3*(g-G)**2+2*(b-B)**2;
        if(dist<score){best=value;score=dist}
      }
      set(q,x,y,best);
    }
    return q;
  }
  function add(slot,p){
    assert(slot>=0&&slot<count);poses[slot]=p;paste(atlas,p,0,0,w,h,slot%c*w,Math.floor(slot/c)*h);
  }
  function getSlot(slot){const p=blank(w,h);paste(p,original,slot%c*w,Math.floor(slot/c)*h,w,h,0,0);return p}
  return groups[key]={key,poses,draw,add,getSlot,w,h,atlas,pathFrom};
}
// Reuse the cleric's existing gem and straight shaft. Its position follows the
// gripping palm on each frame, with the hand occluding the middle of the staff.
const cap=read(path.join(project,'professions/class-18-ally/battle/frames/frame-007.png'));
function rod(body,x,y,angle,enemy){
  const q=clone(body),s=Math.sin(angle*Math.PI/180),c=Math.cos(angle*Math.PI/180);
  for(let py=0;py<q.height;py++)for(let px=0;px<q.width;px++){
    let u=Math.round(c*(px-x)-s*(py-y)),v=Math.round(s*(px-x)+c*(py-y));
    if(v<-72||v>39||Math.abs(u)>6)continue;
    if(v>=-60&&(u<-3||u>2))continue;
    let code=get(cap,(v<-60?154:153)+u,v<-60?220+v:162+(v+60)%16);
    if(!(code&255))continue;
    if(get(body,px,py)&&(angle<0||v>=-7&&v<=7))continue;
    const l=.2126*(code>>>24)+.7152*((code>>16)&255)+.0722*((code>>8)&255);
    if(enemy)code=color(l<30?'172638':l<75?'343552':l<145?'4f4f7d':'978daf');
    set(q,px,py,code);
  }
  return q;
}
function mages(){
  // Only Thunder's release is missing the rod. Keep both original bare-hand
  // poses intact for spells that use the same frames without the rod.
  const a=actor('15_ally'),e=actor('15_enemy'),b=actor('19_enemy');
  a.add(99,rod(a.getSlot(2),128,131,12,false));
  e.add(99,rod(e.getSlot(5),72,161,14,true));
  // The old #4 had a horizontal cut through both shoulders and an arm exiting
  // the hood. Match its original overhead gesture to the existing waist and hem.
  const raised=b.draw('enemy',8,.49,92);
  const base=b.getSlot(0);
  paste(raised,base,0,220,320,36);
  b.add(4,raised);
}
function women(){
  const a=actor('16_ally'),e=actor('16_enemy');
  for(const g of [a,e]){
    const cast=g.getSlot(2),lift=g.getSlot(1);
    // Retain the actual hand, head, dress, and staff. The black locks that
    // flipped over the casting forearm now stay behind the head as it turns.
    const front=g===a?185:121;
    for(let x=g===a?135:63;x<front;x++){
      let hand=165;
      for(let y=148;y<161;y++){
        const c=get(cast,x,y);if(c&&c!==color('172638')){hand=y;break}
      }
      const border=Math.min(hand-2,(g===a?148:149)+Math.floor((x-(g===a?135:63))*.09));
      for(let y=131;y<border;y++){
        const contour=(g===a?180:116)+Math.max(0,140-y)+Math.max(0,y-145);
        if(x<contour)set(cast,x,y,0);
      }
    }
    for(let y=138;y<163;y++)for(let x=g===a?209:145;x<(g===a?265:170);x++){
      const u=g===a?x:145+Math.round((x-145)*2.07);
      const limit=g===a?265:165-Math.max(0,5-Math.abs(y-143))-Math.max(0,y-152);
      if(x<limit&&get(cast,x,y)===0&&get(lift,u,y)===color('172638'))set(cast,x,y,color('172638'));
    }
    g.add(2,cast);
  }
}
function skeleton(){
  // The windup is the only old cel with the blade in the opposite hand.
  const g=actor('17_enemy');
  g.add(5,g.draw('guard',1,.330,190));
}
mages();women();skeleton();

const inventory=[],ledger=[];
function getVariant(p){
  const [pos,len,raw]=db.variants[p],bytes=inflateSync(bin.subarray(pos,pos+len));
  assert.equal(bytes.length,raw);return JSON.parse(bytes);
}
// The original event stream stays authoritative. Only change which cel is displayed,
// never the number of ticks, FX, damage, attacker trajectory, or contact time.
function choreograph(k,j,p,v){
  const f=v.frames.map(r=>r.frame),length=f.length;
  const rows=[];
  function span(a,b,id,flip=null,dx=0,dy=0){
    assert(a>=0&&b<length&&b>=a&&(!rows.length||rows.at(-1)[1]<a),JSON.stringify([k,j,a,b,length,rows]));
    assert(id>=0&&id<db.metadata.battle[k].frames);
    rows.push([a,b,id,flip,dx,dy]);
  }
  if(k==='5_enemy'&&j.startsWith('innate-')){
    const open=f.indexOf(50),close=f.indexOf(18);
    // Start and finish on the folded-wing idle and separate wing opening from the jaw.
    span(0,4,16);span(open-5,open-1,18);
    span(close+4,close+8,17);span(close+9,length-1,16);
  }else if(k==='17_enemy'){
    // Keep the original low blade aligned with the lower sweep at 113–114.
    assert(f[96]===5&&f[97]===7&&f[113]===4);
    span(91,96,6);
  }else if((k==='15_ally'||k==='15_enemy')&&/_item_24(?:_|$)/.test(j)){
    const pose=k==='15_enemy'?5:2,release=f.indexOf(pose),rest=f.indexOf(0,release);
    assert(f.includes(100)&&f.includes(101)&&f[release-1]===102);
    assert(release<=v.contact_tick&&rest>v.contact_tick&&f.slice(release,rest).every(n=>n===pose));
    span(release,rest-1,99);
  }
  if(rows.length)manifest.tracks[p]=rows;
}
for(const key of manifest.checked){
  const d=db.metadata.battle[key];if(!d)continue;
  for(const [j,p] of Object.entries(d.reviewed_variants)){
    const v=getVariant(p),itm=j.match(/_item_(\d+)/);
    choreograph(key,j,p,v);
    ledger.push({key,program:p,item:itm?skill[Number(itm[1])].name_zh:j,ticks:v.frames.length,contact:v.contact_tick,changed:!!manifest.tracks[p]||!!groups[key]&&v.frames.some(f=>groups[key].poses[f.frame])});
  }
}
manifest.notes={
  '15_ally':'释放雷电时，转身后仍握住原来举起的法杖。其余法术沿用原动作。',
  '15_enemy':'释放雷电时，推掌的手仍握住法杖。其余法术沿用原动作。',
  '16_ally':'推掌时长发继续向后飘，露出施法的手臂。',
  '16_enemy':'推掌时长发留在脑后，露出施法的手臂。持杖的手保持原状。',
  '17_enemy':'修正蓄力时突然换手的问题，沿用原有抬刀姿势衔接到高位，落刀仍与刀光同步。',
  '19_enemy':'保留原来的站姿、推掌和袍摆，修补原高举帧肩膀横断、手臂穿过兜帽的问题。',
  '5_enemy':'沿用原来的收翼姿势，把张翼和张颚分开，结束时合翼回到待机。'
};
const reviewOnly={
 '18_ally':'撤回抬落杖过渡，保留原来袖口的青色内衬、手形和腰带。',
 '11_enemy':'保留原来的挥爪、隐入地面与现身过程。',
 '17_ally':'检查施法手势、宽袖、衣摆与动作回位，保留现有姿势。',
 '19_ally':'检查宝珠杖、握点与披风在各阶段的遮挡，保留现有姿势。',
 '18_enemy':'检查眼球、触须与悬浮姿势，未发现意外换向。',
 '3_enemy':'检查前爪、躯干与碎岩喷吐姿势，保留现有姿势。',
 '21_enemy':'检查翼喙、日冠和收翅过程，保留现有姿势。',
 'cyclops':'核对完好与受损形态的动作和部件遮挡。',
 'owl':'核对完好与受损形态的动作和部件遮挡。',
 'prometheus':'核对完好与受损形态的动作和部件遮挡。',
 'pseudo_titan':'核对完好与受损形态的动作和部件遮挡。',
 'water_monkey':'核对完好与受损形态的动作和部件遮挡。'
};
const optimizer=['/opt/homebrew/bin/oxipng','/usr/local/bin/oxipng','/usr/bin/oxipng'].find(f=>fs.existsSync(f));
for(const g of Object.values(groups)){
  const file=path.join(assets,g.key+'.png');
  fs.writeFileSync(file,PNG.sync.write(g.atlas));
  if(optimizer)execFileSync(optimizer,['-q','-o','2','--strip','safe',file]);
  manifest.replacements[g.pathFrom]='res://'+path.relative(root,file);
  const check=read(file);
  assert(check.data.equals(g.atlas.data));
  const size=fs.statSync(file).size;
  inventory.push({key:g.key,width:check.width,height:check.height,bytes:size,slots:Object.keys(g.poses).map(Number),purpose:manifest.notes[g.key],
    ...(size>=50000?{retained:'保持原图集单元尺寸、全部原有帧和透明边缘，已无损压缩。'}:{})});
}
// Source captures are archival inputs. Keep current checks with the manifest.
Object.assign(manifest,{inventory,reviewOnly,ledger});
fs.writeFileSync(path.join(out,'caster.json'),JSON.stringify(manifest,null,2));
console.log('Reviewed',manifest.checked.length,'Updated',inventory.map(x=>[x.key,x.bytes]),'Choreographed',Object.keys(manifest.tracks).length);
