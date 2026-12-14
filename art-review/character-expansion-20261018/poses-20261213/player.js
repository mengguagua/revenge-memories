'use strict';
const $=id=>document.getElementById(id);
const {profiles,tracks,summary,gallery}=window.motionReview;
const fps=60.0988, heroKeys=['21_ally','eileen','23_ally','eileen_promoted'];
const nav=[
 ['弓弦与短发','12_enemy','battle',20],['雷电持杖','15_enemy','battle',80,6],
 ['兜帽与肩部','19_enemy','battle',50],['俯冲轮廓','5_ally','battle',80],
 ['骑士朝向','4_ally','battle',194],['大骑士回位','7_ally','battle',346],
 ['弓骑离弦','20_ally','battle',176],['骸翼兽收翼','5_enemy','battle',2],
 ['天马投影','3_ally','map',32,0],['地图杖身','18_ally','map',32,3],
 ['收步弓梢','13_ally','map',32,0],['裂目兽漂浮','18_enemy','map',32,4]
];
const pick={'12_enemy':[0,20,38]};
const stateNames={intact:'完整',broken:'破损','fire-broken':'火核破损','life-broken':'生命核心破损','both-broken':'双核破损'};
const routes=['向右行走','向右行走 · 游戏 3 倍速','右转下再向左','向上行走','向下行走','向左行走','原地待机'];
const selected=($el,yes)=>$el.setAttribute('aria-pressed',String(yes));
const on=id=>$(id).getAttribute('aria-pressed')==='true';
const option=(el,text,val)=>el.appendChild(new Option(text,val));
const add=(container,name,fn)=>{const button=document.createElement('button');button.textContent=name;button.onclick=fn;container.appendChild(button);return button};
let images={},ticket=0,ready=false,playing=true,rate=.5,pos=0,current=0,last=0,spots=[],rows=[],slice,extent;
let key,profile,mapMode,action,mapState,total,frequency,cut,route,sampleTimes;
const cache=new Map();
function loadImage(src){
 if(!cache.has(src)){
  const img=new Image();
  cache.set(src,new Promise((resolve,reject)=>{img.onload=()=>resolve(img);img.onerror=()=>{cache.delete(src);reject(Error(src))};img.src=src.endsWith('/infantry/12_enemy.png')?src+'?v=20261214':src}));
  if(cache.size>6) cache.delete(cache.keys().next().value);
 }
 return cache.get(src);
}
function drawSprite(ctx,img,a,f,x,y,flip,z,alpha=1,shade=1){
 const w=a.w,h=a.h,c=a.c,dx=w*z/a.d,dy=h*z/a.d;
 ctx.save();ctx.globalAlpha=Math.max(0,Math.min(1,alpha));
 if(shade!==1)ctx.filter='brightness('+shade+')';
 ctx.translate(Math.round(x)+(flip?dx:0),Math.round(y));
 if(flip)ctx.scale(-1,1);
 ctx.drawImage(img,(f%c)*w,Math.floor(f/c)*h,w,h,0,0,dx,dy);ctx.restore();
}
async function reference(id,k){
 const a=profiles[k].b,img=await loadImage(a.p),c=$(id),ctx=c.getContext('2d'),box=a.box[a.rest];
 ctx.imageSmoothingEnabled=false;
 drawSprite(ctx,img,a,a.rest,42-(box[0]+box[2]),74-2*box[3],false,2);
}
function showError(err){$('alert').hidden=false;$('alert').textContent='素材加载失败，请保持对照目录与游戏工程的相对位置。'+err.message}
reference('hero','10_ally').catch(showError);reference('heroine','eileen').catch(showError);
function options(){
 const keys=Object.keys(profiles);
 for(const [name,group] of [['主角',heroKeys],['盟军与护送队员',keys.filter(k=>!profiles[k].enemy&&!heroKeys.includes(k))],['敌军',keys.filter(k=>profiles[k].enemy&&!profiles[k].mechanical)],['机械傀儡',keys.filter(k=>profiles[k].mechanical)]]){
  const g=document.createElement('optgroup');g.label=name;
  if(group!==heroKeys)group.sort((a,b)=>parseInt(a)-parseInt(b));
  for(const k of group){
   const p=profiles[k],names=p.members.filter(n=>n!==p.name);
   option(g,p.name+(names.length?' · '+names.join('、'):''),k);
  }
  $('actor').appendChild(g);
 }
 for(const [label,k,scene,t,r]of nav)add($('presets'),label,()=>choose(k,scene,t,r,label));
 $('s1').textContent=summary.revised+' 格修补 · '+summary.added+' 格补姿势';
 $('s2').textContent=summary.mapAtlases+' 组 · '+summary.steps+' 格修正';
 $('coverage').textContent='本页可选 '+summary.preview+' 条战斗身体动作，其中 '+summary.changedActions+' 条能看到本轮修改，包含远近距离、对重甲和反应等共用画面的变体。共涉及 '+summary.changedProfiles+' 组战斗形象。地图另有 60 种角色或状态、420 个播放选项。';
 for(const g of gallery){
   const k=g.key,d=profiles[k],row=$('numbers').insertRow(),a=d.actions.findIndex(a=>a.changed);
   add(row.insertCell(),d.name,()=>{choose(k,a>=0?'battle':'map',a>=0?d.actions[a].focus[0][0]:24,a>=0?a:mapRoute(d),'清单');$('presets').scrollIntoView({block:'start'})});
   row.insertCell().textContent=d.b?'职业 '+d.sourceId+' · '+(d.enemy?'敌':'盟'):'地图';
   row.insertCell().textContent=d.note||'沿用上一版';
   row.insertCell().textContent=d.mapNote||'沿用上一版';
 }
}
function mapRoute(d){
 const a=d.states.intact.walk;
 return [['right',0],['down',4],['up',3],['left',5]].find(([dir])=>a.cycles[dir].frames.some(f=>a.edited?.includes(f)))?.[1]||0;
}
function setScenes(mode){
 const el=$('scene'),p=profiles[$('actor').value];el.replaceChildren();
 if(p.b)option(el,'战斗场景','battle');
 for(const s in p.states)option(el,'战术地图'+(p.mechanical?' · '+stateNames[s]:''),'map-'+s);
 el.value=mode==='battle'&&p.b?'battle':'map-intact';
}
function setActions(index=0){
 const el=$('action'),p=profiles[$('actor').value];el.replaceChildren();
 if($('scene').value==='battle')p.actions.forEach((a,i)=>option(el,(a.changed?'● ':'')+a.label,i));
 else {
   const a=p.states[$('scene').value.slice(4)].walk;
   const dirs=[['right'],['right'],['right','down','left'],['up'],['down'],['left'],[]];
   routes.forEach((s,i)=>option(el,(dirs[i].some(dir=>a.cycles[dir].frames.some(f=>a.edited?.includes(f)))?'● ':'')+s,i));
 }
 el.selectedIndex=index;
}
function choose(k,scene,t,r=0,label=''){
 $('actor').value=k;setScenes(scene);setActions(r);
 openClip(t,label);
}
function hud(){
 $('play').textContent=playing?'暂停':'播放';
 for(const b of $('rates').children)selected(b,+b.dataset.rate===rate);
}
function seek(t,pause=true){
 if(pause)playing=false;
 if(on('focus')&&(t<slice[0]||t>slice[1])){
  selected($('focus'),false);extent=bounds();
 }
 pos=Math.max(0,Math.min(total-1,t));current=Math.floor(pos);last=0;hud();paint();
}
function cycle(c,t){
 let n=t%c.ticks.reduce((a,b)=>a+b,0);
 for(let i=0;i<c.frames.length;i++){if(n<c.ticks[i])return c.frames[i];n-=c.ticks[i]}
 return c.frames[0];
}
function mapPose(frame,after){
 const mech=profile.mechanical,steps=mech?4:16;
 const hold=24,t=frame-hold,moveFrames=4*steps,walk=route!==6&&t>=0&&t<moveFrames;
 const unit=mech?4:1,travel=route===6?0:Math.max(0,Math.min(64,(t+1)*unit));
 let x=0,y=0,dir='right';
 if(route===2){
   x=Math.min(32,travel)-Math.max(0,travel-48);y=Math.min(16,Math.max(0,travel-32));
   dir=travel<=32?'right':travel<=48?'down':'left';
 }else if(route===3||route===4){dir=route===3?'up':'down';y=(route===3?-1:1)*travel}
 else{x=(route===5?-1:1)*travel;dir=route===5?'left':'right'}
 const a=walk?mapState.walk:mapState.idle;
 const phase=Math.floor(sampleTimes[frame]*fps+.00001);
 const at=walk?cycle(a.cycles[dir],mech?Math.floor(t/2)*a.cycles[dir].ticks[0]:2*t):cycle(a.cycle,phase);
 const base=a.base?.[at],origin=base?[base[0]-8,base[1]-16]:a.origin;
 return {a,at,x:x-Math.ceil(origin[0]-.5),y:y-Math.ceil(origin[1]-.5),flip:!!a.flip,base:base||a.anchor,walk};
}
function battlePose(frame,after){
 const data=rows[frame], [at,x,y,flip]=data.slice(after?5:1,after?9:5),alpha=data[9],tint=data[10],a=action.counter?profile.counter:profile.b;
 if(action.stage){
   const s=profile.stage,clock=frame<action.contact?s.firstTime*(1-frame/action.contact):(frame-action.contact)/action.fps;
   const row=s.frames[Math.floor((clock+s.contact)*60+.00001)-s.first];
   if(row){
    const [slot,prog,height,mirror,opacity]=row;
    return {a:{w:s.size[0],h:s.size[1],d:1,c:s.columns,p:s.path},at:slot,x:Math.round((profile.enemy?64:176)+(profile.enemy?112:-112)*prog)-s.pivot[0],y:height-s.pivot[1],flip:mirror,alpha:opacity,stage:true};
   }
 }
 const clean=action.j.startsWith('original_')&&profile.clean?.[at];
 return {a,at,x,y,flip,alpha,tint,clean};
}
function bounds(){
 const b=[Infinity,Infinity,-Infinity,-Infinity];
 const [first,end]=on('focus')?slice:[0,total-1];
 for(let i=first;i<=end;i++)for(const after of [false,true]){
  const {a,x,y,at,flip}=mapMode?mapPose(i,after):battlePose(i,after);
  const boxes=after&&a.newBox||a.box;if(boxes&&!boxes[at])continue;
  let [left,top,right,bottom]=boxes?.[at]||[0,0,a.w/a.d,a.h/a.d];
  if(flip)[left,right]=[a.w/a.d-right,a.w/a.d-left];
  b[0]=Math.min(b[0],x+left);b[1]=Math.min(b[1],y+top);
  b[2]=Math.max(b[2],x+right);b[3]=Math.max(b[3],y+bottom);
 }
 if(!Number.isFinite(b[0]))return [0,0,256,128];
 return [b[0],mapMode?b[1]:Math.max(0,b[1]),b[2],mapMode?b[3]:Math.min(b[3]+1,128)];
}
function draw(after){
 const canvas=$(after?'after':'before'),ctx=canvas.getContext('2d'),dpr=window.devicePixelRatio||1;
 const w=Math.round(canvas.clientWidth*dpr),h=Math.round(canvas.clientHeight*dpr);
 if(!w||!h)return;
 if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
 ctx.imageSmoothingEnabled=false;
 const pose=mapMode?mapPose(current,after):battlePose(current,after);
 const {a,at,x,y,flip,alpha,tint,clean}=pose;
 const light=$('bg').value==='light',grid=$('bg').value==='grid';
 const paper=light?'#e2dfd1':'#293c45';
 ctx.fillStyle=paper;ctx.fillRect(0,0,w,h);
 const [l,t,r,b]=extent, fit=Math.min((w-14)/(r-l+3),(h-14)/(b-t+4));
 // For a long run on a small screen let the shared camera follow the
 // pair, leaving enough room for the larger silhouette in either version.
 const pair=[false,true].map(v=>mapMode?mapPose(current,v):battlePose(current,v));
 const visible=pair.map(({a,at,x,y,flip},i)=>{
    let [left,top,right,bot]=(i&&a.newBox||a.box)?.[at]||[0,0,a.w/a.d,a.h/a.d];
    if(flip)[left,right]=[a.w/a.d-right,a.w/a.d-left];
    return [x+left,y+top,x+right,y+bot];
 });
 const union=[Math.min(...visible.map(p=>p[0])),Math.min(...visible.map(p=>p[1])),Math.max(...visible.map(p=>p[2])),Math.max(...visible.map(p=>p[3]))];
 const auto=Math.min(mapMode?10:7,Math.max(1,Math.floor(fit),Math.min(3,Math.floor(Math.min((w-12)/(union[2]-union[0]+2),(h-14)/(b-t+4))))));
 const z=Number($('zoom').value)||auto;
 // A shared camera follows the original trajectory only if the requested scale
 // is wider than this window. Never center each side independently.
 
 let cx=(l+r)/2,cy=(t+b)/2;
 if((r-l+3)*z>w|| (b-t+4)*z>h){
  if((r-l+3)*z>w)cx=(union[0]+union[2])/2;
  if((b-t+4)*z>h)cy=Math.min(b-h/(2*z)+3,(union[1]+union[3])/2);
 }
 const X=Math.round(w/2-cx*z),Y=Math.round(h/2-cy*z);
 if(grid){
   ctx.fillStyle='#ffffff11';
   for(let x=X%(16*z);x<w;x+=16*z)ctx.fillRect(x,0,1,h);
   for(let y=Y%(16*z);y<h;y+=16*z)ctx.fillRect(0,y,w,1);
 }
 const ground=Y+(mapMode?y+Math.round(pose.base[1]):128)*z;
 if(on('line')){
   ctx.fillStyle=light?'#544e3a14':'#101c222c';ctx.fillRect(0,ground,w,h-ground);
   ctx.fillStyle=light?'#50482b55':'#a8c4c95c';ctx.fillRect(0,ground,w,Math.max(1,dpr));
   if(mapMode)for(let n=X%(16*z);n<w;n+=16*z)ctx.fillRect(n,ground,1,Math.max(4,1.2*z));
 }
 ctx.save();
 if(!mapMode){ctx.beginPath();ctx.rect(X,Y,256*z,128*z);ctx.clip()}
 const px=X+x*z,py=Y+y*z;
 if(mapMode&&a.shadow){
  const [src,[sw,sh],[ox,oy],opacity]=a.shadow;
  ctx.globalAlpha=opacity;ctx.drawImage(images[src],Math.round(px+z*(pose.base[0]+ox-sw/2)),Math.round(py+z*(pose.base[1]+oy-sh/2)),sw*z,sh*z);ctx.globalAlpha=1;
 }
 const src=clean||(after&&a.q)||a.p;
 drawSprite(ctx,images[src],a,clean?0:at,px,py,flip,z,alpha,tint);
 ctx.restore();
 $(after?'newPose':'oldPose').textContent=(pose.stage?'替换姿势 ':mapMode&&!pose.walk?'待机 ':'姿势 ')+at+'　·　'+z+'×';
}
function paint(){
 if(!ready)return;
 draw(false);draw(true);
 for(const b of $('film').children)selected(b,current===Number(b.dataset.frame));
 $('seek').value=current;$('seek').style.setProperty('--at',(100*current/Math.max(1,total-1))+'%');
 $('frame').textContent='第 '+(current+1)+' / '+total+' 帧';
 $('clock').textContent=sampleTimes[current].toFixed(3)+' / '+sampleTimes[total].toFixed(3)+' 秒';
 $('mark').textContent=mapMode?(route===6?'待机循环':(current<24?'起步前':current<total-24?'移动中':'回到待机')):cut==null?'反应动作':'结算 · 第 '+(cut+1)+' 帧';
}
function controls(t,label){
 const name=profile.name;
 $('targets').replaceChildren();$('markers').replaceChildren();
 const jump=(s,f)=>add($('targets'),s,()=>seek(f));
 const mark=(l,h,isCut)=>{const end=Math.max(total-1,1);const m=document.createElement(isCut?'b':'i');m.style.left=100*l/end+'%';if(!isCut)m.style.width=100*(h-l)/end+'%';$('markers').append(m)};
 const ranges=mapMode?[]:action.focus||[];
 for(const [l,h]of ranges)mark(l,h,false);
 if(cut!=null)mark(cut,cut,true);
 spots=[];
 if(mapMode){
   const a=mapState.walk,dirs=[['right'],['right'],['right','down','left'],['up'],['down'],['left'],[]][route];
   const has=dirs.some(dir=>a.cycles[dir].frames.some(f=>a.edited?.includes(f)));
   $('title').textContent=name+' · '+routes[route]+(has?'':' / 沿用上一版');
   $('desc').textContent=has?profile.mapNote:'此方向或待机姿势保持原样。'+(profile.mapNote?' 可切换到其他方向查看修改。':'');
   $('origin').textContent='地图按同一段移动距离和步态时钟重放。';
   $('scope').textContent='起步和停步各保留 24 帧。三倍速只改变走完路径所需的时间。';
   if(route!==6){jump('起步',24);jump('换步',24+(profile.mechanical?2:8));jump('停步',total-24);spots=[[17,total-15]]}
 }else{
   $('title').textContent=name+' · '+action.label+(action.changed?'':' / 沿用上一版');
   let desc=profile.note;
   if(action.j.includes('javelin')&&action.changed)desc='投掷动作与飞行画面接上，收势时回到原待机。';
   if(['idle','miss','hit','exit'].includes(action.j)&&action.changed)desc=key==='12_enemy'?'待机和反应共用去帽后的棕色短发。':'共用修正后的持弓画面，反应节奏保持原样。';
   $('desc').textContent=action.changed?desc:profile.note?'此动作沿用上一版，带 ● 的条目可查看本次修改。':profile.mapNote?'战斗姿势沿用上一版，可切到战术地图查看修改。':'此角色沿用上一版。';
   $('origin').textContent='动作基线 · 职业 '+profile.sourceId+' · '+action.origin+'。'+action.detail;
   $('scope').textContent='绿色标记为本轮有画面变化的帧，金色为结算。这里只重放身体动作。';
   for(const [l,h]of ranges){
    const start=Math.max(0,l-10),end=Math.min(total-1,h+10);
    if(spots.length&&start<=spots.at(-1)[1])spots.at(-1)[1]=end;
    else spots.push([start,end]);
   }
   for(const [n,[l,h]]of ranges.slice(0,3).entries())jump('第 '+(l+1)+(h===l?'':'–'+(h+1))+' 帧',l);
   if(cut!=null)jump('结算 · '+(cut+1),cut);
   if(!spots.length&&cut!=null)spots.push([Math.max(0,cut-28),Math.min(total-1,cut+21)]);
 }
 slice=spots.find(s=>t>=s[0]&&t<=s[1])||spots[0]||[0,total-1];
 $('focus').hidden=!spots.length||(spots.length===1&&slice[0]===0&&slice[1]===total-1);
 const isSegment=label&&spots.length&&(slice[0]>0||slice[1]<total-1);
 selected($('focus'),!!isSegment);
 for(const btn of $('presets').querySelectorAll('button'))selected(btn,label===btn.textContent);
 $('seek').max=total-1;
}
// At each stop lock both crops to the same world-space rectangle. Include every
// distinct changed hold before falling back to evenly spaced samples.
function keyFrames(){
 if(mapMode)return route===6?[0,10,20,30,40]:profile.mechanical?[24,26,28,30,32]:[24,32,40,48,56];
 if(profile.actions[0]===action&&pick[key])return [...pick[key]];
 const focus=action.focus||[];
 let q=tracks[action.index].map(r=>r[0]).filter(t=>focus.some(([l,h])=>l<=t&&t<=h));
 if(!q.length)q=tracks[action.index].map(r=>r[0]);
 if(q.length>=5)return [0,1,2,3,4].map(i=>q[Math.round(i*(q.length-1)/4)]);
 const first=focus[0]?.[0]??cut??0;
 return [...new Set([...q,Math.max(0,first-1),Math.min(total-1,(focus.at(-1)?.[1]??first)+1),cut,0,Math.floor(total/2),total-1].filter(i=>i!=null&&i>=0&&i<total))].slice(0,5);
}
function film(){
 $('film').replaceChildren();
 const keys=keyFrames();
 const frames=[...keys];
 // Keep the three most informative samples on narrow screens, ordered by tick.
 const visible=keys.slice(0,3);
 frames.sort((a,b)=>a-b);
 $('film').style.setProperty('--cells',Math.min(5,Math.max(3,frames.length)));
 const setup=frames.map(t=>{
  let area=[Infinity,Infinity,-Infinity,-Infinity];
  let pair=[false,true].map(after=>{
   const pose=mapMode?mapPose(t,after):battlePose(t,after),{x,y,a,flip,at}=pose;
   const box=(after&&a.newBox||a.box)?.[at]||[0,0,a.w/a.d,a.h/a.d];
   let [l,u,r,b]=box;
   if(flip)[l,r]=[a.w/a.d-r,a.w/a.d-l];
   area=[Math.min(area[0],x+l),Math.min(area[1],y+u),Math.max(area[2],x+r),Math.max(area[3],y+b)];
   return pose;
  });
  return {t,pair,area}
 });
 const zoom=Math.min(mapMode?12:7,...setup.map(({area:[l,u,r,b]})=>Math.max(1,Math.floor(Math.min(355/(r-l),255/(b-u))))));
 for(const {t,pair,area:[l,u,r,b]}of setup){
  const button=add($('film'),'',()=>seek(t));button.dataset.frame=t;button.classList.toggle('extra',!visible.includes(t));
  button.setAttribute('aria-label','定位到第 '+(t+1)+' 帧');
  for(const [i,{x,y,flip,a,at,clean,alpha,tint}]of pair.entries()){
   const c=document.createElement('canvas');c.width=384;c.height=276;button.appendChild(c);
   let ctx=c.getContext('2d');ctx.imageSmoothingEnabled=false;
   const X=192-(r+l)*zoom/2,Y=138-(b+u)*zoom/2;
   if(!mapMode){ctx.beginPath();ctx.rect(X,Y,256*zoom,128*zoom);ctx.clip()}
   drawSprite(ctx,images[clean||(i&&a.q)||a.p],a,clean?0:at,X+x*zoom,Y+y*zoom,flip,zoom,alpha,tint);
  }
  const name=document.createElement('span');name.textContent='第 '+(t+1)+' 帧';button.appendChild(name);
 }
}

async function openClip(t=0,label=''){
 const id=++ticket; ready=false;key=$('actor').value;profile=profiles[key];mapMode=$('scene').value!=='battle';
 const idx=$('action').selectedIndex,urls=new Set(),need=a=>{urls.add(a.p);if(a.q)urls.add(a.q);if(a.shadow)urls.add(a.shadow[0])};
 $('alert').hidden=true;sampleTimes=[0];cut=null;
 if(mapMode){
  route=idx;mapState=profile.states[$('scene').value.slice(4)];need(mapState.idle);need(mapState.walk);
  const mech=profile.mechanical;
  total=route===6?180:48+4*(mech?4:16);
  for(let i=0;i<total;i++)sampleTimes.push(sampleTimes[i]+(route!==6&&i>=24&&i<total-24?(mech ? .035 : 1/fps)/(route===1?3:1):1/fps));
 }else{
  action=profile.actions[idx];total=action.n;frequency=action.fps;cut=action.contact;
  const stamps=tracks[action.index];let j=0;rows=[];
  for(let i=0;i<total;i++){
    if(stamps[j+1]?.[0]===i)j++;
    rows.push(stamps[j]);
    const compress=action.j.includes('_item_34')&&i/frequency>=1.12&&(cut-i)/frequency>.24;
    sampleTimes.push(sampleTimes[i]+1/(frequency*(compress?(i/frequency<2.55?2:4.4):1)));
  }
  need(action.counter?profile.counter:profile.b);if(action.stage)urls.add(profile.stage.path);
  if(action.j.startsWith('original_'))Object.values(profile.clean||{}).forEach(p=>urls.add(p));
 }
 controls(t,label);extent=bounds();
 try{
  const loaded=await Promise.all([...urls].map(async s=>[s,await loadImage(s)]));
  if(ticket!==id)return;
  images=Object.fromEntries(loaded);ready=true;film();
  if(label){playing=true;rate=slice[1]-slice[0]<40 ? .25 : .5}
  seek(on('focus')?slice[0]:mapMode&&label?0:t,false);
 }catch(e){if(ticket===id)showError(e)}
}
function tick(now){
 if(ready&&playing){
   if(last){
    const end=on('focus')?slice[1]:total-1,begin=on('focus')?slice[0]:0;
    let next=sampleTimes[current]+(pos-current)*(sampleTimes[current+1]-sampleTimes[current])+Math.min((now-last)/1000,.1)*rate;
    if(next>=sampleTimes[end+1]){
      if(on('loop'))next=sampleTimes[begin]+(next-sampleTimes[end+1])%(sampleTimes[end+1]-sampleTimes[begin]);
      else{next=sampleTimes[end];playing=false;hud()}
    }
    let frame=current;
    if(next<sampleTimes[frame])frame=begin;
    while(frame<end&&next>=sampleTimes[frame+1])frame++;
    pos=frame+(next-sampleTimes[frame])/(sampleTimes[frame+1]-sampleTimes[frame]);
    if(frame!==current){current=frame;paint()}
   }
   last=now;
 }else last=0;
 requestAnimationFrame(tick);
}
options();
$('actor').onchange=()=>{setScenes(mapMode?'map':'battle');setActions($('scene').value==='battle'?0:mapRoute(profiles[$('actor').value]));openClip()};
$('scene').onchange=()=>{setActions($('scene').value==='battle'?0:mapMode?route:mapRoute(profiles[$('actor').value]));openClip()};
$('action').onchange=()=>openClip();
$('zoom').onchange=$('bg').onchange=paint;
$('seek').oninput=e=>seek(+e.target.value);
$('play').onclick=()=>{if(!playing&&current===(on('focus')?slice[1]:total-1))seek(on('focus')?slice[0]:0);playing=!playing;last=0;hud()};
$('prev').onclick=()=>seek(current-1);$('next').onclick=()=>seek(current+1);$('reset').onclick=()=>{selected($('focus'),false);extent=bounds();seek(0)};
for(const button of $('rates').children)button.onclick=()=>{rate=+button.dataset.rate;hud()};
for(const id of ['loop','line'])$(id).onclick=()=>{selected($(id),!on(id));paint()};
$('focus').onclick=()=>{
 if(!on('focus')){slice=spots.find(s=>current>=s[0]&&current<=s[1])||spots[0];selected($('focus'),true);extent=bounds();seek(slice[0],false)}
 else{selected($('focus'),false);extent=bounds();paint()}
};
document.addEventListener('keydown',e=>{
 if(e.target.matches('select,input,summary,a')||e.metaKey||e.ctrlKey||e.altKey)return;
 if(e.code==='Space'&&e.target.matches('button:focus-visible')&&e.target.id!=='play')return;
 const id={Space:'play',ArrowLeft:'prev',ArrowRight:'next'}[e.code];if(id){e.preventDefault();$(id).click()}
});
window.addEventListener('resize',paint);document.addEventListener('visibilitychange',()=>last=0);
choose('12_enemy','battle',20,0,'弓弦与短发');requestAnimationFrame(tick);
