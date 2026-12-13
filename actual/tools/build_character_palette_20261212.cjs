// Offline palette binding. Run with Node and pngjs. No atlas or source pose
// used by the original import is overwritten. See the review's source/color-key.
const fs = require('node:fs'), path = require('node:path'), {PNG} = require('pngjs');
const {execFileSync}=require('node:child_process');
const root = path.resolve(__dirname, '..');
const review = path.join(root, '../art-review/character-expansion-20261018/continuity-20261212');
const json = p => JSON.parse(fs.readFileSync(path.join(root, 'data',p+'.json')));
const data = json('animation_runtime/reviewed').metadata;
const idle = json('tactical_idle_20261031');
const art = 'res://assets/character-palette-20261212/';
const file = p => path.join(root, p.replace('res://',''));
const read = p => PNG.sync.read(fs.readFileSync(file(p)));
const rgb = hex => hex.match(/../g).map(s=>parseInt(s,16));
const ink = '172638', bone = 'e4e1c8', blue = '3976b5';
const schemes = {
  // Reference swatches are paired with material colors, not chosen afresh each frame.
  '1_ally': '172638 40363a 705038 995d31 cca366 dda77d f3cfa2 263c64 3976b5 85a9cb b9c5d1 e4e5df f5f5ef',
  '1_enemy':'172638 292b45 373e64 55547e 776794 8794b0 a394b1 aab8ca cbb5a5 d7d9e3',
  '7_ally':'172638 3e3438 6b432e 915827 c18938 e1b24e f6d980 fff0c2 20485f 286884 a49a91 c7c0b3 e4e1c8 f4eee3',
  '7_enemy':'172638 33304c 4f4f7d 753d45 4e3229 764629 9e6a41 c59155 e4b774 f2d5a2 bbc1d6',
  '15_ally':'172638 31445d 532d42 753549 9e4247 89516d 663d2d 9d5d3d bd9d68 dda77d e4e1c8',
  '15_enemy':'172638 343552 4f4f7d 686389 978daf bbc1d6',
};
const swaps = {
  '8_ally':{'1b1e2a':ink,'342331':'263c64','4b3128':'4d3428','5d3649':blue,'35333c':'31445d','e7d4a7':bone,'feccc5':'efc39b','efbf90':'dda77d','90754c':'8c6b45','596776':'6191b6','b3975f':'bd9d68','885737':'8c6b45','bf825b':'ae7353','c3cbd0':'b9c5d1'},
  '6_ally':{'18212d':ink,'2a3b4e':'263c64','51667e':blue,'96a7b8':'91b4cf','d8ded8':'e4e5df','f3d3a0':'efc39b','e4ac77':'dda77d','e6d1a9':bone,'6a4936':'7d4e2e','b17b43':'bd9d68','cfaa75':'bd9d68'},
  '1_ally-map':{'1c2027':ink,'293a54':'263c64','3e5578':blue,'7589a7':'85a9cb','bcc8d0':'b9c5d1','e8edeb':'e4e5df','fff9e9':'f5f5ef','f1f0e8':'f5f5ef','b38a6f':'dda77d','e3b78e':'f3cfa2','ba9b67':'cca366','34373d':'40363a'},
  '7_ally-map':{'26323b':ink,'4d5559':'20485f','817454':'915827','b5a273':'e1b24e','e0dece':bone,'caac8a':'f6d980','bdc0b9':'c7c0b3','7e8584':'a49a91'},
  '15_ally-map':{'30272a':ink,'633e3a':'532d42','9b5148':'9e4247','a77b60':'89516d','d0a85a':'bd9d68','cf9070':'dda77d','e2b78d':'efc39b'},
};
const inventory=[], binding={};
function save(name,src,im,purpose){
  const dst=art+name+'.png', pixels=im.data, colors=new Set();
  for (let i=0;i<pixels.length;i+=4) {
    if(pixels[i+3]) colors.add(pixels.readUInt32BE(i));
    else pixels.writeUInt32BE(0,i);
  }
  fs.writeFileSync(file(dst),PNG.sync.write(im,{deflateLevel:9,deflateStrategy:0,filterType:0}));
  execFileSync('oxipng',['-o','2','--strip','safe','--quiet',file(dst)]);
  if(!read(dst).data.equals(pixels)) throw Error('Lossless atlas check failed: '+dst);
  binding[src]={path:dst};
  if(name==='18_ally-idle'||name==='7_enemy-idle'){
    const bounds=[];
    for(let f=0;f<im.width/96;f++){
      let left=96,top=96,right=0,bottom=0;
      for(let y=0;y<96;y++)for(let x=0;x<96;x++){
        if(!pixels[4*(y*im.width+96*f+x)+3])continue;
        left=Math.min(left,x);top=Math.min(top,y);right=Math.max(right,x+1);bottom=Math.max(bottom,y+1);
      }
      bounds.push([left,top,right,bottom]);
    }
    binding[src].bounds=bounds;
  }
  const bytes=fs.statSync(file(dst)).size;
  const note=bytes>=50000?'同一图集含多帧及镜像槽，保留原生像素和整套帧编号，已无损压缩。':undefined;
  inventory.push({purpose,source:src,path:dst,width:im.width,height:im.height,colors:colors.size,bytes,note});
}
// The hero palette supplies the outline, light armor and skin. Separate ramps
// keep gold distinct from brown, hair from white coats and indigo from blue.
function classify(key,r,g,b,sw){
  const light=(r*3+g*6+b)/10, warm=r-b;
  if (light<39) return 0;
  if(key==='1_ally'){
    if(b>r+19 && b>g+15) return light<74?7:light<149?8:9;
    if(warm>23 && (r-g>16 || light<135)) return light<75?2:light<112?3:light<151?4:light<186?5:6;
    return light<102?1:light<149?2:light<207?10:light<239?11:12;
  }
  if(key==='7_ally'){
    if(b>r+15 && g>r+9)return light<49?8:9;
    if(warm>49 || (warm>22 && r>g+17 && light<145))return light<65?2:light<99?3:light<145?4:light<190?5:light<226?6:7;
    return light<83?1:light<120?2:light<174?10:light<207?11:light<231?12:13;
  }
  if(key==='7_enemy'){
    if(b>r+3 || b>g+12 && r-b<15)return light<70?1:light<143?2:10;
    if(b>g+6 && r>g+20)return 3;
    return light<60?4:light<91?5:light<125?6:light<161?7:light<205?8:9;
  }
  if(key==='15_ally'){
    if (r>g+14 && b>g+1) return light<53?2:light<78?3:light<118?4:5;
    if(warm>24) return light<65?6:light<107?7:light<156?8:light<202?9:10;
    return light<57?0:light<106?1:light<160?5:10;
  }
  let best=Infinity,pick=0;
  for(let s=0;s<sw.length;s++){
    let [x,y,z]=sw[s],dist=2*(x-r)**2+3*(y-g)**2+2*(z-b)**2;
    if(dist<best){best=dist;pick=s}
  }
  return pick;
}
function palette(key,im,exact){
  const px=im.data,w=im.width,h=im.height, sw=schemes[key]?.split(' ').map(rgb);
  if(exact){
    const lookup=new Map(Object.entries(exact).map(([a,b])=>[parseInt(a,16),rgb(b)]));
    for(let p=0;p<px.length;p+=4)if(px[p+3]){
      const col=lookup.get(px.readUIntBE(p,3));if(col)px.set(col,p);
    }
    return;
  }
  const bins=new Uint8Array(w*h).fill(255);
  for(let p=0;p<px.length;p+=4){
    if(px[p+3]<128){px.writeUInt32BE(0,p);continue}
    bins[p/4]=classify(key,px[p],px[p+1],px[p+2],sw);
  }
  const votes=new Uint8Array(256);
  for(let i=0;i<bins.length;i++){
    const col=bins[i];if(col===255)continue;
    let pick=col;
    // Suppress isolated glints on broad materials, retaining linework and
    // two-pixel runs. No sampling across an alpha edge.
    if(col && i>=w && i<bins.length-w && i%w && i%w!==w-1){
      votes.fill(0);let high=0;
      for(const j of [i-w,i-1,i+1,i+w,i-w-1,i-w+1,i+w-1,i+w+1]){
        const q=bins[j];if(!q||q===255)continue;
        if(++votes[q]>high){high=votes[q];pick=q}
      }
      if(votes[col]>=2 || high<5) pick=col;
    }
    px.set(sw[pick],4*i);px[4*i+3]=255;
  }
}
fs.mkdirSync(file(art),{recursive:true});
for(const k of [...Object.keys(schemes),'6_ally','8_ally']){
  const b=data.battle[k], im=read(b.path);
  palette(k,im,swaps[k]);
  save(k+'-battle',b.path,im,'battle/'+k);
}
for(const k of ['7_enemy','7_ally','1_ally','15_ally']){
  for(const tag of ['idle','walk']){
    const b=data.maps[k]['tactical-'+tag], im=read(b.path);
    palette(k,im,swaps[k+'-map']);
    if(k==='7_enemy'){
      // Recenter the rider's breastplate, keeping the original leg lift.
      const corrected=new PNG({width:im.width,height:im.height});
      const shifts=tag==='walk'?[-6,-1,5,-3,-2,-4,-4,4]:[-2,1,-4,1,-2,1];
      const [w,h]=b.frame_size;
      for(let f=0;f<b.frames;f++) for(let y=0;y<h;y++)for(let x=0;x<w;x++){
        const p=4*(y*im.width+f*w+x);
        if(im.data[p+3]) corrected.data.writeUInt32BE(im.data.readUInt32BE(p),p+4*shifts[f]);
      }
      im.data=corrected.data;
    }
    save(k+'-'+tag,b.path,im,tag+'/'+k);
  }
}
// Use the approved matching five-color hood and staff model in both states.
// Register each contact at the original 15-pixel height and keep 4 idle beats.
for(const tag of ['idle','walk']){
  const isIdle=tag==='idle',b=data.maps['18_ally']['tactical-'+tag], src=read(b.path);
  const [w,h]=b.frame_size, count=isIdle?4:8;
  const im=new PNG({width:w*count,height:h});
  for(let f=0;f<count;f++){
    const slot=isIdle?[0,1,2,1][f]:f;
    const stepX=1.08;
    for(let y=0;y<(isIdle?70:75);y++)for(let x=0;x<Math.floor(w/stepX);x++){
      const xx=Math.floor((x+.5)*stepX),yy=(isIdle?87:93)-Math.floor((y+.5)*1.25);
      const ix=isIdle?w-1-xx:xx;
      const destX=Math.round((w-w/stepX)/2)+x;
      const destY=h-1-y;
      const color=src.data.readUInt32BE(4*(yy*src.width+slot*w+ix));
      if(color&255) im.data.writeUInt32BE(color,4*(destY*im.width+f*w+destX));
    }
  }
  save('18_ally-'+tag,isIdle?idle['18_ally'].path:b.path,im,tag+'/18_ally');
}
fs.writeFileSync(path.join(root,'data/character_style_20261212.json'),JSON.stringify(binding,null,2)+'\n');
fs.writeFileSync(path.join(review,'checks/atlases.json'),JSON.stringify(inventory,null,2)+'\n');
console.table(inventory.map(({purpose,width,height,colors,bytes})=>({purpose,width,height,colors,bytes})));
