// Rebuild against the December 12 runtime atlas keys. Requires pngjs and oxipng.
// NODE_PATH="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules" node actual/tools/build_mounted_poses_20261213.cjs
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs');
const assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'), review=path.resolve(root,'../art-review/character-expansion-20261018');
const source=path.join(review,'poses-20261213/mounted-source'), dest='res://assets/character-poses-20261213/mounted/';
const local=p=>path.join(root,p.slice(6)), read=p=>PNG.sync.read(fs.readFileSync(p)), save=(f,p)=>fs.writeFileSync(f,PNG.sync.write(p,{deflateLevel:9,filterType:0}));
const db=require('../data/reviewed_animations.json'), old=require('../data/battle_registration_20261212.json').offsets;
const styles=require('../data/character_style_20261212.json');
const manifest={replacements:{},tracks:{},notes:{},checked:['1_ally','1_enemy','3_ally','4_ally','4_enemy','5_ally','7_ally','7_enemy','20_ally','20_enemy']};
fs.mkdirSync(local(dest),{recursive:true});
const blank=(width,height)=>new PNG({width,height}),clone=p=>{let o=blank(p.width,p.height);p.data.copy(o.data);return o};
const get=(p,x,y)=>x<0||y<0||x>=p.width||y>=p.height?0:p.data.readUInt32BE((p.width*y+x)*4);
const set=(p,x,y,c)=>p.data.writeUInt32BE(c,(p.width*y+x)*4);
const rgba=hex=>parseInt(hex+'ff',16);
const turns=read(source+'/turns.png'), back=read(source+'/return.png');
const inventory=[], ledger=[], groups={};
const reference={
  // Dimensions and anchor of each selected hand-painted cel. Last two entries identify the rider axis and ground.
  cavalry:[[turns,80,48,333,314,214,309],[turns,465,46,685,312,597,306],[turns,852,48,1091,311,985,306]],
  knight:[[turns,80,346,338,632,212,626],[turns,459,345,694,633,598,626],[back,68,310,349,583,194,576]],
  pegasus:[[turns,74,663,350,950,204,944],[turns,474,660,723,950,598,946]],
  falcon:[[turns,64,986,353,1278,197,1270],[turns,446,987,733,1276,597,1270]],
  knightRun:[[back,68,310,349,583,189,576],[back,450,311,828,565,634,550],[back,931,310,1235,578,1075,572]],
  goldRun:[[back,61,607,339,882,185,876],[back,447,614,811,861,620,852],[back,928,608,1237,881,1061,871]],
  bronzeRun:[[back,68,904,340,1194,193,1185],[back,444,909,815,1173,622,1167],[back,920,913,1230,1192,1064,1183]]
};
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
  const original=read(local(from)),atlas=clone(original),frames={},colors=new Set(),pivot=(b.anchor[0]+8)*4,base=b.anchor[1]*4;
  for(let i=0;i<original.data.length;i+=4)if(original.data[i+3])colors.add(original.data.readUInt32BE(i));
  const palette=Array.from(colors,x=>[x>>>24,x>>>16&255,x>>>8&255,x]);
  const remap=key==='4_enemy'?Object.fromEntries(['181d29','f5f5ef','303847','a5b3c1','d6dfe4','4d3428','243756','3d5680','85603e','596574','7292b8','e8ba8d','b88b56','fff8df','c4a15a','b38360'].map((c,i)=>[rgba(c),rgba(['161b2b','8f9ec0','292c49','4a5c86','64779e','29283d','282c50','494876','444260','343e68','7579aa','cfb2ad','6d6688','c3cce2','9b8cae','947c7b'][i])])):null;
  const slot=n=>{const a=blank(w,h);PNG.bitblt(original,a,n%c*w,Math.floor(n/c)*h,w,h,0,0);return a};
  function install(n,a){
    assert(n>=0&&n<b.frames);frames[n]=a;PNG.bitblt(a,atlas,0,0,w,h,n%c*w,Math.floor(n/c)*h);
  }
  // Sample only the requested figure. Keep ink and local material ramps from this exact runtime atlas.
  function draw(sheet,idx,scale,bottom=base,anchorX=pivot,mirror=false){
    const [img,l,t,r,bot,cx,foot]=reference[sheet][idx], p=blank(w,h);
    const sw=remap?groups['4_ally'].palette:palette;
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
      const u=(x+.5-anchorX)/scale*(mirror?-1:1)+cx,v=(y+.5-bottom)/scale+foot;
      if(u<l||v<t||u>=r||v>=bot)continue;
      let R=0,G=0,B=0,A=0;
      for(let j=-1;j<=1;j++)for(let i=-1;i<=1;i++){
        const index=4*(Math.floor(v+j/(3*scale))*img.width+Math.floor(u+i/(3*scale))),a=img.data[index+3];
        A+=a;R+=img.data[index]*a;G+=img.data[index+1]*a;B+=img.data[index+2]*a;
      }
      if(A<1230)continue;
      R/=A;G/=A;B/=A;
      let best=Infinity,pick=0;
      for(const [red,green,blue,c] of sw){
        let score=(R-red)**2*2+(G-green)**2*3+(B-blue)**2*2;
        if(score<best){pick=c;best=score}
      }
      if(sheet==='pegasus'||sheet==='falcon'){
        if(R<113&&G<128&&B<148)pick=rgba('172638');
        if(sheet==='pegasus'&&R>112&&R>G*1.33&&B>G*.85)pick=rgba('b96369');
      }
      if(key==='1_enemy'){
        if(R>207&&G>203&&B>188)pick=rgba('aab8ca');
        if(R>190&&G<196&&R>G*1.12)pick=rgba('cbb5a5');
        if(B>R*1.32&&B>95)pick=rgba('55547e');
      }
      set(p,x,y,remap?remap[pick]:pick);
    }
    clean(p);
    return p;
  }
  return groups[key]={key,b,w,h,c,pivot,base,enemy,from,atlas,frames,palette,slot,install,draw};
}
// Equipment on the far arm stays behind the rider during the return gallop. Do not mirror a shield-bearing side.
function ride(g){
  const {key,draw,install,slot,pivot,base,enemy}=g;
  const id=+key.split('_')[0];
  if(id===1){
    const helmet=slot(0);
    for(let i=0;i<3;i++){
      const p=draw('cavalry',i,.61,255,188);
      if(enemy){
        // The near and far turns must retain the same indigo helmet as the gallop.
        const center=[191,187,186][i];
        for(let y=97;y<=131;y++)for(let x=center-24;x<=center+24;x++){
          const a=x-center;
          let u=i===0?188+a:i===2?188-a:188-Math.abs(a),v=y+7;
          const col=(u>=173&&u<=200&&v<=131)?get(helmet,u,v):0;
          if(y<124&&Math.abs(a)<=22)set(p,x,y,col);
          else if(y<130&&Math.abs(a)<13&&col)set(p,x,y,col);
        }
      }
      install(10+i,clean(p));
    }
  }
  if(id===4){
    const off=enemy?0:10;
    install(off,draw('knight',0,.636,254,190));
    install(off+1,draw('knight',1,.625,254,190));
    install(off+2,draw('knight',2,.654,254,190));
    const arm=draw('knightRun',2,.66,253,194,true);
    for(let i=1;i<=5;i++){
      const p=slot(i+(enemy?10:0));
      for(let y=114;y<169;y++)for(let x=178;x<235;x++){
        // The incoming arm replaces only the shield and forearm above the saddle.
        const dx=[0,0,1,1,2,2][i], u=x-dx, v=y;
        if(u<179||u>227||v<114||v<135&&u<187||u<191&&v>=150)continue;
        if(v>=150&&u<193+(v-150)*.65)continue;
        if(u>225&&v>=150+(u-225)*.8)continue;
        if(u>209&&v<122)continue;
        const col=get(arm,u+6,v+10);
        if(u>207&&v>=122&&v<140){set(p,x,y,0);continue}
        if(col||u>=210&&y<154)set(p,x,y,col);
      }
      install(off+2+i,clean(p));
    }
  }
  if(id===3||id===5){
    let sheet=id===3?'pegasus':'falcon';
    const wing=slot(0),falcon=id===5;
    for(let i=0;i<2;i++){
      const p=draw(sheet,i,id===3?.69:.78,base-2,pivot);
      // Register the original extended feathers behind the turning rider. Keep the head,
      // braid and both hands in front, with the far wing occluded by the body.
      const dy=i?8:0;
      for(let y=0;y<g.h;y++)for(let x=0;x<g.w;x++){
        const left=falcon?(i?196:201):(i?168:174), right=falcon?(i?273:284):222;
        const top=falcon?190:131, shoulder=falcon?247:173,neck=falcon?(i?260:263):181;
        if(y<top||y<shoulder&&x<left||y<neck&&x>right){
          if(!falcon&&y>145&&x>=158&&x<left&&get(p,x,y)===rgba('b96369'))continue;
          set(p,x,y,0);
        }
        if(get(p,x,y))continue;
        const reach=x<pivot?(falcon?37:45):(falcon?4:26);
        const edge=falcon?212:130;
        const scaleY=edge/(edge+reach);
        const rootShift=x<pivot&&y>=shoulder-17?Math.round((y-shoulder+17)*.56):0;
        const Y=Math.round((y-dy-rootShift*.62)*scaleY);
        const X=x-(x<pivot?0:(falcon?7:0));
        let visible;
        if(falcon)visible=Y<212&&X<220||Y<=260&&X>=259;
        else visible=Y<130&&X<179||Y<166&&X>=215;
        if(!visible)continue;
        const col=get(wing,X-rootShift,Y);
        if(col)set(p,x,y,col);
      }
      install(8+i,clean(p));
    }
    // Retain wrists and reins. A floating remnant under the lunging arm is absent from the other cels.
    if(id===5){install(7,clean(slot(7),60));install(3,clean(slot(3),270))}
  }
  if(id===7){
    let sheet=enemy?'bronzeRun':'goldRun';
    const arm=draw(sheet,2,enemy?.69:.725,319,259,true);
    for(let i=1;i<=11;i++){
      const p=slot(i);
      const sx=enemy?[0,265,273,274,270,270,263,271,269,274,276,272][i]:[0,288,296,299,292,289,283,263,248,248,248,243][i];
      const sy=enemy?[0,176,180,179,179,179,165,171,169,171,183,188][i]:[0,175,174,172,173,173,154,161,159,160,176,178][i];
      const gripX=sx-(enemy?33:37),gripY=enemy?192:190;
      for(let y=151;y<256;y++)for(let x=195;x<335;x++){
        const u=x-gripX,v=y-gripY;
        const mask=x>=sx-7&&x<=sx+35&&y>=sy-4&&y<sy+64;
        const wrist=u>=-10&&u<39&&v>=-28&&v<9&&u+v>=-10;
        const outer=u>24&&u<60&&v>=-29&&v<14&&v>-20-(u-24)*.28;
        if(!mask&&!wrist&&!outer)continue;
        let col=get(arm,u+(enemy?250:245),v+(enemy?212:205));
        if(u>29&&v< -16)col=0;
        if((mask||outer)&&u>29&&v>=-16){
          const xx=274+Math.round((u-29)*.95),yy=Math.min(255,(enemy?210:205)+Math.round(v*.79));
          col=get(arm,xx,yy);
          if(!col&&v>27)col=get(p,x,y);
        }
        if(mask||outer||col)set(p,x,y,col);
      }
      // Clear the last glint of the original shoulder cap where the arm no longer reaches.
      if(enemy)for(let y=156;y<182;y++)for(let x=gripX+27;x<=gripX+55;x++)if(y>=169-(x-gripX-27)*.48)set(p,x,y,0);
      install(26+i,clean(p));
    }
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
  let ticks=0;
  function pose(start,stop,n,flip=null,dx=0,dy=0,replace=false){
    assert(start>=0&&start<=stop&&stop<f.length,program);
    for(let i=start;i<=stop;i++){
      const reg=(old[program]||[]).find(([a,z])=>a<=i&&i<=z);
      const ox=replace?(reg?.[2]||0):0,oy=replace?(reg?.[3]||0):0;
      stamps[i]=[n,flip,dx-ox,dy-oy];
    }
  }
  if(program.includes('/original_')){
    if(id===1){
      // The turn cels live beyond the OAM bank and carry the rider at the old center of rotation.
      const turn=(a,z,n)=>pose(a,z,n,false,enemy?16:0,0,true);
      turn(129,130,10);turn(131,132,11);turn(133,134,12);
      turn(201,202,12);turn(203,204,11);turn(205,206,10);
    }
    if(id===4){
      const s=enemy?3:0, slot=enemy?0:10;
      const returnPose=(a,z,n)=>pose(a+s,z+s,slot+n,false);
      // Keep the exact source leap, strike and return stride. The only changes
      // to the gait are a turn at each seam and retaining the target facing through contact.
      for(let i=199+s;i<=263+s;i++){
        const stride=f[i].frame-(enemy?10:0);
        pose(i,i,slot+2+stride);
      }
      pose(193+s,194+s,enemy?11:1,false);
      returnPose(195,196,0);returnPose(197,198,1);returnPose(199,200,2);
      returnPose(264,265,2);returnPose(266,267,1);returnPose(268,268,0);
    }
    if(id===3||id===5){
      const pivot=id===3?119:90;
      pose(pivot-2,pivot-1,8,false);pose(pivot,pivot+1,9,false);pose(pivot+2,pivot+3,8,true);
      pose(pivot+34,pivot+35,8,true);pose(pivot+36,pivot+37,9,false);pose(pivot+38,pivot+39,8,false);
      if(id===5){
        // The wing mass moves across the neck at the pivot. Keep the saddle on the arc.
        pose(88,89,8,false,-2);pose(92,93,8,true,4);
        pose(124,125,8,true,4);pose(126,127,9,false,-2);pose(128,129,8,false,-3);
      }
    }
    if(id===7){
      // Only the approaching shoulder bears the front of the shield. The reverse cels turn the
      // other shoulder toward us, the reins and the gauntlet now crossing the horse's neck.
      // Keep all eleven strides and original facing. Fit opposite-arm detail to each one.
      // Keep the two return pivots on the original path. The near and far
      // cels have different saddle positions and no common mirror axis.
      pose(263,263,14,false,enemy?-3:3);
      pose(264,264,14,false,enemy?-6:6);
      const drift=[0,1,4,3,0,-1,-2,-5,-9,-9,-9,-10];
      for(let i=265;i<322;i++){
        const ease=Math.max(0,6-(i-265));
        pose(i,i,26+f[i].frame,null,enemy?ease:16+drift[f[i].frame]-ease);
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
    ticks++;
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
    const pivot=v.contact_tick+1;
    assert.equal(stamps[pivot][0],enemy?0:10);
    const resume=v.contact_tick+7;
    assert(f[resume].flip&&stamps[resume][1]===null);
  }
  if(rows.length)manifest.tracks[program]=rows;
  ledger.push({key,program,frames:f.length,contact:v.contact_tick,registered:ticks});
}
for(const g of Object.values(groups)){
  const {key,b,from,atlas,frames}=g;
  for(const program of new Set([...Object.values(b.reviewed_variants),...Object.values(b.reviewed_reactions)]))timeline(g,program);
  const to=dest+key+'.png',filename=local(to);
  save(filename,atlas);
  execFileSync('oxipng',['--quiet','--strip','safe','-o','2',filename]);
  const verify=read(filename);assert(verify.data.equals(atlas.data),key);
  const bytes=fs.statSync(filename).size;
  inventory.push({key,from,to,slots:Object.keys(frames).map(Number),width:atlas.width,height:atlas.height,bytes,
    note:bytes>=50000?'保留整套动作槽、原生分辨率、透明轮廓与分阵营色板，PNG 已无损压缩。':undefined});
  manifest.replacements[from]=to;
}
manifest.notes={
 '1_ally':'仅在白马掉头时补斜侧和正面短过渡。投掷到离手前一帧仍由手持，结束后回到待机。',
 '1_enemy':'转向时补上马胸、前腿和骑手正面。离手时间与飞行素材衔接，结束时收手。',
 '3_ally':'天马转向时补上短暂的正面和斜侧姿势，沿用原来的羽翼轮廓。投掷后回到原来的持物姿势。',
 '4_ally':'保留原腾跃和马腿步态。原来命中前一帧就已背向目标，现保持朝向至命中，回程只调整手臂与盾面的遮挡。',
 '4_enemy':'保留原腾跃轨迹和步态，接触时仍面向目标，转身后显示另一侧的手臂。',
 '5_ally':'去除俯冲时手臂下方及下拍时马腹下方的游离小块。转向时改为斜侧、正面再到另一侧，保留头盔及红辫。',
 '7_ally':'修复旋转时杆身断裂、悬在手套上方的帧。原回程步态不变，转身后露出持物手臂。',
 '7_enemy':'把分散的长杆片段接回同一只手，回程保持原步态。盾面随远侧手臂被遮住，回正时再出现。',
 '20_ally':'搭箭到离弦保持箭头轮廓，松弦后用空弓收势，去掉倒放时重新出现的箭。',
 '20_enemy':'补齐搭箭、拉弦和离弦前的箭头，缩短箭未离弦时手已张开的时间。'
};
for(const [key,g] of Object.entries(groups)){
  const rows=Object.keys(g.frames).map(Number);
  const w=g.w, h=g.h, cols=Math.min(4,rows.length),board=blank(w*cols,h*Math.ceil(rows.length/cols));
  for(let [i,n] of rows.entries()){
    const body=g.frames[n];assert.equal(pieces(body).length,1,key+' #'+n);
    for(let y=0;y<h;y++)for(let x=0;x<w;x++)set(board,x+i%cols*w,y+Math.floor(i/cols)*h,get(body,x,y)||rgba(i%2?'bdbdae':'405562'));
  }
  const file=source+'/'+key+'-cels.png';
  save(file,board);
  execFileSync('oxipng',['--quiet','--strip','safe','-o','1',file]);
}
function report(f,d){fs.writeFileSync(f,JSON.stringify(d,null,2)+'\n')}
report(source+'/inventory.json',inventory);report(source+'/actions.json',ledger);
report(path.join(source,'../mounted.json'),manifest);
console.log(JSON.stringify({profiles:inventory.length,actions:ledger.length,tracks:Object.keys(manifest.tracks).length,newOrRebuiltSlots:inventory.reduce((v,j)=>v+j.slots.length,0)}));
