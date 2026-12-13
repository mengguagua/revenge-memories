// Build the tactical sprite revisions from the previous runtime manifest, and
// the approved palette registrations. Original atlases are read-only.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs');
const assert=require('node:assert/strict'),crypto=require('node:crypto');
const {execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..');
const old=path.resolve(root,'../art-review/character-expansion-20261018/continuity-20261212');
const out=path.resolve(old,'../poses-20261213'),src=path.join(out,'map-source');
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
const ink=0x172638ff, ivory=0xe4e1c8ff, blue=0x3976b5ff, skin=0xdda77dff, mint=0x78a99bff;
const navy=0x4f4f7dff, lilac=0xbbc1d6ff;
function identify(c,palette){
 if((c&255)<150)return 0;
 let best=Infinity,result=0;
 for(let col of palette){
  const diff=[8,16,24].reduce((s,n)=>s+(((c>>>n)&255)-((col>>>n)&255))**2,0);
  if(diff<best){best=diff;result=col}
 }return result;
}
// Each master is an original transparent ImageGen sheet kept in map-source.
// Register only the specific body layers needed at native 4x tactical density.
const master=name=>read(path.join(src,name+'-master.png'));
const saint=master('saint'),mage=master('mage'),swordsman=master('swordsman'),hunter=master('hunter'),swordmaster=master('swordmaster');
function priest(F) {
 const palette=[ink,blue,ivory,mint];
 for(let n of [0,1,2,3]){
  const base=F[n], waist=n<2?61:59;
  let cloth=remap(base,(x,y)=>{
    if(y<68)return 0;
    const sx=Math.round([238,750,1260,1772][n]+(x-waist)*4);
    return identify(pix(saint,sx,373-4*(93-y)),palette);
  });
  // Rear view alternates the planted heel. Retain the asymmetric hood and
  // sleeves exactly, moving only the robe and boots under the sash.
  if(n===1)cloth=remap(cloth,(x,y,c)=>y>=85?pix(cloth,120-x,y):c);
  F[n]=remap(base,(x,y,c)=>y<68?c:pix(cloth,x,y));
 }
 F[6]=flip(F[2]); F[7]=flip(F[3]);
}
function redRobe(F) {
 const dye=c=>{
   if((c&255)<150)return 0;
   const r=c>>>24,g=(c>>>16)&255;
   return r<58?ink:r<107?0x532d42ff:r<165?0x9e4247ff:g>=140?0xbd9d68ff:skin;
 };
 for(let f=0;f<6;f++){
  F[f]=remap(F[f],(x,y,c)=>{
    if(y<77)return c;
    const sx=(f%4)*512+256+(x-64)*4,sy=(f>=4?384:0)+2+4*y;
    return dye(pix(mage,sx,sy));
  });
 }
 F[6]=flip(F[2],128);F[7]=flip(F[3],128);
}
function sword(F,enemy) {
 // In profile the white sword and hand cross IN FRONT of the shield.
 const colors=[ink,skin,ivory,blue];
 for(let i=0;i<2;i++){
  F[i+2]=remap(F[2],(x,y)=>{
   if(x<36||x>91)return 0;
   const upper=y<71, sx=502+(!upper&&i?665:0)+(x-60)*9.35;
   let c=identify(pix(swordsman,Math.round(sx),Math.round(185+(y-32)*9.8)),colors);
   if(enemy)c=c===blue?navy:c===ivory?lilac:c;
   return c;
  });
 }
 // In back view the left hand must keep holding the whole shield during
 // the second step. The former frame lost the bottom part of the shield.
 F[1]=remap(F[1],(x,y,c)=>x<=54&&y<76?pix(F[0],x,y):c);
}
function sniper(F) {
 // Use the original arm, longbow, hair and quiver from the extended stride
 // again in the passing step. The old slot 3 cut off the upper bow limb.
 F[3]=remap(F[3],(x,y,c)=>{
  if(y<=68)return pix(F[2],x,y);
  if(x<73||y>=90)return c;
  if(x<76||x===76&&y>=83)return 0;
  return pix(F[6],x+1,y-1);
 });
 // Register the front-facing body against the 60 px lateral view.
 for(let i of [4,5]){
  const a=F[i];F[i]=remap(a,(x,y)=>pix(a,Math.round(64+(x-64)*.81),Math.round(93+(y-93)*.89)));
 }
}
function guard(F) {
 // A lifted foot was missing behind the blue waist flap in the passing pose.
 const rear=mask(F[2],(x,y)=>y>=79&&x<=(y<84?54:52)&&x>=37);
 const under=place(blank(),rear,5,-5);
 F[3]=place(under,F[3]);F[7]=flip(F[3]);
}
function soldier(F) {
 // Fix the near hand and the shaft together, with the other fist free.
 // The back-view fist is already drawn closed. It replaces the stray
 // second shaft while leaving the sleeve and the arm swing in the next step.
 const fist=mask(flip(F[0],129),(x,y)=>x>=76&&x<=85&&y>=54&&y<=64);
 const base=remap(F[5],(x,y,c)=>x>=80&&y<=64?0:c);
 F[5]=place(remap(base,(x,y,c)=>x<=51?pix(F[4],x,y):c),fist,0,0);
}
function airborne(F,falcon) {
 // The old isolated chunks were an embedded low-resolution ground shadow.
 // Use the exact continuous campaign shadow mask, registered to the tile
 // centre, with a gap below the longest extended hoof.
 const piece=read(file({p:profiles['6_ally'].states.intact.walk.shadow[0]}));
 const shadow=nearest(piece,52,8);
 for(let n=0;n<8;n++){
  F[n]=remap(F[n],(x,y,c)=>y<84?c:pix(shadow,x-38,y-88)?0x1726389c:0);
 }
 if(!falcon){
  // Around the raised wings keep the entire shaft visible, occluded only
  // behind the hand. The detached end past the nose used to float in air.
  F[4]=remap(F[4],(x,y,c)=>x>=49&&x<=51&&((y>=6&&y<=22)||(y>=29&&y<=68))?pix(F[4],x,11):c);
  for(let i of [2,3]){
   const x0=i===2?88:87, y0=i===2?34:32;
   const layer=mask(F[i],(x,y)=>x>=x0+y-y0-1&&x<=x0+y-y0+1&&y>=y0&&y<y0+4);
   F[i]=place(place(F[i],layer,-3,-3),layer,-6,-6);
   F[i+4]=flip(F[i]);
  }
 }else{
  for(let [f,x0,y0,y1] of [[0,84,32,65],[1,82,30,63],[4,47,38,67],[5,47,37,66]]){
   const rod=F[f];
   F[f]=remap(rod,(x,y,c)=>y>=y0&&y<=y1&&Math.abs(x-x0)<=1?pix(rod,x===x0?x0:x0-1,y1-1):c);
  }
 }
}
function healer(F){
 // Reuse the complete staff foot behind the second trailing robe. The old
 // passing pose moved only the part of the handle under the cuff.
 F[1]=remap(F[1],(x,y,c)=>x>=78&&y>=76?x>=80?pix(F[0],x,y):0:c);
 F[2]=remap(F[2],(x,y,c)=>x===86&&(y>=48&&y<58||y>=65&&y<94)?pix(F[2],83,y):c);
 F[3]=remap(F[3],(x,y,c)=>x>=82?pix(F[2],x,y):c);
}
function archer(F){
 // Recover the two separate boots under the bow. The passing stance used
 // to have a single uninterrupted navy rectangle for both feet.
 const boot=mask(F[0],(x,y)=>x>=48&&x<64&&y>=82);
 const right=place(blank(),boot,25,0),left=place(blank(),boot,8,-4);
 F[2]=remap(F[2],(x,y,c)=>{
  if(y<86||x<56||x>=82&&y<=90)return c;
  return pix(right,x,y)||pix(left,x,y);
 });
 F[6]=flip(F[2]);
}
function hero(F){
 // The lifted leg disappeared and the supporting leg floated by four
 // source pixels. Reuse the other complete frontal leg phase mirrored
 // below the tunic only. Keep the raised arm and shield in place.
 F[5]=remap(F[5],(x,y,c)=>y>=79?pix(F[4],122-x,y):c);
 for(let i=2;i<=3;i++){
  F[i]=remap(F[i],(x,y,c)=>{
   if(y>=77)return c;
   if(x>=95)return 0;
   const sx=Math.round(520+((x-63)*8.6));
   return identify(pix(hunter,sx,Math.round(156+(y-31)*9.7)),[ink,skin,blue,ivory]);
  });
 }
}
function eye(F,info){
 const idle=info.idle;
 for(let i=0;i<2;i++){
  const front=frame(idle,i+1);
  F[4+i]=place(blank(),front,16,21);
 }
 F[1]=remap(F[1],(x,y,c)=>y>=75?pix(F[0],125-x,y):c);
}
function dawn(F){
 // The front and rear used to present the same sword and shield sides.
 // Reflect the back view without changing the two-phase stride order.
 for(let i of [0,1])F[i]=flip(F[i]);
 // This is a chest-forward side step. Handedness follows the chest,
 // independent of gaze. Keep the eyes and hair looking into the turn.
 for(let i of [2,3]){
  const torso=F[9-i];
  F[i]=remap(F[i],(x,y,c)=>{
    if(y>=71)return c;
    const underlying=pix(y<65?F[7]:torso,x,y);
    if(y<37||y>=48||x>=Math.min(74,113-y)||x<56)return underlying;
    if(y>40&&x<60)return underlying===ink?ink:0x205b96ff;
    return pix(F[2],x,y)||underlying;
  });
 }
}
function cape(F,enemy){
 // New complete right-facing profile. Preserve the shoulder, grip and
 // sword together, with the cape behind the elbow rather than the knee.
 const dark=0x2c527eff,brass=0xb5a16cff;
 const palette=[ink,skin,blue,ivory,dark,brass];
 const enemyColors=[ink,skin,navy,lilac,0x373e64ff,0xa394b1ff];
 for(let i of [2,3]){
  F[i]=remap(F[i],(x,y)=>{
    if(x<24||x>100)return 0;
    const sx=Math.round(486+(i===3&&y>=66?800:0)+(x-63)*10.2);
    const sy=Math.round(188+(y-35)*9.95);
    const c=identify(pix(swordmaster,sx,sy),palette);
    return enemy&&c?enemyColors[palette.indexOf(c)]:c;
  });
 }
}
function apply(key,F,info){
 const [id,side]=key.split('_');
 switch(+id){
  case 17:if(side!=='ally')return;priest(F);return '背行原两帧完全相同。补出左右脚交替，重画随步分合的披巾下摆，侧行区分跨步和收脚。';
  case 15:if(side!=='ally')return;redRobe(F);return '保留尖帽和闭袖，迈步时前脚带起袍底金边，收步时衣摆垂落。';
  case 9:sword(F,side==='enemy');return '向右时剑手从盾前穿过，换步时不再缺半只脚。背身保持盾牌尺寸，不随迈步缩短。';
  case 13:sniper(F);return '侧行收步时保留整张弓、持弓手和箭袋。正面按侧身比例重新定位，转向时不再突然缩小。';
  case 6:soldier(F);return '向下时持枪的手与枪杆固定在同一侧，另一只手收成拳，去掉抬手时凭空出现的第二截杆。';
  case 22:guard(F);return '横行时补出护裙后屈起的铠靴，重叠时仍可辨别支撑脚与后脚。';
  case 3:case 5:if(side!=='ally')return;airborne(F,+id===5);return '补齐羽翼前被截断的枪杆，分开飞行身体与地面投影，消除蹄下闪动的断块。';
  case 12:archer(F);return '侧行收步时把弓下连成一片的双靴分开，后脚提起，前脚承重。';
  case 18:
   if(side==='ally'){healer(F);return '背向迈步时固定手杖全长，消除袖下错开的下半截，补齐侧行的杖身轮廓。'}
   eye(F,info);return '向下时正眼朝前，瞳孔随漂浮轻移。尾部保持在身后，不再连同眼球在两侧翻面。';
  case 21:if(side!=='ally')return;hero(F);return '右行时剑手从身前斜举，剑刃不再指到后脑。向下补出后脚，两次支撑脚都落到地面。';
  case 23:dawn(F);return '背身时左手盾牌转到画面左侧，剑回到右肩后。侧步保持胸前交叉握法，转头不换手。';
  case 10:cape(F,side==='enemy');return '向右走时，持剑手在身前，披风从肩后向后展开。换步时露出护膝和交替落地的双靴。';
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
const contactRows=[];
function audit(key,state,info){
 const a=info.walk,p=file(a),im=read(p), poses=Array.from({length:a.f},(_,i)=>frame(a,i,im));
 const F=poses.slice(), note=apply(key,F,info), srcPath='res://'+path.relative(root,p);
 let record={key,state,source:srcPath,sha256:hash(im.data),directions:{},slots:[]};
 for(let [dir,cycle] of Object.entries(a.cycles)){
  const pairs=cycle.frames.map((n,i)=>[n,cycle.frames[(i+1)%cycle.frames.length]]);
  record.directions[dir]=pairs.map(([u,v])=>({pair:[u,v],before:delta(poses[u],poses[v]),after:delta(F[u],F[v])}));
  for(let [u,v] of pairs)assert(delta(F[u],F[v]).changed,key+' '+dir+' repeated frame');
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
    assert.equal(after.length,1,key+' disconnected pose '+i);
    for(let y=0;y<a.h;y++)assert(!(pix(F[i],0,y)||pix(F[i],a.w-1,y)), key+' frame edge '+i);
  }
 }
 contactRows.push({key,before:poses,after:F,slots:record.slots});
 const pathOut=prefix+key+'-walk.png',pNext=dest(pathOut);
 fs.writeFileSync(pNext,PNG.sync.write(next,{deflateLevel:9}));
 execFileSync('oxipng',['-o','2','--strip','safe','--quiet',pNext]);
 assert(read(pNext).data.equals(next.data),key+' pixels');
 report.replacements[srcPath]=pathOut;report.notes[key]=note;
 report.inventory.push({key,state,purpose:'tactical-walk',width:next.width,height:next.height,path:pathOut,bytes:fs.statSync(pNext).size,sha256:hash(next.data),slots:record.slots});
}
for(let [key,p] of Object.entries(profiles))for(let [state,info] of Object.entries(p.states))audit(key,state,info);
// Dark and light contact sheets with 32x24 logical scale, phone 4x, and
// integer 8x inspection. Rows follow the inventory order in map.json.
function board(zoom,tone,rows,index){
 const width=32*zoom*8,height=24*zoom*2*rows.length,output=blank(width,height);
 for(let i=0;i<output.data.length;i+=4)output.data.writeUInt32BE(tone==='dark'?0x293c45ff:0xe2dfd1ff,i);
 for(const [row,pair] of rows.entries())for(const [phase,poses] of [pair.before,pair.after].entries()){
  for(let f=0;f<8;f++){
   const tile=nearest(poses[f],32*zoom,24*zoom);
   for(let y=0;y<tile.height;y++)for(let x=0;x<tile.width;x++){
    const pos=4*((y+(row*2+phase)*tile.height)*width+x+f*tile.width),i=4*(y*tile.width+x);
    const alpha=tile.data[i+3]/255;
    for(let channel=0;channel<3;channel++)output.data[pos+channel]=Math.round(output.data[pos+channel]*(1-alpha)+tile.data[i+channel]*alpha);
   }
  }
 }
 const name='compare-'+tone+'-'+zoom+'x-'+index+'.png',fileOut=path.join(src,name);
 fs.writeFileSync(fileOut,PNG.sync.write(output,{deflateLevel:9}));
 execFileSync('oxipng',['-o','1','--strip','safe','--quiet',fileOut]);
 return {name,width,height,bytes:fs.statSync(fileOut).size,rows:rows.map(r=>r.key)};
}
report.comparisons=[];
for(const tone of ['dark','light'])for(const zoom of [1,4,8]){
 const step=zoom===1?20:zoom===4?10:4;
 for(let i=0;i<contactRows.length;i+=step)report.comparisons.push(board(zoom,tone,contactRows.slice(i,i+step),i/step));
}
report.summary={
 profiles:report.checked.length,states:report.checkedStates.length,
 directions:report.audit.flatMap(a=>Object.keys(a.directions)).length,
 sourceSlots:report.audit.reduce((s,a)=>s+a.usedSlots.length,0),
 changedAtlases:report.inventory.length,changedSlots:report.inventory.reduce((s,a)=>s+a.slots.length,0)
};
fs.writeFileSync(path.join(out,'map.json'),JSON.stringify(report,null,2)+'\n');
console.log(report.summary);
