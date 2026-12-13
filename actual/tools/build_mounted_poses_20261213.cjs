// Rebuild against the December 12 runtime atlas keys. Requires pngjs and oxipng.
// NODE_PATH="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules" node actual/tools/build_mounted_poses_20261213.cjs
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs');
const assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'), review=path.resolve(root,'../art-review/character-expansion-20261018');
const dest='res://assets/character-poses-20261213/mounted/';
const local=p=>path.join(root,p.slice(6)), read=p=>PNG.sync.read(fs.readFileSync(p)), save=(f,p)=>fs.writeFileSync(f,PNG.sync.write(p,{deflateLevel:9,filterType:0}));
const db=require('../data/reviewed_animations.json');
const styles=require('../data/character_style_20261212.json');
const manifest={replacements:{},tracks:{},notes:{},checked:['1_ally','1_enemy','3_ally','4_ally','4_enemy','5_ally','7_ally','7_enemy','20_ally','20_enemy']};
fs.mkdirSync(local(dest),{recursive:true});
const blank=(width,height)=>new PNG({width,height}),clone=p=>{let o=blank(p.width,p.height);p.data.copy(o.data);return o};
const get=(p,x,y)=>x<0||y<0||x>=p.width||y>=p.height?0:p.data.readUInt32BE((p.width*y+x)*4);
const set=(p,x,y,c)=>p.data.writeUInt32BE(c,(p.width*y+x)*4);
const rgba=hex=>parseInt(hex+'ff',16);
// Only the December 12 art is used. Turn studies and other draft poses remain offline.
const inventory=[], groups={};
const edits={'5_ally':[3,7],'7_ally':[16,20,21],'7_enemy':[16,20,21],'20_ally':[17,19,20],'20_enemy':[5,7,8]};
function pieces(im){
  const seen=new Uint8Array(im.width*im.height),all=[];
  for(let j=0;j<seen.length;j++)if(!seen[j]&&im.data[j*4+3]){
    const q=[j];seen[j]=1;
    for(let i=0;i<q.length;i++){
      let v=q[i];
      for(let y=-1;y<=1;y++)for(let x=-1;x<=1;x++){
        let p=v+x+y*im.width;
        if(!seen[p]&&im.data[p*4+3]){q.push(p);seen[p]=1}
      }
    }
    all.push(q);
  }
  return all.sort((a,b)=>b.length-a.length);
}
function clean(im,max=18){
  for(const part of pieces(im))if(part.length<=max)for(const pixel of part)im.data.writeUInt32BE(0,pixel*4);
  return im;
}
function group(key){
  const b=db.battle[key], [w,h]=b.frame_size, c=b.columns, enemy=key.endsWith('enemy'), from=styles[b.path]?.path||b.path;
  // A timing-only change must continue to use the original atlas in the game.
  if(!edits[key])return groups[key]={key,b,enemy,from,frames:{}};
  const original=read(local(from)),atlas=clone(original),frames={};
  const slot=n=>{const a=blank(w,h);PNG.bitblt(original,a,n%c*w,Math.floor(n/c)*h,w,h,0,0);return a};
  function install(n,a){
    assert(n>=0&&n<b.frames);frames[n]=a;PNG.bitblt(a,atlas,0,0,w,h,n%c*w,Math.floor(n/c)*h);
  }
  return groups[key]={key,b,w,h,c,enemy,from,atlas,frames,slot,install};
}
function ride(g){
  const {key,install,slot,enemy}=g;
  if(key==='5_ally'){
    // Keep the original rider, horse and wings. Remove only detached fragments.
    install(7,clean(slot(7),60));
    install(3,clean(slot(3),270));
  }
  if(key.startsWith('7_')){
    // The detached bits in 16/20/21 are replaced by a continuous rotating prop taken from
    // the same class's throwing cel. Composite it BEHIND the closed fist, keeping the glove intact.
    const hand=slot(16), pole=slot(50);
    for(let y=0;y<(enemy?137:123);y++)for(let x=0;x<g.w;x++){
      if(x<(enemy?193:182)||x>(enemy?218:206))set(hand,x,y,0);
    }
    const hx=enemy?205:195,hy=enemy?130:122, grip=enemy?166:231;
    const x0=enemy?90:158,x1=enemy?261:336,cy=enemy?125:123;
    for(let [n,angle] of [[16,0],[20,180],[21,90]]){
      const a=angle*Math.PI/180,s=Math.sin(a),c=Math.cos(a),p=n===16?clone(hand):clean(slot(n),980);
      const X=n===21?(enemy?197:191):n===20&&!enemy?192:hx,Y=n===21?123:n===20&&!enemy?125:hy;
      if(n===20&&enemy)for(let y=120;y<137;y++)for(let x=222;x<370;x++)set(p,x,y,0);
      if(n===21&&!enemy){
        // Keep the clear horse and bridle from the preceding cel under the raised forearm.
        const intact=slot(19);
        for(let y=163;y<g.h;y++)for(let x=145;x<320;x++)if(y>=211||x>=243)set(p,x,y,get(intact,x,y));
      }
      for(let y=0;y<g.h;y++)for(let x=0;x<g.w;x++){
        const u=Math.round(c*(x-X)+s*(y-Y)),v=Math.round(-s*(x-X)+c*(y-Y));
        if(Math.abs(v)>7||u< -111||u>83||Math.abs(u)<8&&get(p,x,y))continue;
        const sx=u< -65?x0+(u+111):u>75?x1-1-(83-u):grip+19+((u+70)%31);
        const col=get(pole,sx,cy+v);
        if(col&&(!get(p,x,y)||u< -7))set(p,x,y,col);
      }
      install(n,clean(p));
    }
  }
}
function bow(g){
  const {install,slot,enemy}=g;
  // Reuse the nocked broadhead on every phase rather than letting the arrow change into a blunt stick.
  const donor=enemy?groups['20_ally'].slot(15):slot(15);
  for(let n of enemy?[5,7,8]:[17,19,20]){
    const p=slot(n),dx=enemy?-32:0;
    for(let y=107;y<121;y++)for(let x=129;x<159;x++){
      let col=get(donor,x,y);
      if(enemy){
        if(col===rgba('e4e1c8'))col=rgba('bbc1d6');
        if(col===rgba('889cab'))col=rgba('7c87a3');
      }
      if(col)set(p,x+dx,y,col);
    }
    install(n,p);
  }
}
for(const k of manifest.checked){
  const g=group(k);
  if(k.startsWith('20_'))bow(g);else ride(g);
}
// Timeline registration. Source clocks, effects, contact indices and left/right stage choices are unchanged.
// Delta offsets are additional to the previous pass. Slot numbers refer to the original atlas grid.
function timeline(g,program){
  const {key,b,enemy}=g, id=+key.split('_')[0],v=db.variants[program],f=v.frames,stamps=new Array(f.length).fill(null);
  function pose(start,stop,n,flip=null,dx=0){
    assert(start>=0&&start<=stop&&stop<f.length,program);
    for(let i=start;i<=stop;i++){
      if(n===f[i].frame && (flip===null || flip===f[i].flip) && dx===0)continue;
      stamps[i]=[n,flip,dx,0];
    }
  }
  if(program.includes('/original_')){
    if(id===4){
      // The source turns away two ticks early. Delay the facing change only.
      const t=v.contact_tick;
      assert.equal(f[t-1].frame,f[t].frame);
      assert(f[t-1].flip&&f[t].flip&&f[t+1].flip);
      pose(t-1,t,f[t].frame,false);
    }
    if(id===7){
      // Keep the preceding pose one tick longer. No new intermediate
      // silhouette between the follow-through and the first return stride.
      assert(f[263].frame===22 && f[264].frame===1 && !f[264].flip && f[265].flip);
      pose(264,264,22,null,enemy?-3:1);
      const drift=[0,1,4,3,0,-1,-2,-5,-9,-9,-9,-10];
      for(let i=265;i<322;i++){
        const ease=Math.max(0,6-(i-265));
        // Original gallop slots already receive the engine's OAM mirror shift.
        const stride=f[i].frame;
        assert(stride>=1&&stride<=11&&stride<b.source_oam_frame_count&&f[i].flip);
        pose(i,i,stride,null,enemy?ease:drift[stride]-ease);
      }
      if(!enemy)pose(322,323,12,null,-3);
      for(let i=339;i<=345;i++){
        const slide=Math.min(i-338,6);
        pose(i,i,14,null,enemy?slide:-(6+slide));
      }
      // 14 already shows the far flank. Mirroring idle in between it and the original
      // idle created an isolated one-tick reversal of the horse and its tack.
      pose(346,346,0,false);
    }
  }else if(program.includes('_javelin')){
    const flight=f.findIndex(row=>row.effects.length),rest=b.sequences.idle[0],lift=f[0].frame,release=f[flight].frame;
    assert.equal(flight,21);
    const correction=id===1&&!enemy?8:0;
    // Previous cels lost the projectile at 18 although its external layer only starts at 21.
    // Keep the raised arm until the handoff, then lower it instead of winding up twice.
    if(correction)pose(0,17,lift,false,correction);
    pose(18,flight-1,lift,false,correction);
    if(correction)pose(flight,v.contact_tick+2,release,false,correction);
    pose(v.contact_tick+3,f.length-1,rest,false);
  }else if(id===20&&program.includes('_bow')){
    const flight=f.findIndex(row=>row.effects.length);
    if(enemy){
      // The release hand opens in the last 2 ticks; let the string remain taut until then.
      pose(flight-3,flight-2,5,false);
    }else{
      const settle=f.findIndex((r,i)=>i>flight&&r.frame===16);
      // Source 15/14 contain the nocked shaft. Reversing those poses on recovery used to
      // recreate an arrow for six frames, so skip straight to the lowered, empty bow.
      pose(settle+3,settle+8,13,false);
      // Keep the drawing fingers on the string until the last moment before release.
      pose(174,flight-2,17,false);
    }
  }
  const rows=[];
  for(let i=0;i<f.length;i++){
    if(!stamps[i])continue;
    const last=rows.at(-1),s=stamps[i];
    if(last&&last[1]+1===i&&s.every((v,j)=>last[2+j]===v))last[1]=i;
    else rows.push([i,i,...s]);
  }
  if(id===4&&program.includes('/original_')){
    for(let t=v.contact_tick-1;t<=v.contact_tick;t++){
      assert.equal(stamps[t][0],f[t].frame);
      assert.equal(stamps[t][1],false);
      assert.deepEqual(stamps[t].slice(2),[0,0]);
    }
    assert.equal(rows.length,1);
  }
  if(rows.length)manifest.tracks[program]=rows;
}
for(const g of Object.values(groups)){
  const {key,b,from,atlas,frames}=g;
  for(const program of new Set([...Object.values(b.reviewed_variants),...Object.values(b.reviewed_reactions)]))timeline(g,program);
  const slots=Object.keys(frames).map(Number);
  assert.deepEqual(slots,edits[key]||[]);
  if(!slots.length)continue;
  for(const n of slots)assert.equal(pieces(frames[n]).length,1,key+' #'+n);
  const to=dest+key+'.png',filename=local(to);
  save(filename,atlas);
  execFileSync('oxipng',['--quiet','--strip','safe','-o','2',filename]);
  const verify=read(filename);assert(verify.data.equals(atlas.data),key);
  const bytes=fs.statSync(filename).size;
  inventory.push({key,from,to,slots,width:atlas.width,height:atlas.height,bytes,
    note:bytes>=50000?'保留整套动作槽、原生分辨率、透明轮廓与分阵营色板，PNG 已无损压缩。':undefined});
  manifest.replacements[from]=to;
}
const throwNote='保持举手姿势到投枪离手，命中后收手，避免再次蓄力。';
const hitNote='命中前一帧和命中当帧仍面向目标，之后按原动作转身。';
const gallopNote='补齐旋转时断开的杆身，沿用原有回程步态，校正回跑位置和回位时闪过的反向站姿。';
manifest.notes={
 '1_ally':'对齐投掷与待机时的马蹄位置。'+throwNote,
 '1_enemy':throwNote,
 '3_ally':throwNote,
 '4_ally':hitNote,
 '4_enemy':hitNote,
 '5_ally':'去除俯冲时手臂下方及下拍时马腹下方的游离小块。',
 '7_ally':gallopNote,
 '7_enemy':gallopNote,
 '20_ally':'搭箭到离弦保持箭头轮廓，松弦后用空弓收势，去掉倒放时重新出现的箭。',
 '20_enemy':'补齐搭箭、拉弦和离弦前的箭头，缩短箭未离弦时手已张开的时间。'
};
manifest.inventory=inventory;
fs.writeFileSync(path.join(review,'poses-20261213/mounted.json'),JSON.stringify(manifest,null,2)+'\n');
console.log(JSON.stringify({profiles:manifest.checked.length,atlases:inventory.length,tracks:Object.keys(manifest.tracks).length,revisedSlots:inventory.reduce((v,j)=>v+j.slots.length,0)}));
