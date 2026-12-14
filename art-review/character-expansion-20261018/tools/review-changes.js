'use strict';
// The historical gallery and the 12/13 comparison use different identifiers.
// Join by profession, side, scene and program key, never by translated names.
window.galleryChanges=(()=>{
 const data=window.GALLERY_DATA,review=window.motionReview,decisions=window.poseDecisions;
 const $=id=>document.getElementById(id), prefix='poses-20261213/';
 const items=new Map(),roles=new Map(),profiles=new Map(),groups=new Map(),byActor=new Map();
 const mark=(el,value)=>el.setAttribute('aria-pressed',String(value));
 const cleanKey=k=>k.replace(/_vs_heavy$/,'').replace(/_far_(ally|enemy)$/,'');
 const asset=path=>prefix+path+(path.endsWith('/infantry/12_enemy.png')?'?v=20261214':path.includes('character-poses-20261213/')?'?v=audit2':'');
 const stem=k=>({'21_ally':'hunapu','23_ally':'hunapu-promoted',eileen:'eileen',eileen_promoted:'eileen-promoted'})[k]||'professions-class-'+k.replace('_','-');
 const hints={
  '12_enemy':'胸前弓弦 · 战斗去帽','13':'向右收步 · 弓梢','21_ally':'弓必杀','23_ally':'背面盾牌 · 弓必杀',
  '1':'投掷衔接','3':'投掷 · 地面投影','4':'命中朝向 · 投掷','5_ally':'翼下碎块 · 投影 · 投掷','5_enemy':'张翼与张颚',
  '6':'向下换步 · 短杆','7':'握持 · 回位 · 投掷','15':'雷电 · 持杖',
  '18_ally':'地图 · 手杖','18_enemy':'正面漂浮','19':'肩部 · 兜帽','20':'搭箭 · 离弦'
 };
 const top=['12_enemy','12_ally','21_ally','23_ally','eileen','eileen_promoted','3_ally','5_ally','1_ally','1_enemy','13_ally','13_enemy'];
 const order=[...new Set([...review.gallery.map(e=>e.key),"21_ally","23_ally"])].sort((a,b)=>(top.includes(a)?top.indexOf(a):100+parseInt(a))-(top.includes(b)?top.indexOf(b):100+parseInt(b))||a.localeCompare(b));
 const sizeOf=act=>act.frames.length+(act.reviewTailFrames?.length||0);
 function record(role,entry,type,ranges,extra={}){
   const id=entry.id,group=entry.profile+'/'+cleanKey(entry.key);
   if(!ranges.length||items.has(id))throw Error('修改清单重复或遗漏 '+id);
   const detail=decisions.notes[id];
   if(!detail)throw Error('缺少说明 '+id);
   const row={id,role,entry,type,detail,ranges,group,...extra};
   items.set(id,row);
   if(!groups.has(group))groups.set(group,[]);
   groups.get(group).push(row);role.rows.push(row);
   if(!profiles.has(entry.profile))profiles.set(entry.profile,[]);
   profiles.get(entry.profile).push(row);
   const actor=data.profiles.find(p=>p.id===entry.profile).actor;
   if(!byActor.has(actor))byActor.set(actor,row);
 }
 for(const k of order){
  const d=review.profiles[k],base=stem(k),role={k,d,name:d.name,hint:hints[k]||hints[parseInt(k)],rows:[]};
  roles.set(k,role);
  const combat=data.actions.filter(a=>a.profile===base+'-battle');
  for(const a of d.actions.filter(a=>a.changed)){
   const act=combat.find(x=>x.key===a.j);
   if(!act||sizeOf(act)!==a.n||act.contactTick!==a.contact||act.fps!==a.fps)throw Error('动作时序不匹配 '+k+' '+a.j);
   // Only the pre-release changes remain. Locate the original recovery
   // cels in each variant, since ordinary and silver bows differ in timing.
   const recovery=k==='20_ally' ? review.tracks[a.index].filter(row=>row[0]>a.contact&&[15,14].includes(row[1])) : [];
   record(role,act,'battle',a.focus,{a,recovery});
  }
  if(k==='21_ally'||k==='23_ally'){
   const advanced=k==='23_ally',v=cinema.versions[+advanced],n=v.frames.length,id=base+'-battle--cinema-bow';
   const entry={id,profile:base+'-battle',name:advanced?'弓必杀 · 破晓贯心':'弓必杀 · 满弓贯击',key:'cinema-bow',context:'battle',ready:true,frames:Array.from({length:n},(_,frame)=>({frame})),fps:v.fps,contactTick:Math.ceil(v.hit*v.fps)-v.from,neededFrames:[],effectIds:[],duration:n/v.fps};
   data.actions.push(entry);
   record(role,entry,'cinema',[[v.release-v.from,entry.contactTick-1]],{v});
  }
  const sheet=d.states.intact.walk;
  if(!sheet.edited)continue;
  for(const e of data.actions.filter(x=>x.profile===base+'-maps-tactical-walk')){
   const spans=[];
   e.frames.forEach((r,i)=>{
    if(!sheet.edited.includes(r.frame))return;
    if(spans.length&&spans.at(-1)[1]===i-1)spans.at(-1)[1]=i;
    else spans.push([i,i]);
   });
   if(!spans.length)continue;
   const still=e.key.startsWith('idle-');
   record(role,e,'map',spans,{sheet,still});
  }
 }
 // Historical deep links must still load the frozen 12/12 poses on both
 // sides, even if the action is no longer in the change queue.
 const restored=new Map(),lookup=new Map(data.actions.map(e=>[e.id,e]));
 for(const [id,{key,index,ranges,tick}] of Object.entries(decisions.restored)){
   const d=review.profiles[key],entry=lookup.get(id),a=d.actions.find(a=>a.index===index);
   if(!entry||items.has(id)||(index!=null&&!a))throw Error('回退动作不匹配 '+id);
   const role={k:key,name:d.name,d};
   restored.set(id,{id,entry,role,ranges,tick,restored:true,type:a?'battle':'map',a,
     sheet:a?null:d.states.intact.walk});
 }
 const counts=decisions.summary;
 if(counts.remaining!==items.size||counts.groups!==groups.size||counts.restored!==restored.size)throw Error('复核清单未同步');
 $('audit-summary').textContent='已复核 '+counts.initial+' 条，完整回退 '+counts.restored+' 条，局部调整 '+counts.narrowed+' 条，原样保留 '+counts.kept+' 条。含共用姿势的距离和目标变体。';
 data.summary.actions=data.actions.length;data.summary.ready=data.actions.filter(e=>e.ready).length;
 const count=fn=>[...items.values()].filter(fn).length;
 $('change-counts').textContent=roles.size+' 组形象　·　战斗及变体 '+count(r=>r.type==='battle')+' 条　·　行走 '+count(r=>r.type==='map'&&!r.still)+' 个方向　·　方向静止 '+count(r=>r.still)+' 项　·　弓必杀 2 段';
 const normalize=s=>s.toLowerCase().replaceAll('飞马','天马').replaceAll('敌方','敌军').replace(/[·\s]/g,'');
 let current=null,type='all',mode='group',filter='',unseen=false,sequence=[],navigate,original=false;
 const requested=new URLSearchParams(location.search).get('action');
 if(items.has(requested)){mode='each';$('change-mode').value=mode}
 const storageKey='character-review.seen.20261213.audit2';
 let seen=new Set();
 try{seen=new Set(JSON.parse(localStorage.getItem(storageKey)||'[]').filter(k=>items.has(k)))}catch{}
 const seenRow=r=>mode==='group'?groups.get(r.group).every(x=>seen.has(x.id)):seen.has(r.id);
 function button(text,handler){
  const el=document.createElement('button');el.textContent=text;el.onclick=handler;return el
 }
 const same=(r,s)=>!!r&&!!s&&(mode==='each'?r.id===s.id:r.group===s.group);
 function go(row){
   if(!row)return;
   navigate(row.id);
   const player=$('review-player'),rect=player.getBoundingClientRect();
   if(rect.top<0||rect.top>innerHeight*.35||rect.bottom>innerHeight+30)player.scrollIntoView({block:'start'});
 }
 function queue(){
   const used=new Set();
   return [...items.values()].filter(r=>{
    if(type!=='all'&&r.type!==type||unseen&&seenRow(r))return false;
    const {role,entry}=r;
    if(filter){
      const text=normalize([role.name,role.d.members.join(' '),role.hint,entry.name,r.detail,r.a?.label].join(' '));
      if(!filter.split(/\s+/).every(word=>text.includes(normalize(word))))return false;
    }
    if(mode==='group'&&used.has(r.group))return false;
    used.add(r.group);return true;
   });
 }
 function refresh(){
   sequence=queue();
   const position=sequence.findIndex(r=>same(r,current)),list=$('change-actors'),scroll=list.scrollTop;
   $('change-browse').dataset.inList=String(position>=0);
   const grouped=new Map();
   for(const row of sequence){if(!grouped.has(row.role))grouped.set(row.role,[]);grouped.get(row.role).push(row)}
   list.replaceChildren();
   for(const [role,rows]of grouped){
    const el=button('',()=>go(rows.find(r=>!seenRow(r))||rows[0]));
    el.className='rev-item';el.dataset.key=role.k;mark(el,current?.role===role);
    const line=document.createElement('span');line.className='rev-item-title';
    const title=document.createElement('strong'),num=document.createElement('small'),hint=document.createElement('span');
    title.textContent=role.name;
    num.textContent=rows.filter(seenRow).length+' / '+rows.length;
    hint.className='hint';hint.textContent=role.hint;
    line.append(title,num);el.append(line,hint);list.append(el);
   }
   if(!grouped.size){const p=document.createElement('p');p.textContent='暂无匹配项，试试切换范围或清空搜索。';p.className='muted';list.append(p)}
   list.scrollTop=scroll;
   const focus=list.querySelector('[aria-pressed=true]');
   if(focus){const l=list.getBoundingClientRect(),f=focus.getBoundingClientRect();if(f.top<l.top||f.bottom>l.bottom)list.scrollTop+=f.top-l.top-5}
   $('change-results').textContent=grouped.size+' 组 · '+sequence.length+' 项';
   $('change-position').textContent=position<0?'共 '+sequence.length+' 项':'第 '+(position+1)+' / '+sequence.length+' 项';
   $('seen-change').disabled=!current;
   const done=current&&seenRow(current);mark($('seen-change'),!!done);

   const size=current&&groups.get(current.group).length;
   const multi=mode==='group'&&size>1;
   $('seen-change').textContent=multi?(done?'本组已看 ✓':'本组已看 × '+size):(done?'已看 ✓':'标为已看');
   $('seen-change').title=multi?'标记同一动作下的全部变体':'只标记当前一条';
   $('prev-change').disabled=$('next-change').disabled=sequence.length===0;
   const choices=$('change-choices');choices.replaceChildren();
   const active=grouped.get(current?.role);
   $('change-relevant').hidden=!active;
   if(active){
    $('change-relevant-name').textContent=current.role.name+' · 本轮修改';
    for(const row of active){
      const size=groups.get(row.group).length,tag=row.type==='map'?'地图 · ':'';
      const name=mode==='group'&&size>1?row.a.label.split(' · ')[0]+' × '+size:row.entry.name;
      const el=button(tag+name,()=>go(row));mark(el,same(row,current));choices.append(el);
    }
   }
 }
 function move(delta){
   const i=sequence.findIndex(r=>same(r,current));
   const n=i>=0?(i+delta+sequence.length)%sequence.length:delta>0?0:sequence.length-1;
   go(sequence[n]);
 }
 $('change-search').oninput=e=>{filter=e.target.value.trim().toLowerCase();refresh()};
 $('change-search').onkeydown=e=>{if(e.key==='Enter')go(sequence[0])};
 $('change-mode').onchange=e=>{mode=e.target.value;refresh()};
 $('only-unseen').onclick=()=>{unseen=!unseen;mark($('only-unseen'),unseen);refresh()};
 $('prev-change').onclick=()=>move(-1);$('next-change').onclick=()=>move(1);
 for(const el of $('change-tabs').children)el.onclick=()=>{type=el.dataset.type;for(const btn of $('change-tabs').children)mark(btn,btn===el);refresh();if(sequence.length&&!sequence.some(r=>same(r,current)))navigate(sequence[0].id)};
 $('seen-change').onclick=()=>{
  if(!current)return;
  const next=sequence[(sequence.findIndex(r=>same(current,r))+1)%sequence.length];
  const done=seenRow(current);
  for(const r of mode==='group'?groups.get(current.group):[current])done?seen.delete(r.id):seen.add(r.id);
  try{localStorage.setItem(storageKey,JSON.stringify([...seen]))}catch{}
  refresh();
  if(unseen&&!done&&sequence.length)go(next&&sequence.includes(next)?next:sequence[0]);
 };
 function files(r){
   if(r.v)return Object.values(cinema.images).map(p=>asset('critical/'+p));
   const d=r.role.d,b=r.sheet||d.b,paths=[b.p,b.q||b.p];
   if(r.a?.stage)paths.push(d.stage.path);
   if(r.a?.j.startsWith('original_'))paths.push(...Object.values(d.clean||{}));
   if(r.sheet?.shadow)paths.push(r.sheet.shadow[0]);
   return [...new Set(paths.map(asset))];
 }
 function pose(r,t,after){
   const {a,role:{d},sheet,entry}=r;
   if(sheet){
     const row=entry.frames[t],at=row.frame;
     return {b:sheet,slot:at,x:entry.origin[0]-sheet.anchor[0]+(row.offset?.[0]||0),y:entry.origin[1]-sheet.anchor[1]+(row.offset?.[1]||0),mirror:!!row.flip,alpha:1,tint:1}
   }
   const row=review.tracks[a.index].findLast(q=>q[0]<=t);
   if(a.stage){
     const s=d.stage,clock=t<a.contact?s.firstTime*(1-t/a.contact):(t-a.contact)/a.fps;
     const layer=s.frames[Math.floor((clock+s.contact)*60+.00001)-s.first];
     if(layer){
       const [slot,prog,h,mirror,alpha]=layer;
       return {b:{w:s.size[0],h:s.size[1],d:1,c:s.columns,p:s.path},slot,x:Math.round((d.enemy?64:176)+(d.enemy?112:-112)*prog)-s.pivot[0],y:h-s.pivot[1],mirror,alpha,tint:1}
     }
   }
   const i=after?5:1,slot=row[i];
   return {b:d.b,slot,x:row[i+1],y:row[i+2],mirror:!!row[i+3],alpha:row[9],tint:row[10],clean:a.j.startsWith('original_')&&d.clean?.[slot]};
 }
 function paint(ctx,r,t,after,blit,imageFor){
   const {b,slot,x,y,mirror,alpha,tint,clean}=pose(r,t,after);
   const tex=imageFor(asset(clean||after&&b.q||b.p)),f=clean?0:slot;
   const crop=[f%b.c*b.w,Math.floor(f/b.c)*b.h,b.w,b.h];
   ctx.save();
   if(r.a){ctx.beginPath();ctx.rect(0,0,256,128);ctx.clip()}
   blit(ctx,tex,crop,[x,y],[b.w/b.d,b.h/b.d],mirror,alpha,tint);ctx.restore();
 }
 function drawCinema(canvas,r,t,after,imageFor){
   if(canvas.width!==640||canvas.height!==360){canvas.width=640;canvas.height=360}
   const images={};
   for(const [id,path]of Object.entries(cinema.images)){
     const im=imageFor(asset('critical/'+path));if(!im)return;
     images[id]=im;
   }
   drawBowReview(canvas,after,r.v,t+r.v.from,images);
 }
 function camera(r,t,detail=false){
   if(r.sheet)return detail?[16,11,32,26]:[9,6,46,35];
   if(!detail){
    // Select one scale and vertical baseline for the *whole* animation.
    // Pan on the authored horizontal path only when the role travels.
    if(!r.camera){
     let l=Infinity,h=-Infinity,u=Infinity,v=-Infinity;
     for(const row of review.tracks[r.a.index]){
       for(const after of [false,true]){
         const at=after?5:1,slot=row[at],x=row[at+1],y=row[at+2],m=row[at+3],art=r.role.d.b;
         const box=(after&&art.newBox||art.box)[slot];
         if(!box)continue;
         const center=r.entry.origin[0]+(r.entry.frames[Math.min(row[0],r.entry.frames.length-1)].offset?.[0]||0);
         const a=x+(m?art.w/art.d-box[2]:box[0]),b=x+(m?art.w/art.d-box[0]:box[2]);
         l=Math.min(l,a-center);h=Math.max(h,b-center);
         u=Math.min(u,y+box[1]);v=Math.max(v,y+box[3]);
       }
     }
     if(r.a.stage){u=Math.min(u,37);v=Math.max(v,128);h=Math.max(57,h);l=Math.min(-57,l)}
     const w=Math.max(82,Math.ceil(h-l+12),Math.ceil((v-u+8)*1.45)),height=Math.ceil(w/1.45);
     r.camera=[Math.round((l+h-w)/2),Math.round((u+v-height)/2),w,height];
    }
    const [x,y,w,h]=r.camera,frame=r.entry.frames[Math.min(t,r.entry.frames.length-1)];
    const center=r.entry.origin[0]+(frame.offset?.[0]||0);
    return [Math.round(center)+x,y,w,h];
   }
   const bounds=[0,1].map(after=>{
     const {b,slot,x,y,mirror}=pose(r,t,after);
     const box=(after&&b.newBox||b.box)?.[slot]||[0,0,b.w/b.d,b.h/b.d];
     let [l,u,h,v]=box;
     if(mirror)[l,h]=[b.w/b.d-h,b.w/b.d-l];
     return [x+l,y+u,x+h,y+v];
   });
   const l=Math.min(...bounds.map(b=>b[0])),u=Math.min(...bounds.map(b=>b[1])),h=Math.max(...bounds.map(b=>b[2])),v=Math.max(...bounds.map(b=>b[3]));
   // A shared crop keeps the direction and offset differences visible.
   const w=Math.max(detail?52:84,Math.ceil(h-l+10),Math.ceil((v-u+8)*1.42));
   const height=Math.ceil(w/1.42);
   return [Math.round((l+h-w)/2),Math.round((u+v-height)/2),w,height]
 }
 function stops(r){
   const row=r.entry,offset=r.v?.from||0;
   if(r.v)return [r.v.release-offset,r.v.release-offset+7,row.contactTick-1];
   if(r.sheet)return [...new Set(row.frames.map(x=>x.frame))].map(slot=>row.frames.findIndex(x=>x.frame===slot));
   const a=r.a;
   const seen=new Set(),result=[];
   for(const [l,h]of r.ranges){
     const starts=[l,...review.tracks[a.index].filter(x=>x[0]>l&&x[0]<=h).map(x=>x[0])];
     for(const t of starts){
       const old=pose(r,t,false),now=pose(r,t,true);
       const id=[old.slot,now.slot,old.mirror,now.mirror,old.x-now.x,old.y-now.y].join(',');
       if(!seen.has(id)){result.push(t);seen.add(id)}
     }
   }
   return result;
 }
 function first(r){
   if(r.restored)return r.tick;
   if(r.id===requested&&r.recovery?.length&&new URLSearchParams(location.search).get('part')==='recovery')return r.recovery[1][0];
   if(r.v)return r.v.release-r.v.from+6;
   const preferred={'12_enemy':20,'5_ally':80,'20_ally':176,'7_ally':175};
   const t=preferred[r.role.k];
   if(!r.sheet&&r.entry.key.includes('javelin'))return 19;
   if(!r.sheet&&r.a.contact!=null&&r.ranges.some(([a,b])=>t>=a&&t<=b))return t;
   const [l,h]=r.ranges[0];return r.sheet?l:Math.floor((l+h)/2);
 }
 function update(r,onseek){
  current=r?.restored?null:r;
  $('change-meta').hidden=$('change-jumps').hidden=$('change-rail').hidden=!r;
  $('change-jumps').replaceChildren();$('change-rail').replaceChildren();
  $('scene').parentElement.hidden=!!r?.v;
  $('dark').parentElement.hidden=!!r?.v;
  if(r)$('motion-player').dataset.revision=r.type;
  else delete $('motion-player').dataset.revision;
  $('export-comment').textContent=r?'本轮可在播放器中查看。历史导出保留制作时的画面。':'导出文件保留制作时的版本。';
  $('pose-comment').textContent=r?'点选帧号可定位。两侧共用机位，按姿势和位置差异去重。':'按源帧列出全部姿势。';
  refresh();
  if(!r)return;
  const {entry,role,v}=r,offset=v?.from||0;
  $('change-title').textContent=role.name+' · '+entry.name;
  $('change-text').textContent=r.restored?
    (r.sheet&&role.k.startsWith('9_')&&entry.key==='walk-up'?'已恢复盾牌随脚步轻微起伏的动作。':
     r.a&&role.k==='17_enemy'?'已恢复向后蓄力的原姿势和抬手时机。':
     r.a&&role.k.startsWith('16_')?'已恢复推掌时长发向前摆动的动作。':
     r.id==='hunapu-battle--original_class_21_normal'?'已撤回两段背身站姿，恢复原来的回跑动作。':
     r.sheet&&role.k.startsWith('12_')?'已撤回拆分双靴的改动，恢复原来的侧身姿势。':'已回退至 12 月 12 日版。')+' 下方可定位原改动帧。':r.detail;
  $('comparison').hidden=!!v;
  mark($('compare-last'),!original);mark($('compare-original'),original);
  $('source-label').textContent=!v&&original?'原作':'上一版';
  $('source-size').textContent=!v&&original?'原作动作参考':'12 月 12 日';
  $('new-label').textContent=r.restored?'当前 · 已回退':'本次修正';
  const archer=role.k==='12_enemy'&&entry.kind==='attack';
  $('ready-state').textContent=r.restored?'与上一版一致':(archer||r.recovery?.length)?'12 月 14 日':'12 月 13 日';
  $('action-note').textContent=r.restored?'两侧按同一时间轴播放。灰段标出已撤回的位置。':v?'仅播放松手至命中前后，按演出原帧编号。':r.sheet?'原地分解行走图格。绿段标出共用修正姿势的帧。':r.a.origin+'。绿段为本轮修改，金色为结算。场景特效沿用对照页演示。';
  const n=sizeOf(entry);
  function marker(type,l,width){
    const el=document.createElement(type);el.style.left=(100*l/n)+'%';el.style.width=(100*width/n)+'%';$('change-rail').append(el);
  }
  $('change-jumps').textContent=r.restored?'已回退位置':'修改位置';
  $('change-rail').classList.toggle('restored',!!r.restored);
  for(const [l,h]of r.ranges){
    marker('i',l,h-l+1);
    const tag='第 '+(l+offset+1)+(l===h?'':'–'+(h+offset+1))+' 帧';
    const el=button(tag,()=>onseek(l));el.dataset.lo=l;el.dataset.hi=h;$('change-jumps').append(el);
  }
  if(r.recovery?.length){
    const [[lo],[mid]]=r.recovery;
    const hi=review.tracks[r.a.index].find(row=>row[0]>mid)[0]-1;
    const el=button('收弓已回退 · 第 '+(lo+1)+'–'+(hi+1)+' 帧',()=>onseek(mid));
    el.dataset.lo=lo;el.dataset.hi=hi;$('change-jumps').append(el);
  }
  if(archer){
    for(const [label,slot] of [['拉弓',5],['松弦',6]]){
      const t=review.tracks[r.a.index].find(row=>row[5]===slot)[0];
      const el=button(label+' · 第 '+(t+1)+' 帧',()=>onseek(t));
      el.dataset.lo=t;el.dataset.hi=review.tracks[r.a.index].find(row=>row[0]>t)[0]-1;
      $('change-jumps').append(el);
    }
  }
  if(entry.contactTick!=null)marker('b',entry.contactTick,1);
 }
 function connect(select,repaint){
  navigate=select;
  $('compare-last').onclick=()=>{original=false;repaint()};
  $('compare-original').onclick=()=>{original=true;repaint()};
 }
 function range(t){
   for(const el of $('change-jumps').children)mark(el,t>=Number(el.dataset.lo)&&t<=Number(el.dataset.hi));
 }
 return {items,restored,roles,profiles,byActor,files,pose,paint,drawCinema,camera,stops,first,connect,update,range,
   isOriginal:()=>original,current:()=>current,summary:()=>({roles:roles.size,entries:items.size,groups:groups.size,restored:restored.size})};
})();
