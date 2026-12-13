// Rebuild with node from the actual runtime index. No web server or fetch is needed.
const fs=require('node:fs'), zlib=require('node:zlib'), path=require('node:path'), crypto=require('node:crypto');
const assert=require('node:assert/strict'), {PNG}=require('pngjs');
const root=path.resolve(__dirname,'..'), out=path.join(root,'../art-review/character-expansion-20261018/continuity-20261212');
const from=p=>path.join(root,p.replace(/^res:\/\//,'')), load=p=>fs.readFileSync(from(p)), json=p=>JSON.parse(load('data/'+p+'.json'));
const hash=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const {metadata:db,variants}=json('animation_runtime/reviewed'), bin=load('data/animation_runtime/reviewed.bin');
const reg=json('battle_registration_20261212').offsets, styles=json('character_style_20261212'), idleSpec=json('tactical_idle_20261031');
const xsxb=json('xsxb_slash').clean_frames,fx=json('battle_fx'), names=json('legacy/campaign').classes, jobs=json('class_names');
const items=json('legacy/rules_full').items, data={}, motions=[], links=new Set(), metrics=JSON.parse(fs.readFileSync(path.join(out,'checks/combat.json')));
const programs=json('animation_runtime/manifest').groups.reviewed;
assert.equal(hash(bin),programs.program_sha256);assert.equal(hash(load(programs.source)),programs.source_sha256);
for(const [id,t] of Object.entries(jobs))Object.assign(names[id],t);
const campaign=json('campaign').characters;
const report={sha256:programs.program_sha256,reviewed:0,frames:0,counter:0,mechanical:0,cinema:0,cinemaFrames:0,sets:0,states:0,changed:0,overrides:[],skipped:[],blanks:[],programs:[]};
function file(p){
  assert.ok(!p.includes('original/'));assert.ok(fs.existsSync(from(p)),p);links.add(p);
  return path.relative(out,from(p));
}
function variant(name){
  const [at,n,size]=variants[name], payload=zlib.inflateSync(bin.subarray(at,at+n));
  assert.equal(payload.length,size);report.reviewed++;
  const v=JSON.parse(payload);report.frames+=v.frames.length;
  return v;
}
function atlas(a){
  let b=styles[a.path]?.path;
  const info={p:file(a.path),w:a.frame_size[0],h:a.frame_size[1],d:a.native_density,c:a.columns,f:a.frames};
  if(b){info.q=file(b);assert.equal(metrics.palette_paths[a.path],b)}
  for(const p of b?[a.path,b]:[a.path]){
    const buf=load(p);assert.equal(buf.readUInt32BE(16),info.w*info.c,p);
    assert.ok(buf.readUInt32BE(20)>=Math.ceil(info.f/info.c)*info.h,p);
  }
  return info;
}
function named(k){
  if(k==='8_neutral')return '护送队员';
  if(k==='eileen')return '艾琳';
  if(k==='eileen_promoted')return '艾琳 · 引光剑使';
  if(k==='21_ally')return '胡纳普';
  if(k==='23_ally')return '胡纳普 · 破晓勇士';
  const enemy=k.endsWith('enemy');
  return (enemy?'敌军':'盟军')+names[k.split('_')[0]][enemy?'enemy_name_zh':'name_zh'];
}
function mapArt(a,k,isIdle,mech){
  const spec=idleSpec[k], b={...a,...(isIdle&&!mech?spec.override:{})}, art=atlas(b);
  art.origin=b.tile_origin;art.anchor=b.anchor;
  if(b.ground_shadow){const s=b.ground_shadow;art.shadow=[file(s.path),s.size,s.offset,s.alpha]}
  if(isIdle){
    art.cycle={frames:b.native_cycle,ticks:b.cycle_ticks};
    if(!mech){
      art.flip=spec.source_facing!==(k.endsWith('enemy')?'left':'right');
      const x=(art.flip?art.w-spec.foot_x:spec.foot_x)/art.d;
      art.base=spec.poses.map(p=>[x,p.bottom/art.d]);
      if(art.shadow)art.shadow[2]=[0,-art.shadow[1][1]/2];
    }
  }else{
    art.cycles={};
    for(const dir of ['up','left','down','right']){
      const cyc=b.direction_cycles?.[dir]||{frames:b.directions[dir],ticks:[16,16]};
      assert.equal(cyc.frames.length,cyc.ticks.length);
      assert.ok(cyc.frames.every(f=>f>=0&&f<b.frames));assert.ok(cyc.ticks.every(t=>t>0));
      art.cycles[dir]=cyc;
    }
  }
  return art;
}
const labels={idle:'待机',miss:'闪避',hit:'受击',exit:'退场',empowered:'强化待机','thick-stone':'石化姿态','stone-claw':'裂石爪','stone-spit':'碎岩喷吐','stone-spit-far':'碎岩喷吐 · 远距','wing-beak':'翼喙重击','sun-crown':'日冠聚光','sun-crown-far':'日冠聚光 · 远距','innate-bone-bite':'骸颚撕咬','innate-eroding-breath':'蚀息'};
function actionLabel(j){
  if(labels[j])return labels[j];
  if(j.startsWith('original_'))return '普通攻击';
  const n=j.match(/_item_(\d+)/);
  const main=n?items[+n[1]].name_zh:j.includes('levin')?'引霆剑':j.includes('silver_bow')?'银弓':j.includes('bow')?'弓箭攻击':'投枪';
  return main+(j.includes('_far_ally')?' · 远距我方先手':j.includes('_far_enemy')?' · 远距敌方先手':' · 近距')+(j.endsWith('_vs_heavy')?' · 对重甲':'');
}
function compress(frames){
  const result=[];let prev;
  for(let i=0;i<frames.length;i++){
    const str=JSON.stringify(frames[i]);
    if(str!==prev)result.push([i,...frames[i]]);
    prev=str;
  }
  return result;
}
function register(k,j,p,v,art,mode='reviewed'){
  const d=data[k], heavy=j.endsWith('_vs_heavy'),left=k.endsWith('_enemy');
  const contact=v.contact_tick, fps=v.native_fps, total=v.frames.length;
  assert.ok(total>0&&fps>0&&(contact==null||(contact>=0&&contact<total)));
  const source=v.review_origin||v.actor_origin||[64,128], change=reg[p]||[];
  const cast=k==='23_ally', useClean=['10_ally','10_enemy','eileen_promoted','23_ally'].includes(k)&&j.startsWith('original_');
  const audit={key:k,source:p,action:actionLabel(j),frames:total,contact,rate:fps};
  report.programs.push(audit);
  // Do not present archived template attacks as the active boss/critical selector.
  if(j.endsWith('_critical')||(k==='21_ally'&&j.endsWith('_promoted'))||(k==='5_enemy'&&j.startsWith('original_'))){
    report.skipped.push(p);return;
  }
  const slot=mode==='counter'?d.counter:d.b;
  let ox=source[0],factor=1;
  if(['5_enemy','3_enemy','21_enemy'].includes(k)){
    ox=Math.max(art.anchor[0]+8, j.endsWith('-far')?32:64);
    if(['stone-claw','innate-bone-bite','wing-beak'].includes(j))factor=(176-ox-42)/70;
  }
  const st=fx.battle[p+'|0'];
  if(st?.actor){
    const bank=fx.effects[st.actor.effect];d.stage={...st.actor,path:file(bank.paths[0]),pivot:bank.pivot,size:bank.size,columns:bank.columns,contact:st.contact,firstTime:st.first};
  }
  const frames=v.frames.map((r,i)=>{
    let id=r.frame;
    if(k==='2_enemy'&&j.includes('javelin'))id=i<5||i>=contact+5?16:i<21?30:32;
    assert.ok(id>=0&&id<slot.f,p);
    let face=left!==!!r.flip;
    const x=ox+r.offset[0]*factor+(r.shake||0)-art.anchor[0]+(face&&id<art.source_oam_frame_count?art.oam_flip_origin_offset[0]:0);
    const y=128+r.offset[1]-art.anchor[1], adjust=change.find(q=>q[0]<=i&&i<=q[1]);
    const clean=useClean?xsxb[art.path+'#'+id]:null;
    if(clean?.path){d.clean??={};d.clean[id]=file(clean.path)}
    return [clean?.frame??id,Math.round(x),Math.round(y),+face,adjust?.[2]||0,(adjust?.[3]||0)-(cast?4:0),r.alpha??1,r.tint??1];
  });
  const rows=compress(frames);
  const changed=!!slot.q||!!change.length||cast;
  if(changed)report.changed++;
  const a={j,label:audit.action,n:total,fps,contact,changed,index:motions.length,counter:mode==='counter',stage:!!st?.actor};
  if(change.length) a.focus=change.map(q=>[q[0],q[1]]);
  d.actions.push(a);motions.push(rows);
}
for(const [k,m] of Object.entries(db.maps)){
  const members=Object.values(campaign).filter(c=>c.id==='eileen'?k==='eileen':k===c.class_id+'_ally');
  const d=data[k]={name:named(k),members:members.map(c=>c.name_zh),enemy:k.endsWith('enemy'),states:{},actions:[]};
  d.states.intact={idle:mapArt(m['tactical-idle'],k,true,false),walk:mapArt(m['tactical-walk'],k,false,false)};
  report.states++;
  if(!db.battle[k])continue;
  const b={...db.battle[k]};report.sets++;
  if(k==='9_ally')b.path='res://assets/h25-20261126/swordsman-ally-battle.png';
  d.b=atlas(b);
  d.b.rest=b.sequences.idle[0];d.b.anchor=b.anchor;
  const idList=new Set();
  for(const [j,p]of Object.entries({...b.reviewed_variants,...b.reviewed_reactions})){
    const v=variant(p);for(const r of v.frames){assert.ok(r.frame>=0&&r.frame<b.frames);idList.add(r.frame)}
    register(k,j,p,v,b);
  }
  // Scan every referenced pose. Three transparent cells are intentional disappearances.
  const im=PNG.sync.read(load(b.path));d.b.box={};
  for(const id of idList){
    let l=d.b.w,t=d.b.h,r=0,bot=0;
    for(let y=0;y<d.b.h;y++)for(let x=0;x<d.b.w;x++){
      if(im.data[4*((Math.floor(id/d.b.c)*d.b.h+y)*im.width+id%d.b.c*d.b.w+x)+3]>15){
        l=Math.min(l,x);t=Math.min(t,y);r=Math.max(r,x+1);bot=Math.max(bot,y+1);
      }
    }
    if(!r)report.blanks.push([k,id]);
    else d.b.box[id]=[l,t,r,bot].map(q=>q/d.b.d);
  }
  d.poses=idList.size;
}
assert.equal(report.reviewed,programs.variant_count);
const counter=json('counter_animation_20261029');
data['6_enemy'].counter=atlas(counter.sprite);
for(const [j,v] of Object.entries(counter.variants)){register('6_enemy',j,'counter-20261029/'+j,v,counter.sprite,'counter');report.counter++}
const mechs={water_monkey:json('mechanical_puppets_art'),pseudo_titan:json('pseudo_titan_art'),...json('story_puppets_art').models};
const mechNames={water_monkey:'水猴傀儡',pseudo_titan:'伪泰坦傀儡',cyclops:'独眼傀儡',owl:'飞枭傀儡',prometheus:'普罗米修斯傀儡'};
for(const [k,model] of Object.entries(mechs)){
  const d=data[k]={name:mechNames[k],enemy:true,mechanical:true,members:[],states:{},actions:[]};
  for(const [state,s] of Object.entries(model.maps)){
    d.states[state]={idle:mapArt(s,k,true,true),walk:mapArt(s,k,false,true)};report.states++;
  }
  const b=model.battle;atlas(b);
  for(const [key,v] of Object.entries(model.variants)){
    assert.ok(v.frames.length>0&&v.frames.every(r=>r.frame>=0&&r.frame<b.frames));
    report.mechanical++;
    report.programs.push({key:k,source:key,frames:v.frames.length,contact:v.contact_tick,rate:v.native_fps});
  }
}
const cinema=json('critical_cinema');
for(const v of Object.values(cinema.cases)){
  const movie=JSON.parse(zlib.gunzipSync(load(v.program)));
  assert.equal(movie.frames.length,v.frame_count);
  assert.ok(v.hit>=0 && v.hit<=v.duration);
  for(const index of v.used_images) assert.ok(fs.existsSync(from(cinema.images[index].path)));
  report.cinema++;report.cinemaFrames+=movie.frames.length;
}
report.paths=links.size;
const summary={...report};delete summary.programs;
console.log(summary, 'actions',motions.length);
fs.writeFileSync(path.join(out,'checks/library.json'),JSON.stringify(report,null,2)+'\n');
const bundle={profiles:data,tracks:motions,summary,metrics:{peaks:metrics.peak_steps,clips:metrics.clipped_frames,clipTotals:metrics.clip_totals}};
fs.writeFileSync(path.join(out,'review.js'),'window.motionReview='+JSON.stringify(bundle)+';\n');
