// Local patch layers on the accepted art. Run from the project after generating
// the December 12 review. Unused concept sheets are intentionally not imported.
const {PNG}=require('pngjs'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),out=path.join(root,'../art-review/character-expansion-20261018/poses-20261213');
const old=path.join(out,'../continuity-20261212'),assets=path.join(root,'assets/character-poses-20261213/infantry');
const db=require('../data/animation_runtime/reviewed.json').metadata.battle;
global.window={};require(path.join(old,'review.js'));
const {profiles,tracks}=window.motionReview;
const result={checked:'21_ally eileen 23_ally eileen_promoted 2_ally 2_enemy 6_ally 6_enemy 8_ally 8_enemy 9_ally 9_enemy 10_ally 10_enemy 11_ally 12_ally 12_enemy 13_ally 13_enemy 14_ally 14_enemy 22_ally 22_enemy'.split(' '),replacements:{},notes:{},tracks:{},extended:{},inventory:[]};
fs.mkdirSync(assets,{recursive:true});
const read=p=>PNG.sync.read(fs.readFileSync(p)),blank=(width,height)=>new PNG({width,height});
const index=(im,x,y)=>4*(y*im.width+x);
const get=(im,x,y)=>x<0||x>=im.width||y<0||y>=im.height?0:im.data.readUInt32BE(index(im,x,y));
const set=(im,x,y,v)=>{assert(x>=0&&x<im.width&&y>=0&&y<im.height);im.data.writeUInt32BE(v,index(im,x,y))};
const crop=(im,x,y,w,h)=>{let r=blank(w,h);PNG.bitblt(im,r,x,y,w,h,0,0);return r};
const color=s=>parseInt(s+'ff',16);
const cache={},ramps={
  eileen:'172638 9e4247 e4e1c8 89516d a7d7e5 31445d bd9d68 dda77d',
  '11_ally':'172638 e4e1c8 dda77d 3976b5 a7d7e5 a9687a',
  '21_ally':'0e152a 162341 143575 3976b5 e4e1c8 f1d3ac 693927 a75d3e e5a875',
  '23_ally':'172638 263c64 205b96 e4e5df a7d7e5 b9c5d1 d7a27c',
  '22_ally':'172638 3976b5 f1f0e6 304461 c5d2db 6c6870 8296ac a7b9ca 6e8fb0 bd9d68',
  '22_enemy':'151b2c 484d7c b1b7d0 2d344f 949fbd 55536c 6b7597 7f849f 63678d dcc0b9',
  '6_ally':'172638 493025 263c64 3976b5 7d4e2e 91b4cf bd9d68 efc39b e4e5df dda77d b87950',
  '6_enemy':'1c2135 343552 422b23 f1cea1 737a9b 7c4a2f e3a672 c69a64 ae6f48 bcc0d6 5c5d95',
  '14_ally':'172638 f2e3c6 2a3444 516072 493025 3976b5 f3d3a0 e4ac77 b87950 7d4e2e',
  '14_enemy':'172638 a394b1 dda77d 373e64 4f4f7d bbc1d6',
  '12_enemy':'1c2135 3e2925 60412d 98663c c79b61 efc797 e4dcca',
  '8_ally':'172638 263c64 4d3428 3976b5 e4e1c8 8c6b45 31445d dda77d 6191b6 bd9d68 efc39b',
  '8_enemy':'1c2135 26334f 343552 3e5074 8a6041 49362c 5a6b8f efbd8b 5c5d95 8b86bf c08c62 e4dcca',
};
ramps.eileen_promoted=ramps.eileen;ramps['2_ally']=ramps['22_ally'];ramps['2_enemy']=ramps['22_enemy'];
// Nearest palette sampling from a single authored cell with a chroma matte.
// Resample by coverage, with no bilinear blending into transparent pixels.
function cut(key,sheet,row,col,h,w){
 const im=cache[sheet]??=read(path.join(out,'source',sheet+'.png'));
 const nx=sheet==='hair'?1:sheet==='recover'?3:4,ny=sheet==='hair'?1:sheet==='recover'?4:3;
 const left=Math.round(im.width*col/nx),top=Math.round(im.height*row/ny);
 let x0=im.width,x1=0,y0=im.height,y1=0;
 function ink(l){const [r,g,b]=[im.data[l],im.data[l+1],im.data[l+2]];return !(g>r+19&&g>b+19)}
 for(let y=top;y<Math.round(im.height*(row+1)/ny);y++)for(let x=left;x<Math.round(im.width*(col+1)/nx);x++){
  if(!ink(index(im,x,y)))continue;
  x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);
 }
 w??=Math.round((x1+1-x0)*h/(y1+1-y0));
 const palette=ramps[key].split(' ').map(color),dest=blank(w,h);
 const sx=(x1+1-x0)/w,sy=(y1+1-y0)/h;
 for(let i=0;i<h;i++)for(let j=0;j<w;j++){
   let r=0,g=0,b=0,n=0;
   for(let u=0;u<3;u++)for(let v=0;v<3;v++){
     let l=index(im,Math.floor(x0+(j+(u+.5)/3)*sx),Math.floor(y0+(i+(v+.5)/3)*sy));
     if(!ink(l))continue;
     r+=im.data[l];g+=im.data[l+1];b+=im.data[l+2];n++;
   }
   if(n<4)continue;
   r/=n;g/=n;b/=n;
   let best=Infinity,choice;
   for(let c of palette){let score=(r-(c>>>24))**2+(g-((c>>>16)&255))**2+(b-((c>>>8)&255))**2;
    if(score<best){best=score;choice=c}}
   if((key==='22_ally'||key==='22_enemy')&&col===0&&j/w>.075&&j/w<.22&&i/h>.32&&i/h<.56&&r>180)choice=palette[3];
   if(key.endsWith('_enemy')&&['22_enemy','2_enemy'].includes(key)&&b-r>42&&g-r>18)choice=palette[1];
   if(key==='22_enemy'&&r>175&&g>160)choice=palette[2];
   set(dest,j,i,choice);
 }
 return dest;
}
function paste(to,im,x,y,mirror=false,include=()=>true){
 for(let i=0;i<im.height;i++)for(let j=0;j<im.width;j++){
   const val=get(im,j,i);if((val&255)&&include(j,i,val))set(to,x+(mirror?im.width-1-j:j),y+i,val)
 }
}
function checkIsland(im){
 const seen=new Set(),size=im.width*im.height;
 for(let p=0;p<size;p++){
  if(!im.data[p*4+3]||seen.has(p))continue;
  const list=[p];seen.add(p);
  for(const at of list)for(let i=-1;i<=1;i++)for(let j=-1;j<=1;j++){
    const near=at+im.width*i+j;
    if(im.data[4*near+3]&&!seen.has(near)){seen.add(near);list.push(near)}
  }
  if(list.length<=16)for(const pixel of list)im.data.writeUInt32BE(0,4*pixel);
 }
}
function edit(key,desc,fn){
 const d=profiles[key],a=d.b,file=path.resolve(old,a.q||a.p),im=read(file);
 const frames={},at=f=>[f%a.c*a.w,Math.floor(f/a.c)*a.h],slot=f=>crop(im,...at(f),a.w,a.h);
 const put=(f,body)=>{assert(f<a.f);frames[f]=body};
 const pose=(f,sheet,row,col,h,x,bottom,frac=.5,flip=false)=>{
  const im=cut(key,sheet,row,col,h),q=blank(a.w,a.h);
  if(key==='eileen_promoted'&&sheet==='land'){
    for(let i=0;i<h;i++)for(let j=0;j<im.width*.41;j++){
     if(get(im,j,i)===color('e4e1c8')&&i>h*.62)set(im,j,i,color('a7d7e5'))
    }
  }
  paste(q,im,Math.round(x-im.width*(flip?1-frac:frac)),bottom-h,flip);
  put(f,q);return q;
 };
 const track=(rows,action=d.actions[0])=>{
  const id=db[key].reviewed_variants[action.j];assert(id);
  result.tracks[id]=rows.map(([start,end,f,flip=null,x=0,y=0])=>[start,end,f,flip,x,y]);
 };
 fn({key,a,d,slot,put,pose,track});
 for(const [n,b] of Object.entries(frames)){
   checkIsland(b);const [x,y]=at(+n);PNG.bitblt(b,im,0,0,a.w,a.h,x,y)
 }
 const filename=path.join(assets,key+'.png');
 fs.writeFileSync(filename,PNG.sync.write(im,{deflateStrategy:0,deflateLevel:9,filterType:0}));
 if(!process.env.QUICK)execFileSync('oxipng',['-q','--strip','safe','-o','2',filename]);
 const pathTo='res://'+path.relative(root,filename);
 result.replacements['res://'+path.relative(root,file)]=pathTo;
 result.notes[key]=desc;
 result.inventory.push({key,path:pathTo,slots:Object.keys(frames).map(Number)});
}
// Preserve the archer's original face and the hand in front of his cheek.
// Replace only the hat above his fringe. All three source cels are shared
// by close/far shots and their reaction tracks.
edit('12_enemy','去掉紫帽，露出棕色短发。保留原来的脸、衣甲、脚步和弓箭动作。',({key,slot,put})=>{
 const hair=cut(key,'hair',0,0,36,39);
 for(let [f,x,y]of [[1,124,127],[5,124,126],[6,121,125]]){
  const q=slot(f);
  for(let j=0;j<42;j++)for(let i=0;i<25;i++){
    if(i>Math.min(23,9+Math.floor(j*.42)))continue;
    const old=get(q,x+j,y+i),v=get(hair,j,i);
    if(f===5&&j<=6&&i<10&&((old>>>24)>120))continue;
    set(q,x+j,y+i,v);
  }
  put(f,q)
 }
});
// Lift only the flexible parts of the bow from the same weapon family.
// The grip, fingers, pose and release stay on their original authored ticks.
const sniper=profiles['13_ally'].b,archer=read(path.resolve(old,sniper.q||sniper.p));
const navy=color('172638');
function string(q,x,y,u,v){
 const count=Math.max(Math.abs(u-x),Math.abs(v-y));
 for(let i=0;i<=count;i++){
   let a=Math.round(x+(u-x)*i/count),b=Math.round(y+(v-y)*i/count);
   for(let d=0;d<2;d++)if(!get(q,a+d,b))set(q,a+d,b,navy);
 }
}
function limb(q,x,y,angle,draw,enemy){
 const f=draw?14:15, ox=f*320+(draw?165:166),oy=draw?168:167;
 const c=Math.cos(angle),s=Math.sin(angle);
 for(let v=-74;v<=74;v++)for(let u=-74;u<=74;u++){
  const j=Math.round(c*u+s*v),i=Math.round(c*v-s*u);
  if(y+v<0||x+u<0||Math.abs(i)<10||Math.abs(i)>68||j< -19||j>25)continue;
  if(draw&&j>Math.max(3,Math.abs(i)*.59-13))continue;
  if(draw&&Math.abs(i)<18&&j< -10)continue;
  if(!draw&&j>Math.max(6,Math.abs(i)*.35-7))continue;
  let pixel=get(archer,ox+j,oy+i);
  if(!pixel)continue;
  if(enemy&&pixel===color('e4e1c8'))pixel=color('bbc1d6');
  if(!get(q,x+u,y+v))set(q,x+u,y+v,pixel)
 }
 const tip=(a,b)=>[Math.round(x+c*a-s*b),Math.round(y+s*a+c*b)];
 const top=tip(draw?12:8,-59),bot=tip(draw?12:8,58);
 if(!draw)string(q,...top,...bot);
 return [top,bot]
}
edit('13_enemy','保留抬手、蓄力和松手姿势，只修正握点附近突然缩成三角形的弓身和弓弦。',({slot,put})=>{
 // Each grip is registered in the original 4x cell. Rebuild around the fist.
 for(let [f,x,y,end,angle,pull]of [
 [1,93,115,118,.19],[16,93,115,118,.19],[17,98,115,123,.19],
 [18,73,119,106,-.64],[19,64,140,101,.48],[20,70,149,94,-.32],
 [21,55,156,62,0],[22,54,156,62,0],[23,54,156,95,0],
 [24,55,156,99,0,113],[25,55,156,100,0,127],[26,55,156,100,0,132],[27,78,158,99,-.12]
 ]){
   const q=slot(f);
   for(let i=45;i<218;i++)for(let j=0;j<end;j++){
    if(f<=17){
     if(i<106||i<115&&j>101||j>=101&&j<=105&&i>=160&&i<189){set(q,j,i,0)}
    }else if(f===18){
      if(i<111||j<63||j>82&&i<120)set(q,j,i,0)
    }else if(f<21){
      if(i<y-8||j<x-8||j<x+8&&i>y+9)set(q,j,i,0);
    }else if(f===27){
      if(j<96&&(i<151||i>166))set(q,j,i,0);
    }else{
      // Preserve forearm and the horizontal projectile where it crosses the grip.
      if(j<x-5&&!(f>=24&&i>=152&&i<=157)||j<=end&&Math.abs(i-y)>9&&i<189&&
         (j<x+10||i>166&&i<186&&j<89||i<150&&j<92))set(q,j,i,0);
    }
   }
   if(f===26||f===25){
     for(let j=89;j<110;j++)for(let i=136;i<=147;i++){
       if(i>=138+(j-89)*.3&&i<=141+(j-89)*.42&&j<100)set(q,j,i,0);
     }
   }
   if(f===21||f===22||f===23){
     for(let j=46;j<=57;j++)for(let i=147;i<=165;i++)if(j<=51)set(q,j,i,0)
   }
   let [top,bot]=limb(q,x,y,angle,!!pull,true);
   if(!pull&&f>=21&&f<=23){
     const hold=crop(archer,15*320+160,157,12,21);
     paste(q,hold,x-6,y-10,false,(j,i)=>j<=10);
   }
   if(pull){
    // The original head crosses the line. Keep the string behind its silhouette.
    string(q,...top,pull,155);string(q,...bot,pull,155);
    const grip=crop(archer,14*320+159,155,12,24);
    paste(q,grip,49,144,false,(j,i)=>i<8||i>=15);
   }
   put(f,q);
 }
});
edit('13_ally','保留抬弓、满弦与松弦动作。抬手经过胸前时弓梢保持原有长度。',({slot,put})=>{
 const q=slot(10);
 for(let i=121;i<227;i++)for(let j=150;j<204;j++){
   if((i<171||i>189)&&(j<194||i>189&&j<192)||i>=171&&i<=189&&j<169)set(q,j,i,0)
 }
 limb(q,175,180,-.13,false,false);put(10,q)
});
// Reuse the actor's own shield at elbow height instead of changing its
// silhouette from a kite to a disc or losing it entirely in the crouch.
for(const key of ['9_ally','9_enemy'])edit(key,'盾牌跟随前臂。落地时保留盾尖，屈膝和回跳时在前臂外侧露出盾缘。',({slot,put})=>{
 let shield=crop(slot(9),185,197,26,32);
 for(let [f,x,y] of [[8,225,194],[10,184,192],[11,183,198]]){
  let q=slot(f);
  if(f===8)for(let v=194;v<229;v++)for(let u=223;u<257;u++)if(u>226+(v-193)*.17||u>223&&v<218)set(q,u,v,0);
  paste(q,shield,x,y,false,(j,i)=>i<23||Math.abs(j-12)<(33-i)*1.35);put(f,q)
 }
});
// Very short transitions added inside existing holds. The native path,
// full airborne arc, contact cell and the two possible return timings stay intact.
for(const [key,row]of [['eileen',0],['eileen_promoted',1],['11_ally',2]])edit(key,'起跳前原本闪回了四帧站姿。改用屈膝过渡，落地撑手后先抬起后膝，再接原来的回跳。',({pose,track})=>{
 pose(34,'land',row,0,111,203,256,.56);
 pose(37,'land',row,3,126,205,256,.56);
 pose(35,'land',row,1,94,193,256,.60);
 pose(36,'land',row,2,110,198,256,.58);
 track([[52,53,34],[54,55,37,null,0,-1],[169,174,35],[175,181,36]])
});
for(let key of ['8_ally','8_enemy'])edit(key,'后跳沿用原有抛物线，收腿时把手臂放低，避免重复起攻姿势。',({pose,track})=>{
 const row=key==='8_ally'?2:3,enemy=row===3,x=enemy?120:184;
 pose(10,'recover',row,1,99,x-10,245,.60);
 pose(11,'recover',row,2,108,x,256,.57);
 const side=enemy?-1:1;
 track([[103,105,10,null,0,2],[106,134,10],[135,150,2],[158,159,11,null,-3*side,-2],[160,161,11,null,-2*side,-1],[162,163,11,null,-side,0],[164,164,11]])
});
// At a side change the same hand must remain on the same side of the
// torso. Use a back view at the pivot and preserve the source step cadence.
for(const [key,row,start,end,f,center,height,ground] of [
 ['21_ally',1,138,197,22,193,119,256],['23_ally',0,143,202,26,191,135,270],
 ['22_ally',2,326,530,14,148,122,253],['22_enemy',2,326,530,14,212,122,253],
 ['2_ally',2,183,331,1,187,122,253],['2_enemy',2,183,331,1,187,122,253],
 ['6_ally',0,151,215,6,191,126,256],['6_enemy',1,151,215,0,185,124,256],
 ['14_ally',1,129,188,8,194,122,256],['14_enemy',2,120,175,0,191,120,256]
]){
 const cid=parseInt(key),shield=cid===22||cid===23;
 const source=cid===14?'small':cid===2||cid===6?'travel':'turn';
 const desc=shield?'原来回跑时直接翻转，盾面一直朝外。转身时露出背甲，回程让盾牌退到身体远侧，按原步点迈步。':'仅在两个转向点短暂露出背面，衔接前进和回程。沿用原迈步、攻击与返回姿势。';
 edit(key,desc,({pose,track,d})=>{
   const frac=source==='travel'?.45:source==='turn'?.36:row===1?.32:.40;
   pose(f,source,row,0,height,center,ground,frac,true);
   if(shield){
     const h=cid===23?[122,116,121]:[122,121,117];
     for(let i=1;i<=3;i++)pose(f+i,source,row,i,h[i-1],center,ground-(cid===23?[0,0,9,5][i]:0),cid===23?.42:.38,true)
   }
   const rs=tracks[d.actions[0].index],patch=[];
   const first=cid===23?start-5:cid===22?start:start-2;
   for(let t=first;t<=end;t++){
      const r=rs.findLast(r=>r[0]<=t);
      let id=null,x=0;
      if((cid!==22&&t<=start+(cid===2?5:1))||t>end-(cid===22?6:4))id=f;
      else if(cid===23)id=f+({32:1,33:2,34:3}[r[1]]||2);
      else if(cid===22){
        if(t<396)id=f;
        else id=f+({1:1,2:2,3:2,4:3,5:3,6:2}[r[1]]||2)
      }
      if(id===null)continue;
      if(key==='14_ally'&&t<start+2)x=1;
      if(cid===6)x=-r[5]+(key==='6_ally'&&t>=start?2:0);
      if(patch.length&&patch.at(-1)[2]===id&&patch.at(-1)[4]===x&&patch.at(-1)[1]===t-1)patch.at(-1)[1]=t;
      else patch.push([t,t,id,true,x,0]);
   }
   track(patch)
 });
}
fs.writeFileSync(path.join(out,'infantry.json'),JSON.stringify(result,null,2)+'\n');
console.log(result.inventory.map(e=>e.key+' '+e.slots.length).join(', '));
