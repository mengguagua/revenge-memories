// Local patch layers on the accepted art. Run from the project after generating
// the December 12 review. Unused concept sheets are intentionally not imported.
const {PNG}=require('pngjs'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),out=path.join(root,'../art-review/character-expansion-20261018/poses-20261213');
const old=path.join(out,'../continuity-20261212'),assets=path.join(root,'assets/character-poses-20261213/infantry');
global.window={};require(path.join(old,'review.js'));
const {profiles}=window.motionReview;
const result={checked:'21_ally eileen 23_ally eileen_promoted 2_ally 2_enemy 6_ally 6_enemy 8_ally 8_enemy 9_ally 9_enemy 10_ally 10_enemy 11_ally 12_ally 12_enemy 13_ally 13_enemy 14_ally 14_enemy 22_ally 22_enemy'.split(' '),replacements:{},notes:{},tracks:{},extended:{},inventory:[]};
fs.mkdirSync(assets,{recursive:true});
const read=p=>PNG.sync.read(fs.readFileSync(p)),blank=(width,height)=>new PNG({width,height});
const index=(im,x,y)=>4*(y*im.width+x);
const get=(im,x,y)=>x<0||x>=im.width||y<0||y>=im.height?0:im.data.readUInt32BE(index(im,x,y));
const set=(im,x,y,v)=>{assert(x>=0&&x<im.width&&y>=0&&y<im.height);im.data.writeUInt32BE(v,index(im,x,y))};
const crop=(im,x,y,w,h)=>{let r=blank(w,h);PNG.bitblt(im,r,x,y,w,h,0,0);return r};
const color=s=>parseInt(s+'ff',16);
const ramps={'12_enemy':'1c2135 3e2925 60412d 98663c c79b61 efc797 e4dcca',};
// Nearest palette sampling from a single authored cell with a chroma matte.
// Resample by coverage, with no bilinear blending into transparent pixels.
function cut(key,sheet,h,w){
 const im=read(path.join(out,'source',sheet+'.png'));
 const left=0,top=0;
 let x0=im.width,x1=0,y0=im.height,y1=0;
 function ink(l){const [r,g,b]=[im.data[l],im.data[l+1],im.data[l+2]];return !(g>r+19&&g>b+19)}
 for(let y=top;y<im.height;y++)for(let x=left;x<im.width;x++){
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
   set(dest,j,i,choice);
 }
 return dest;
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
 fn({key,slot,put});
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
// The string belongs in front of the hair, tunic and bracer. Apply only
// the registered foreground pixels, never the generated character underneath.
function foreground(body,name,left,top){
 const layer=read(path.join(out,'source/archer-20261214',name+'.png'));
 for(let y=0;y<layer.height;y++)for(let x=0;x<layer.width;x++){
   const pixel=get(layer,x,y);
   if(!(pixel&255))continue;
   assert.equal(get(body,left+x,top+y)&255,255,'string outside sprite');
   set(body,left+x,top+y,pixel);
 }
}
edit('12_enemy','去掉紫帽，保留棕色短发。第 19–37 帧弓弦从胸前连到指尖，第 38–41 帧回弹时经过护腕前方。',({key,slot,put})=>{
 const hair=cut(key,'hair',36,39);
 for(let [f,x,y]of [[1,124,127],[5,124,126],[6,121,125]]){
  const q=slot(f);
  for(let j=0;j<42;j++)for(let i=0;i<25;i++){
    if(i>Math.min(23,9+Math.floor(j*.42)))continue;
    const old=get(q,x+j,y+i),v=get(hair,j,i);
    if(f===5&&j<=6&&i<10&&((old>>>24)>120))continue;
    set(q,x+j,y+i,v);
  }
  if(f===5)foreground(q,'draw',118,130);
  if(f===6)foreground(q,'release',85,140);
  put(f,q)
 }
});
fs.writeFileSync(path.join(out,'infantry.json'),JSON.stringify(result,null,2)+'\n');
console.log(result.inventory.map(e=>e.key+' '+e.slots.length).join(', '));
