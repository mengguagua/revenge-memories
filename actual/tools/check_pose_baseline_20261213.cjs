// Compare the campaign's stored body tracks with the pre-existing frozen
// references. No claim about the bitmaps, FX, hit effects or final draw calls.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto');
const zlib=require('node:zlib'), assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..');
const gallery=path.resolve(root,'../art-review/character-expansion-20261018');
const out=path.join(gallery,'poses-20261213/checks/baseline.json');
const fingerprints={};
function read(file){
  const data=fs.readFileSync(file);
  fingerprints[path.relative(path.dirname(root),file)]=crypto.createHash('sha256').update(data).digest('hex');
  return data;
}
const json=file=>JSON.parse(read(file));
const resource=p=>path.resolve(root,p.replace(/^res:\/\//,''));
const table=name=>json(path.join(gallery,'source-input',name));
const ally=table('original-motion/full-original-motion.json');
const overlay=table('corrected-ally-motion/overlay.json');
const enemy=table('enemy-motion/full-enemy-motion.json');
assert.equal(overlay.base_sha256,fingerprints[path.relative(path.dirname(root),path.join(gallery,overlay.base_frozen_motion))]);
assert.equal(ally.source_revision,enemy.source_revision);
assert.equal(ally.source_revision,overlay.source_revision);
const manifest=json(resource('data/animation_runtime/manifest.json')).groups;
function bank(name){
  const info=manifest[name], index=json(resource(info.index)), packed=read(resource(info.programs));
  read(resource(info.source));
  const digest=p=>fingerprints[path.relative(path.dirname(root),resource(p))];
  assert.equal(digest(info.programs),info.program_sha256);
  assert.equal(digest(info.source),info.source_sha256,'Runtime would fall back to the source JSON');
  assert.equal(Object.keys(index.variants).length,info.variant_count);
  function program(id){
    const [at,n,size]=index.variants[id];
    const bytes=packed.subarray(at,at+n), data=size?zlib.inflateSync(bytes):bytes;
    if(size)assert.equal(size,data.length);
    return JSON.parse(data);
  }
  return {...index,program};
}
const reviewed=bank('reviewed'), legacy=bank('legacy');
const counter=json(resource('data/counter_animation_20261029.json')).variants;
const preview=JSON.parse(read(path.join(gallery,'continuity-20261212/review.js')).toString()
  .replace(/^window\.motionReview=/,'').trim().replace(/;$/,''));
assert.equal(preview.summary.sha256,manifest.reviewed.program_sha256);
const report={
  scope:'仅核对角色身体程序的帧率、帧数、姿势编号、位移、翻转及结算时刻。画稿、定位修正、实际绘制、特效与音效均不在逐帧相同的判定范围内。',
  sourceRevision:ally.source_revision, fingerprints,
  byIndex:[], archived:[], summary:{},
};
const indexed=new Map(), used=new Set();
for(const [profile,entry] of Object.entries(preview.profiles)){
  for(const action of entry.actions){
    const name=profile+'/'+action.j;
    assert(!indexed.has(name));
    indexed.set(name,action);
  }
}
function compare(v,reference){
  const frames=reference.frames, n=frames.length;
  const changes={frame:0,offset:0,flip:0};
  for(let i=0;i<Math.min(n,v.frames.length);i++){
    const a=frames[i],b=v.frames[i];
    assert(Number.isInteger(a.frame)&&Number.isInteger(b.frame));
    assert.equal(a.offset.length,2);
    assert.equal(b.offset.length,2);
    if(a.frame!==b.frame)changes.frame++;
    if(a.offset[0]!==b.offset[0]||a.offset[1]!==b.offset[1])changes.offset++;
    if(Boolean(a.flip)!==Boolean(b.flip))changes.flip++;
  }
  return {n,fps:reference.native_fps,contact:reference.contact_tick,
    equalFps:v.native_fps===reference.native_fps,equalContact:v.contact_tick===reference.contact_tick,
    equalOrigin:JSON.stringify(reference.actor_origin)===JSON.stringify(v.review_origin||v.actor_origin),
    tail:v.frames.length-n,changes};
}
const labels={exact:'与外传动作表一致',corrected:'与校正版动作表一致',adapted:'沿用原时序，姿势有调整',
  tail:'原动作后追加收尾',reaction:'项目待机与反应',custom:'项目专属动作',counter:'项目远程反击',other:'动作表存在差异'};
function audit(profile,j,id,v,role){
  const action=indexed.get(profile+'/'+j);
  const row={profile,j,program:id,n:v.frames.length,fps:v.native_fps,contact:v.contact_tick};
  assert(row.n>0&&row.fps>0);
  if(action){
    assert.equal(action.n,row.n);
    assert.equal(action.fps,row.fps);
    assert.equal(action.contact,row.contact);
    assert.equal(action.counter,role==='counter');
    assert(!report.byIndex[action.index]);
    row.index=action.index;
    report.byIndex[action.index]=row;
  }else{
    assert(preview.summary.skipped.includes(id),id);
    report.archived.push(row);
  }
  const isEnemy=profile.endsWith('_enemy');
  const corrected=!isEnemy&&Object.hasOwn(overlay.variants,j);
  const frozen=(isEnemy?enemy:corrected?overlay:ally).variants[j];
  let kind,detail;
  const counterOnly=role==='counter';
  if(role==='reaction'){
    assert(!frozen);
    kind='reaction';
    detail='待机、受击和状态反应使用项目已有动作表，未与外传攻击动作逐帧比较。';
  }else if(!frozen&&!counterOnly){
    assert.equal(role,'innate',id+' has no frozen table');
    kind='custom';
    detail='该角色的专属动作在外传攻击表中没有同名条目，按本项目既有时序保留。';
  }else{
    if(counterOnly){
      assert(!frozen&&enemy.excluded_variants.some(q=>q.key===j));
    }
    const reference=counterOnly?legacy.program(j):frozen;
    row.reference=counterOnly?'legacy':isEnemy?'enemy':corrected?'allyOverlay':'ally';
    const diff=compare(v,reference);
    row.comparison=diff;
    if(!counterOnly){
      assert.equal(v.source_frame_count,diff.n);
      assert.equal(v.visual_tail_frames,diff.tail);
    }
    const base=diff.equalFps&&diff.equalContact&&diff.equalOrigin&&!diff.changes.offset&&!diff.changes.flip;
    if(!base||diff.tail<0||(diff.tail&&diff.changes.frame)){
      kind='other';
      detail='动作表有差异，详见逐条核对记录。';
    }else if(counterOnly){
      kind='counter';
      detail='外传敌方冻结表未收这条反击。与项目旧反击程序相比，帧数、位移、翻转及结算一致，使用项目补画的投掷姿势。';
    }else if(diff.changes.frame){
      kind='adapted';
      detail='旧版已调整其中 '+diff.changes.frame+' 帧的姿势编号。原帧率、帧数、位移、翻转和结算时刻均保留。';
    }else if(diff.tail){
      kind='tail';
      detail='前 '+diff.n+' 帧的姿势编号、位移和翻转与原表一致。旧版已追加 '+diff.tail+' 帧收尾，结算时刻不变。';
    }else{
      kind=corrected?'corrected':'exact';
      detail=(corrected?'采用项目中已校正的持弓起势。':'')+'身体程序逐帧核对一致，画稿与显示位置单独检查。';
    }
  }
  row.kind=kind;row.label=labels[kind];
  if(action){
    const overrides=[];
    if(profile==='2_enemy'&&j.includes('javelin'))overrides.push('投掷分段选姿');
    if(action.stage)overrides.push('专用演出姿势');
    if(action.focus?.length)overrides.push('局部位置校正');
    if(profile==='23_ally'){
      overrides.push('脚底定位');
      if(j.startsWith('original_'))overrides.push('去拖影图层');
    }
    if(overrides.length){
      row.displayOverrides=overrides;
      detail+='上版另有'+overrides.join('、')+'。';
    }
  }
  row.detail=detail;
}
for(const [profile,art] of Object.entries(reviewed.metadata.battle)){
  for(const [role,items] of [['attack',art.reviewed_variants],['reaction',art.reviewed_reactions]]){
    for(const [j,id] of Object.entries(items)){
      assert(!used.has(id),id);used.add(id);
      const innate=Object.values(art.innate_variants||{}).includes(id);
      audit(profile,j,id,reviewed.program(id),innate?'innate':role);
    }
  }
}
for(const [j,v] of Object.entries(counter))audit('6_enemy',j,'counter-20261029/'+j,v,'counter');
assert.equal(used.size,manifest.reviewed.variant_count);
assert.equal(report.byIndex.length,preview.tracks.length);
for(let i=0;i<preview.tracks.length;i++)assert.equal(report.byIndex[i].index,i);
const count=items=>items.reduce((m,r)=>(m[r.kind]=(m[r.kind]||0)+1,m),{});
const every=[...report.byIndex,...report.archived].filter(a=>a.kind!=='counter');
const matches=report.byIndex.filter(row=>row.comparison&&row.kind!=='counter');
report.summary={reviewed:every.length,reviewedFrames:every.reduce((n,a)=>n+a.n,0),runtimeKinds:count(every),
  archived:report.archived.length,preview:report.byIndex.length,previewKinds:count(report.byIndex),
  comparedToFrozen:matches.length,matchingContacts:matches.filter(a=>a.comparison.equalContact).length,
  matchingTravel:matches.filter(a=>!a.comparison.changes.offset&&!a.comparison.changes.flip).length,
  matchingBodyPrograms:matches.filter(a=>a.kind==='exact'||a.kind==='corrected').length,
  matchingSourceTicks:matches.reduce((n,a)=>n+a.comparison.n,0),
  priorTailFrames:matches.reduce((n,a)=>n+a.comparison.tail,0)};
assert.equal(report.summary.reviewedFrames,preview.summary.frames);
fs.mkdirSync(path.dirname(out),{recursive:true});
fs.writeFileSync(out,JSON.stringify(report,null,2)+'\n');
console.log(report.summary);
