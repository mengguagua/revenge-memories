// Reconcile every row in the initial checklist with the frozen 12/12 game
// and the current runtime. The archived review is offline, never a game input.
'use strict';
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {PNG}=require('pngjs');
module.exports=function({out,review,rows,gallery,actors,groups}){
 const load=p=>fs.readFileSync(path.resolve(out,p),'utf8');
 const readReview=p=>JSON.parse(load(p+'/review.js').trim().replace(/^window.motionReview=/,'').replace(/;$/,''));
 const before=readReview('../continuity-20261212'),initial=readReview('audit/initial');
 const manifest=JSON.parse(load('../../../actual/data/character_poses_20261213.json'));
 const previous=load('audit/initial/changes.csv').trim().split(/\r?\n/).slice(1).map(line=>{
   const fields=line.slice(1,-1).split('","');
   assert.equal(fields.length,9);
   return fields[7];
 });
 const changed=new Map(rows.map(row=>[row.id,row]));
 const shared=new Map(gallery.actions.map(a=>[a.id,a]));
 const inspected=new Map(),restored={},log=[];
 const summary={initial:previous.length,restored:0,narrowed:0,kept:0,remaining:rows.length,groups:groups.size,
   checkedTicks:0,checkedCells:0,checkedMaps:0};
 const res=p=>'res://'+path.relative(path.resolve(out,'../../../actual'),path.resolve(out,p));
 const readImage=p=>PNG.sync.read(fs.readFileSync(path.resolve(out,p)));
 // Compare full RGBA cells. Also detect the cases where the same slot
 // was partly restored (e.g. shadow remains, rider was reverted).
 function checkSheet(k,a,old,base){
   assert.equal(a.p,base.q||base.p);
   assert.equal(res(a.q||a.p),manifest.replacements[res(a.p)]||res(a.p));
   const touched=new Set();
   if(!old.q){assert(!a.q);return touched}
   const p=readImage(a.p), q=a.q?readImage(a.q):p;
   const first=readImage('audit/initial/atlases/'+old.q.split('character-poses-20261213/')[1]);
   assert.equal(q.width,p.width);assert.equal(q.height,p.height);
   const slots=[];
   for(let n=0;n<a.f;n++){
     let delta=false,revision=false;
     const x=(n%a.c)*a.w,y=Math.floor(n/a.c)*a.h;
     for(let row=y;row<y+a.h;row++){
       const from=(row*p.width+x)*4,to=from+a.w*4,part=q.data.subarray(from,to);
       if(!part.equals(p.data.subarray(from,to)))delta=true;
       if(!part.equals(first.data.subarray(from,to)))revision=true;
     }
     if(delta)slots.push(n);
     if(revision)touched.add(n);
     summary.checkedCells++;
   }
   assert.deepEqual(slots,[...(a.edited||[])].sort((a,b)=>a-b),k);
   return touched;
 }
 for(const [k,d] of Object.entries(review.profiles)){
   const base=before.profiles[k],old=initial.profiles[k];
   const prefix=actors[k]||'professions-class-'+k.replace('_','-');
   const diff=d.b?checkSheet(k,d.b,old.b,base.b):new Set();
   for(const a of d.actions){
     const src=base.actions.find(x=>x.index===a.index),first=old.actions.find(x=>x.index===a.index);
     for(const prop of ['j','n','fps','contact'])assert.equal(src[prop],a[prop]);
     const seq=review.tracks[a.index],orig=before.tracks[a.index],draft=initial.tracks[a.index];
     let i=0,j=0,z=0,narrow=false;
     for(let t=0;t<a.n;t++){
       if(seq[i+1]?.[0]===t)i++;
       if(orig[j+1]?.[0]===t)j++;
       if(draft[z+1]?.[0]===t)z++;
       const [,f,x,y,m,dx,dy,alpha,tint]=orig[j],u=seq[i],v=draft[z];
       assert(u[1]===f&&u[2]===x+dx&&u[3]===y+dy&&u[4]===m&&u[9]===alpha&&u[10]===tint,k+' '+t);
       if(!a.changed&&first.changed){
         assert(u[5]===f&&u[6]===u[2]&&u[7]===u[3]&&u[8]===m&&!d.b.edited?.includes(f),k+' '+a.j+' '+t);
       }
       if(diff.has(u[5])||u[5]!==v[5]||u[6]!==v[6]||u[7]!==v[7]||u[8]!==v[8])narrow=true;
       summary.checkedTicks++;
     }
     if(!first.changed){assert(!a.changed);continue}
     const id=gallery.actions.find(e=>e.profile===prefix+'-battle' && e.key===a.j).id;
     inspected.set(id,{key:k,index:a.index,ranges:first.focus,narrow});
   }
   const sheet=d.states.intact.walk,orig=old.states.intact.walk;
   const mapDiff=checkSheet(k,sheet,orig,base.states.intact.walk);
   if(!orig.edited)continue;
   for(const entry of gallery.actions.filter(a=>a.profile===prefix+'-maps-tactical-walk')){
     const ranges=[];let narrow=false;
     entry.frames.forEach(({frame},i)=>{
       if(!orig.edited.includes(frame))return;
       if(mapDiff.has(frame))narrow=true;
       if(!changed.has(entry.id))assert(!sheet.edited?.includes(frame),entry.id);
       if(ranges.at(-1)?.[1]===i-1)ranges.at(-1)[1]=i;else ranges.push([i,i]);
     });
     if(ranges.length)inspected.set(entry.id,{key:k,ranges,narrow});
     if(entry.key.startsWith('walk-'))summary.checkedMaps++;
   }
 }
 for(const row of rows.filter(r=>r.kind==='cinema'))inspected.set(row.id,{key:row.key,ranges:[],narrow:false});
 assert.deepEqual(new Set(inspected.keys()),new Set(previous));
 assert(rows.every(r=>inspected.has(r.id)));
 const sample={
   'professions-class-12-ally-maps-tactical-walk--walk-right':45,
   'hunapu-battle--original_class_21_normal':139,
   'professions-class-9-ally-maps-tactical-walk--walk-up':20,
   'professions-class-16-ally-battle--class_16_ally_item_23':79,
   'professions-class-17-enemy-battle--original_class_17_enemy_normal':84
 };
 for(const id of previous){
   const {key,index,ranges,narrow}=inspected.get(id),current=changed.get(id);
   const status=current?(narrow?'narrowed':'kept'):'restored';
   summary[status]++;
   if(!current){
     assert(shared.has(id));assert(narrow);
     restored[id]={key,index,ranges,tick:sample[id]??ranges[0][0]};
   }
   log.push({id,key,status,initial:ranges.map(([l,h])=>[l+1,h+1]),current:current?.frames||''});
 }
 for(const id of Object.keys(sample))assert(restored[id],id);
 assert.equal(summary.restored+summary.remaining,summary.initial);
 assert.equal(summary.checkedTicks,review.summary.shownTicks);
 assert.equal(summary.checkedMaps,80);
 fs.writeFileSync(path.join(out,'checks/rollback.json'),JSON.stringify({summary,log},null,2)+'\n');
 console.log(summary);
 return {summary,restored};
};
