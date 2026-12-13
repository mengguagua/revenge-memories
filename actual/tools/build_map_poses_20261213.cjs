// Build the tactical sprite revisions from the previous runtime manifest, and
// the approved palette registrations. Original atlases are read-only.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs');
const assert=require('node:assert/strict'),crypto=require('node:crypto');
const {execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..');
const old=path.resolve(root,'../art-review/character-expansion-20261018/continuity-20261212');
const out=path.resolve(old,'../poses-20261213');
const prefix='res://assets/character-poses-20261213/map/';
const dest=p=>path.join(root,p.slice(6)),file=a=>path.resolve(old,a.q||a.p);
const read=p=>PNG.sync.read(fs.readFileSync(p)),hash=b=>crypto.createHash('sha256').update(b).digest('hex');
const profiles=JSON.parse(fs.readFileSync(path.join(old,'review.js'),'utf8').replace(/^window.motionReview=/,'').trim().replace(/;$/,'')).profiles;
fs.mkdirSync(dest(prefix),{recursive:true});
const report={replacements:{},notes:{},checked:Object.keys(profiles),checkedStates:[],inventory:[],audit:[]};
const pix=(im,x,y)=> x<0||y<0||x>=im.width||y>=im.height?0:im.data.readUInt32BE(4*(x+y*im.width));
const put=(im,x,y,c)=>{assert.ok(x>=0&&y>=0&&x<im.width&&y<im.height);im.data.writeUInt32BE(c,4*(x+y*im.width))};
const blank=(width=128,height=96)=>new PNG({width,height});
function frame(a,f,im=read(file(a))){
 const dst=blank(a.w,a.h);
 PNG.bitblt(im,dst,(f%a.c)*a.w,Math.floor(f/a.c)*a.h,a.w,a.h,0,0);return dst;
}
function remap(a,cb){
 const im=blank(a.width,a.height);
 for(let y=0;y<a.height;y++)for(let x=0;x<a.width;x++)put(im,x,y,cb(x,y,pix(a,x,y)));
 return im;
}
function mask(a,cb){return remap(a,(x,y,c)=>cb(x,y)?c:0)}
function flip(a,axis=a.width-1){return remap(a,(x,y)=>pix(a,axis-x,y))}
function place(a,layer,dx=0,dy=0){return remap(a,(x,y,c)=>pix(layer,x-dx,y-dy)||c)}
function nearest(a,w,h){return remap(blank(w,h),(x,y)=>pix(a,Math.floor((x+.5)*a.width/w),Math.floor((y+.5)*a.height/h)))}
function sword(F) {
 // In back view the left hand must keep holding the whole shield during
 // the second step. The former frame lost the bottom part of the shield.
 F[1]=remap(F[1],(x,y,c)=>x<=54&&y<76?pix(F[0],x,y):c);
}
function sniper(F) {
 // Restore only the missing upper tip from the other right-facing pose.
 // The second step carries the hand two pixels left. Preserve the exact
 // head, tunic, leg, lower bow and front-facing frames of the source.
 F[3]=remap(F[3],(x,y,c)=>x>=76&&y<54?pix(F[2],x+2,y-1):c);
}
function soldier(F) {
 // Fix the near hand and the shaft together, with the other fist free.
 // The back-view fist is already drawn closed. It replaces the stray
 // second shaft while leaving the sleeve and the arm swing in the next step.
 const fist=mask(flip(F[0],129),(x,y)=>x>=76&&x<=85&&y>=54&&y<=64);
 const base=remap(F[5],(x,y,c)=>x>=80&&y<=64?0:c);
 F[5]=place(remap(base,(x,y,c)=>x<=51?pix(F[4],x,y):c),fist,0,0);
}
function airborne(F) {
 // Each legacy shadow consists exclusively of 4x4 blocks in the final
 // three logical rows. Verify that boundary before replacing the shadow.
 const piece=read(file({p:profiles['6_ally'].states.intact.walk.shadow[0]}));
 const shadow=nearest(piece,52,8);
 for(let n=0;n<8;n++){
  const original=F[n];
  assert.equal(original.height,96);
  for(let y=84;y<96;y++)for(let x=0;x<original.width;x++){
   const c=pix(original,x,y);
   assert(c===0||c===0x172638ff);
   assert.equal(c,pix(original,x-x%4,y-y%4),'non-shadow details in ground layer');
  }
  F[n]=remap(original,(x,y,c)=>y<84?c:pix(shadow,x-38,y-88)?0x1726389c:0);
  const end=84*original.width*4;
  assert(F[n].data.subarray(0,end).equals(original.data.subarray(0,end)));
 }
}
function healer(F){
 // Reuse the complete staff foot behind the second trailing robe. The old
 // passing pose moved only the part of the handle under the cuff.
 F[1]=remap(F[1],(x,y,c)=>x>=78&&y>=76?x>=80?pix(F[0],x,y):0:c);
 F[2]=remap(F[2],(x,y,c)=>x===86&&(y>=48&&y<58||y>=65&&y<94)?pix(F[2],83,y):c);
 F[3]=remap(F[3],(x,y,c)=>x>=82?pix(F[2],x,y):c);
}
function eye(F,info){
 const idle=info.idle;
 for(let i=0;i<2;i++){
  const front=frame(idle,i+1);
  F[4+i]=place(blank(),front,16,21);
 }
}
function dawn(F){
 // Keep the original crossed arm pose in both lateral views. Only reflect
 // the rear cels to match the shield hand established by the front cels.
 for(let i of [0,1])F[i]=flip(F[i]);
}
// Retain the original two-phase direction cycles, including repeated cels.
// Existing art only. No generation masters or reconstructed legs are needed.
const allowed={
 '18_ally':[1,2,3],'18_enemy':[4,5],'23_ally':[0,1],
 '6_ally':[5],'6_enemy':[5],'9_ally':[1],'9_enemy':[1],
 '13_ally':[3],'13_enemy':[3],
 '3_ally':[0,1,2,3,4,5,6,7],'5_ally':[0,1,2,3,4,5,6,7]
};
function apply(key,F,info){
 if(!allowed[key])return;
 switch(key){
  case '9_ally':case '9_enemy':sword(F);return '向上换步时，补齐背面盾牌缺失的下半截。';
  case '13_ally':case '13_enemy':sniper(F);return '向右收步时，补齐突然消失的弓梢。';
  case '6_ally':case '6_enemy':soldier(F);return '向下换步时，去掉空手上方多出的短杆，保持握持位置一致。';
  case '3_ally':case '5_ally':airborne(F);return '仅统一脚下投影，消除随换步闪动的零散色块。';
  case '18_ally':healer(F);return '向上换步时对齐袖口下方的杖身，向右时补全杖身轮廓。';
  case '18_enemy':eye(F,info);return '向下移动时复用正面眼球，避免连续两帧在左右侧面之间翻转。';
  case '23_ally':dawn(F);return '只调整向上行走的背面两帧，使盾牌和剑与正面保持同一只手。';
 }
}
function delta(a,b){
 let diff=0,area=0,hem=0,legs=0;
 for(let i=0;i<a.data.length;i+=4){
  if(!a.data[i+3]&&!b.data[i+3])continue;
  let lower=i/4/a.width>=a.height*.7;
  area++;if(lower)legs++;
  if(a.data.readUInt32BE(i)!==b.data.readUInt32BE(i)){diff++;if(lower)hem++}
 }
 return {changed:diff,covered:area,lowerChanged:hem,lowerCovered:legs};
}
function bodyPieces(im){
 // Count isolated pieces in the opaque silhouette, ignoring the separate
 // translucent contact shadow. Eight-way contacts are valid pixel joins.
 const w=im.width, h=im.height, pixels=new Set();
 for(let y=0;y<h;y++)for(let x=0;x<w;x++)if((pix(im,x,y)&255)>=180)pixels.add(x+w*y);
 const areas=[];
 while(pixels.size){
  const stack=[pixels.values().next().value];pixels.delete(stack[0]);
  for(let i=0;i<stack.length;i++){
   const p=stack[i],x=p%w;
   for(let dx=-1;dx<=1;dx++)for(let dy=-1;dy<=1;dy++){
    const q=p+dx+w*dy;
    if(x+dx>=0&&x+dx<w&&pixels.delete(q))stack.push(q);
   }
  }
  areas.push(stack.length);
 }
 return areas.sort((a,b)=>b-a);
}
function audit(key,state,info){
 const a=info.walk,p=file(a),im=read(p), poses=Array.from({length:a.f},(_,i)=>frame(a,i,im));
 const F=poses.slice(), note=apply(key,F,info), srcPath='res://'+path.relative(root,p);
 let record={key,state,source:srcPath,sha256:hash(im.data),directions:{},slots:[]};
 for(let [dir,cycle] of Object.entries(a.cycles)){
  const pairs=cycle.frames.map((n,i)=>[n,cycle.frames[(i+1)%cycle.frames.length]]);
  record.directions[dir]=pairs.map(([u,v])=>({pair:[u,v],before:delta(poses[u],poses[v]),after:delta(F[u],F[v])}));
  for(const step of record.directions[dir])if(step.before.changed)assert(step.after.changed,key+' '+dir+' new repeated frame');
 }
 const used=new Set(Object.values(a.cycles).flatMap(c=>c.frames));
 record.usedSlots=[...used].sort((a,b)=>a-b);
 report.checkedStates.push(key+':'+state); report.audit.push(record);
 if(!note)return;
 let next=blank(im.width,im.height);
 record.opaquePieces={};
 for(let i=0;i<F.length;i++){
  PNG.bitblt(F[i],next,0,0,a.w,a.h,(i%a.c)*a.w,Math.floor(i/a.c)*a.h);
  if(!F[i].data.equals(poses[i].data)){
    assert(used.has(i),key+' unused frame '+i);
    record.slots.push(i);
    const before=bodyPieces(poses[i]),after=bodyPieces(F[i]);
    record.opaquePieces[i]={before,after};
    // The flying source has deliberately separate elements above the
    // shadow. Those rows are verified byte-for-byte in airborne().
    if(key==='3_ally'||key==='5_ally')assert(after.length<=before.length,key+' new disconnected pose '+i);
    else assert.equal(after.length,1,key+' disconnected pose '+i);
    for(let y=0;y<a.h;y++)assert(!(pix(F[i],0,y)||pix(F[i],a.w-1,y)), key+' frame edge '+i);
  }
 }
 assert.deepEqual(record.slots,allowed[key],key+' unexpected edits');
 const pathOut=prefix+key+'-walk.png',pNext=dest(pathOut);
 fs.writeFileSync(pNext,PNG.sync.write(next,{deflateLevel:9}));
 execFileSync('oxipng',['-o','2','--strip','safe','--quiet',pNext]);
 assert(read(pNext).data.equals(next.data),key+' pixels');
 report.replacements[srcPath]=pathOut;report.notes[key]=note;
 report.inventory.push({key,state,purpose:'tactical-walk',width:next.width,height:next.height,path:pathOut,bytes:fs.statSync(pNext).size,sha256:hash(next.data),slots:record.slots});
}
for(let [key,p] of Object.entries(profiles))for(let [state,info] of Object.entries(p.states))audit(key,state,info);
assert.deepEqual(Object.keys(report.notes).sort(),Object.keys(allowed).sort());
report.comparisons=[];
report.summary={
 profiles:report.checked.length,states:report.checkedStates.length,
 directions:report.audit.flatMap(a=>Object.keys(a.directions)).length,
 sourceSlots:report.audit.reduce((s,a)=>s+a.usedSlots.length,0),
 changedAtlases:report.inventory.length,changedSlots:report.inventory.reduce((s,a)=>s+a.slots.length,0)
};
fs.writeFileSync(path.join(out,'map.json'),JSON.stringify(report,null,2)+'\n');
console.log(report.summary);
