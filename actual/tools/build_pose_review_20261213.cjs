// Rebuild both the runtime overlay and the offline player from the same list.
// The previous review is a frozen input: q and dx/dy are already in that game.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'), out=path.resolve(root,'../art-review/character-expansion-20261018/poses-20261213');
const read=p=>JSON.parse(fs.readFileSync(path.join(out,p+'.json')));
const write=(p,data)=>fs.writeFileSync(p,JSON.stringify(data,null,2)+'\n');
const file=p=>path.resolve(root,p.slice(6)),res=p=>'res://'+path.relative(root,path.resolve(out,p));
const db=require('../data/animation_runtime/reviewed.json').metadata.battle;
const baseline=read('checks/baseline');
const all={replacements:{},tracks:{},extended:{}}, notes={},map=read('map'), gallery=[], checked=new Set();
for(const src of ['infantry','caster','mounted','map']){
 const m=src==='map'?map:read(src);
 if(src!=='map'){Object.assign(notes,m.notes);m.checked.forEach(k=>checked.add(k))}
 for(const field of Object.keys(all))for(const [k,v]of Object.entries(m[field]||{})){
  assert(!Object.hasOwn(all[field],k),k);all[field][k]=v
 }
}
const skin=p=>all.replacements[p]||p;
const summary={...baseline.summary,changedActions:0,uniqueAttacks:0,changedProfiles:0,displayTicks:0,shownTicks:0,changedMapProfiles:0,added:0,revised:0,steps:0,combatAtlases:0,mapAtlases:0};
const profileTracks=new Set(),programs=new Set(),targets=new Set(),inventory=[],ledger=[],overflow=[];
const raw=fs.readFileSync(path.join(out,'../continuity-20261212/review.js'),'utf8');
const {profiles,tracks}=JSON.parse(raw.trim().replace('window.motionReview=','').replace(/;$/,''));
const rgba=p=>PNG.sync.read(fs.readFileSync(file(p)));
function register(k,a,kind){
 const source=res(a.q||a.p),target=skin(source);
 a.p=path.relative(out,file(source));delete a.q;
 assert(fs.existsSync(file(source)),source);
 if(target===source)return;
 targets.add(target);a.q=path.relative(out,file(target));
 const p=rgba(source),q=rgba(target),n=kind==='battle'?all.extended[k]||a.f:a.f;
 assert.equal(p.width,q.width);assert.equal(q.width,a.c*a.w);assert(q.height>=Math.ceil(n/a.c)*a.h);
 const bytes=fs.statSync(file(target)).size;
 const log={key:k,kind,source,target,dimensions:[q.width,q.height],bytes,added:[],revised:[]};
 if(bytes>=50000)log.reason='无损保留整套动作图集、透明轮廓及原有像素密度，游戏按同一张图集的原列数选取姿势。';
 if(kind==='battle'){summary.combatAtlases++;a.newBox={...a.box}}
 else summary.mapAtlases++;
 for(let f=0;f<n;f++){
  let x0=f%a.c*a.w,y0=Math.floor(f/a.c)*a.h;
  let minX=a.w,minY=a.h,maxX=0,maxY=0,prev=0,delta=0;
  for(let i=0;i<a.h;i++)for(let j=0;j<a.w;j++){
   const l=4*((y0+i)*p.width+x0+j),was=(p.data[l+3]||0)>15,now=q.data[l+3]>15;
   if(was)prev++;
   if(now){minX=Math.min(minX,j);minY=Math.min(minY,i);maxX=Math.max(maxX,j+1);maxY=Math.max(maxY,i+1)}
   if(was!==now||was&&q.data.readUInt32BE(l)!==p.data.readUInt32BE(l))delta++;
  }
  if(delta){
    assert(maxX>0,k+' empty '+f);
    log[prev?'revised':'added'].push(f);
    if(kind==='battle'){a.newBox[f]=[minX,minY,maxX,maxY].map(x=>x/a.d);summary[prev?'revised':'added']++}
    else summary.steps++;
  }
 }
 a.edited=[...log.revised,...log.added];
 inventory.push(log);assert(a.edited.length>0,target);
}
function stage(d,a,t){
 if(!a.stage)return false;
 const s=d.stage,clock=t<a.contact?s.firstTime*(1-t/a.contact):(t-a.contact)/a.fps;
 return !!s.frames[Math.floor((clock+s.contact)*60+.00001)-s.first]
}
for(const [k,d] of Object.entries(profiles)){
 const info={key:k,name:d.name,changes:0,actions:d.actions.length};
 d.mapNote=map.notes[k];d.note=notes[k];
 for(const state of Object.values(d.states))for(const name of ['walk','idle'])register(k,state[name],name);
 if(d.mapNote)summary.changedMapProfiles++;
 if(d.b){
  assert(checked.has(k),k);
  register(k,d.b,'battle');
  d.sourceId=db[k].reviewed_class_id;
  const oam=db[k].source_oam_frame_count,shift=db[k].oam_flip_origin_offset||[0,0];
  for(const a of d.actions){
    const b=baseline.byIndex[a.index], program=b.program;
    assert.equal(b.profile,k);assert.equal(b.j,a.j);assert.equal(b.n,a.n);
    const art=a.counter?d.counter:d.b, spans=all.tracks[program]||[];
    if(spans.length){
     programs.add(program);
     assert(!a.counter);assert(!['idle','miss','hit','exit'].includes(a.j));
     for(const [j,[lo,hi,f]] of spans.entries()){
      assert(lo>=0&&lo<=hi&&hi<a.n&&(!j||lo>spans[j-1][1]),program+' '+lo);
      assert(f>=0&&f<(all.extended[k]||art.f)&&(art.newBox?.[f]||art.box[f]),program+' #'+f)
     }
    }
    const rows=tracks[a.index],next=[],ranges=[];let ri=0,last='',changed=0;
    for(let i=0;i<a.n;i++){
     if(rows[ri+1]?.[0]===i)ri++;
     const [,f,x,y,mirror,dx,dy,alpha,tint]=rows[ri];
     const span=spans.find(r=>r[0]<=i&&r[1]>=i);
     const slot=span?.[2]??f,face=span?.[3]==null?mirror:+(span[3]!==d.enemy);
     const shiftCount=+(face&&slot<oam)-+(mirror&&f<oam);
     const px=x+dx,py=y+dy,nx=px+shiftCount*shift[0]+(span?.[4]||0),ny=py+shiftCount*shift[1]+(span?.[5]||0);
     const record=[f,px,py,mirror,slot,nx,ny,face,alpha,tint],signature=record.join(',');
     if(signature!==last)next.push([i,...record]);last=signature;
     if(!(f!==slot||face!==mirror||px!==nx||py!==ny||art.edited?.includes(f))||stage(d,a,i)||alpha===0)continue;
     const box=art.newBox?.[slot]||art.box?.[slot];assert(box,k+' empty '+slot);
     let [l,t,r,bot]=box;if(face)[l,r]=[art.w/art.d-r,art.w/art.d-l];
     if(nx+l<0||nx+r>256||ny+t<0||ny+bot>128)overflow.push({k,j:a.j,i,slot,box:[nx+l,ny+t,nx+r,ny+bot]});
     if(!ranges.length||ranges.at(-1)[1]<i-1)ranges.push([i,i]);else ranges.at(-1)[1]=i;
     changed++;
    }
    tracks[a.index]=next;a.focus=ranges;a.changed=changed>0;a.count=changed;
    a.origin=b.label;a.detail=b.detail;
    if(changed){summary.changedActions++;info.changes++;profileTracks.add(k+'/'+a.j.replace(/_vs_heavy$/,'').replace(/_far_(enemy|ally)$/,''))}
    summary.shownTicks+=a.n;summary.displayTicks+=changed;
    ledger.push({k,j:a.j,index:a.index,program,baseline:b.kind,contact:a.contact,frames:a.n,changed,ranges})
  }
  if(info.changes)summary.changedProfiles++;
 }
 if(info.changes||d.mapNote)gallery.push(info)
}
summary.uniqueAttacks=profileTracks.size;summary.changedKeys=gallery.length;
assert.equal(programs.size,Object.keys(all.tracks).length);
assert.equal(targets.size,Object.keys(all.replacements).length);
assert.equal(overflow.length,0,JSON.stringify(overflow.slice(0,2)));
console.log(summary,'overflow',overflow.length,overflow.slice(0,3));
write(path.join(out,'checks/atlases.json'),inventory);
write(path.join(out,'checks/library.json'),{summary,overflow,ledger});
write(path.join(root,'data/character_poses_20261213.json'),all);
fs.writeFileSync(path.join(out,'review.js'),'window.motionReview='+JSON.stringify({profiles,tracks,summary,gallery})+';\n');
