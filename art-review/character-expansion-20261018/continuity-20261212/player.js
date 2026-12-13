'use strict';
const $=id=>document.getElementById(id);
const {profiles,tracks,metrics}=window.motionReview;
const fps=60.0988, heroKeys=['21_ally','eileen','23_ally','eileen_promoted'];
const nav=[
 ['骑兵回身','1_ally','battle',131],['艾琳起跳','eileen','battle',56],['艾琳落地','eileen','battle',120],
 ['胡纳普脚底','23_ally','battle',0],['卫士转身','22_ally','battle',326],['大骑士金甲','7_ally','battle',0],
 ['术法师披风','15_ally','battle',36],['疗愈师迈步','18_ally','map',24],['加速行走','21_ally','map',24,1],
 ['傀儡迈步','pseudo_titan','map',24]
];
const captions={
 '1_ally':'对齐骑手与马匹的奔跑重心。保留白色马身和深色鬃尾、马蹄，让披风与护甲更接近胡纳普的蓝白色块。',
 '1_enemy':'修正奔跑和回身的横向跳动，保留敌军灰紫马身与靛蓝护甲。',
 '7_ally':'收拢铠甲和白马上的细碎高光。金甲、蓝绿盾面与深蓝轮廓沿用同一套明暗关系。',
 '7_enemy':'减少马身与护甲的渐变，保留铜甲、棕马和紫色盾面。地图中也校正了骑手左右晃动。',
 '15_ally':'用深蓝暗部、酒红色披风和暖金包边区分层次，地图装束与战斗同步。',
 '15_enemy':'长袍收敛到四个紫蓝色阶，保留兜帽、袖口和施法手势。',
 '8_ally':'外衣从棕红转成地图上已有的蓝白配色，保留皮带和靴子的暖棕色。',
 '6_ally':'用蓝白区分甲片和衣料。普通攻击在跨步和转身时补偿身体的横向偏移。',
 '22_ally':'持盾转身时补偿镜像轴的偏差，回到站姿时解除补偿。','22_enemy':'按敌方朝向反向补偿，让转身与回到原位连续。',
 'eileen':'衔接蹬地、腾空与着地动作，保留原有红发造型和命中时刻。',
 'eileen_promoted':'调整起跳和落地高度，挥击时刀光跟随新的脚底位置。',
 '11_ally':'按女魔剑士自身的腿部轮廓修正起跳、着地和后跳。',
 '23_ally':'落脚点上移 4 个逻辑像素。留意左右两侧地面线附近的鞋底，待机、跑动和挥击共用新落点。',
 '10_ally':'落地挥击和再次离地时，脚底留在窗口内。腾空后的短暂消失是原动作的一部分。',
 '10_enemy':'保留腾空消失的节奏，修复落地和离地姿势的脚底越界。',
 '3_ally':'第 21、177 帧的翼尖各上移 1 个逻辑像素，保留飞马和骑手的大小及振翅幅度。',
 '5_ally':'在飞行最高处收缓连续 5 帧的高度变化，保留翅尖完整轮廓。',
 '5_enemy':'扑咬时轻微抬高身体，避免下缘超出画布，前后各留两帧衔接。'
};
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
  cache.set(src,new Promise((resolve,reject)=>{img.onload=()=>resolve(img);img.onerror=()=>{cache.delete(src);reject(Error(src))};img.src=src}));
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
reference('hero','23_ally').catch(showError);reference('heroine','eileen').catch(showError);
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
 for(const [k,series]of Object.entries(metrics.peaks)){
  series.forEach(([[l,h],was,now],n)=>{
   const row=$('numbers').insertRow(),what=k.includes('eileen')||k==='11_ally'?['起跳','落地']:k.startsWith('22_')?['转身','回正']:['前进','返回'];
   for(const val of [profiles[k].name+' · '+what[n],(l+1)+'–'+(h+1),was.toFixed(2)+' px',now.toFixed(2)+' px'])row.insertCell().textContent=val;
  });
 }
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
 else routes.forEach((s,i)=>option(el,s,i));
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
 const at=walk?cycle(a.cycles[dir],after?(mech?Math.floor(t/2)*a.cycles[dir].ticks[0]:2*t):phase):cycle(a.cycle,phase);
 const base=a.base?.[at],origin=base?[base[0]-8,base[1]-16]:a.origin;
 return {a,at,x:x-Math.ceil(origin[0]-.5),y:y-Math.ceil(origin[1]-.5),flip:!!a.flip,base:base||a.anchor,walk};
}
function battlePose(frame,after){
 const [,at,x,y,flip,dx,dy,alpha,tint]=rows[frame], a=action.counter?profile.counter:profile.b;
 if(action.stage){
   const s=profile.stage,clock=frame<action.contact?s.firstTime*(1-frame/action.contact):(frame-action.contact)/action.fps;
   const row=s.frames[Math.floor((clock+s.contact)*60+.00001)-s.first];
   if(row){
    const [slot,prog,height,mirror,opacity]=row;
    return {a:{w:s.size[0],h:s.size[1],d:1,c:s.columns,p:s.path},at:slot,x:Math.round((profile.enemy?64:176)+(profile.enemy?112:-112)*prog)-s.pivot[0],y:height-s.pivot[1],flip:mirror,alpha:opacity,stage:true};
   }
 }
 const clean=action.j.startsWith('original_')&&profile.clean?.[at];
 return {a,at,x:x+(after?dx:0),y:y+(after?dy:0),flip,alpha,tint,clean};
}
function bounds(){
 const b=[Infinity,Infinity,-Infinity,-Infinity];
 const [first,end]=on('focus')?slice:[0,total-1];
 for(let i=first;i<=end;i++)for(const after of [false,true]){
  const {a,x,y,at,flip}=mapMode?mapPose(i,after):battlePose(i,after);
  if(a.box&&!a.box[at])continue;
  let [left,top,right,bottom]=a.box?.[at]||[0,0,a.w/a.d,a.h/a.d];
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
 const auto=Math.min(mapMode?10:7,Math.max(1,Math.floor(fit)));
 const z=Number($('zoom').value)||auto;
 // A shared camera follows the original trajectory only if the requested scale
 // is wider than this window. Never center each side independently.
 const baseline=mapMode?mapPose(current,false):battlePose(current,false);
 let cx=(l+r)/2,cy=(t+b)/2;
 if((r-l+3)*z>w|| (b-t+4)*z>h){
  const area=baseline.a.box?.[baseline.at]||[0,0,baseline.a.w/baseline.a.d,baseline.a.h/baseline.a.d];
  const mid=(area[0]+area[2])/2;
  if((r-l+3)*z>w)cx=baseline.x+(baseline.flip?baseline.a.w/baseline.a.d-mid:mid);
  if((b-t+4)*z>h)cy=Math.min(b-h/(2*z)+3,baseline.y+(area[1]+area[3])/2);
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
 $('seek').value=current;$('seek').style.setProperty('--at',(100*current/Math.max(1,total-1))+'%');
 $('frame').textContent='第 '+(current+1)+' / '+total+' 帧';
 $('clock').textContent=sampleTimes[current].toFixed(3)+' / '+sampleTimes[total].toFixed(3)+' 秒';
 $('mark').textContent=mapMode?(route===6?'待机循环':(current<24?'起步前':current<total-24?'移动中':'回到待机')):cut==null?'反应动作':'结算 · 第 '+(cut+1)+' 帧';
}
function controls(t,label){
 const name=profile.name;
 $('targets').replaceChildren();$('markers').replaceChildren();
 const jump=(s,f)=>add($('targets'),s,()=>seek(f));
 const mark=(l,h,isCut)=>{const m=document.createElement(isCut?'b':'i');m.style.left=100*l/(total-1)+'%';if(!isCut)m.style.width=100*(h-l)/(total-1)+'%';$('markers').append(m)};
 const ranges=mapMode?[]:action.focus||[];
 for(const [l,h]of ranges)mark(l,h,false);
 if(cut!=null){mark(cut,cut,true)}
 if(mapMode){
   const mech=profile.mechanical;
   $('title').textContent=name+' · '+routes[route];
   let desc=mech?'四个姿势随移动距离轮换，两格完成一轮。完整、破损状态的方向帧分别取自各自图集。':'原先换腿取决于全局时间。现在按走过的距离换腿，转弯时接着迈步。';
   if(route===6)desc='待机继续沿用原呼吸节奏。'+(mapState.idle.q?'对比两版造型和颜色。':'此动作作为未改动的对照。');
   if(key==='18_ally')desc='待机和行走都用蓝白长袍与同一套五色造型，站立高度稳定在约 15 个逻辑像素。';
   else if(mapState.walk.q)desc+=' '+captions[key];
   $('desc').textContent=desc;
   $('scope').textContent='按固定起步时刻模拟战术地图。'+(route===6?'两侧同相位。':'左右均移动四格，三倍速示例会缩短移动用时。');
   if(route!==6){jump('起步',24);jump('第二姿势',24+(mech?2:8));jump('停步',total-24)}
   spots=route===6?[]:[[17,total-15]];
 }else{
   const isFirst=profile.actions[0]===action,peaks=isFirst?metrics.peaks[key]:null;
   $('title').textContent=name+' · '+action.label+(action.changed?'':'　/　保留原样');
   const info=action.changed?captions[key]:'这段身体动画保持原样，可切到战术地图查看步态变化。';
   const stat=peaks?.[label==='艾琳落地'||label==='骑兵回身'?1:0];
   const segment=label==='艾琳落地'?'落地':label==='骑兵回身'?'回身':key.startsWith('22_')?'转身':key==='eileen'||key==='eileen_promoted'||key==='11_ally'?'起跳':'前进';
   $('desc').textContent=info+(stat?' '+segment+'最大帧间位移从 '+stat[1]+' 降到 '+stat[2]+' 像素。':'');
   $('scope').textContent='仅重放角色身体，省略对手和独立特效。● 表示有调整的动作，绿段标出位移调整，金色标记为结算帧。';
   const labels=key.includes('eileen')||key==='11_ally'?['起跳','落地']:key.startsWith('22_')?['转身','回正']:['前进','回位'];
   spots=[];
   if(peaks)peaks.forEach(([[l,h]],n)=>{
     const stamp=key.includes('eileen')||key==='11_ally'?[56,120][n]:key.startsWith('1_')?[16,131][n]:key==='6_ally'?[13,158][n]:Math.min(h,l+1);
     const arc=key.includes('eileen')||key==='11_ally';
     jump(labels[n]+' · '+(stamp+1),stamp);spots.push([Math.max(0,l-(arc?6:12)),Math.min(total-1,h+(arc?3:12))]);
   });
   else if(ranges.length){
     jump('调整处 · '+(ranges[0][0]+1),ranges[0][0]);
     spots.push([Math.max(0,ranges[0][0]-12),Math.min(total-1,ranges[0][1]+15)]);
   }
   if(cut!=null)jump('结算 · '+(cut+1),cut);
   if(!spots.length&&cut!=null)spots.push([Math.max(0,cut-28),Math.min(total-1,cut+21)]);
 }
 slice=spots.find(s=>t>=s[0]&&t<=s[1])||spots[0]||[0,total-1];
 $('focus').hidden=!spots.length;
 const isSegment=label&&['卫士转身','艾琳起跳','艾琳落地','骑兵回身'].includes(label);
 selected($('focus'),!!isSegment);
 for(const btn of $('presets').querySelectorAll('button'))selected(btn,label===btn.textContent);
 $('seek').max=total-1;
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
  images=Object.fromEntries(loaded);ready=true;
  if(label){playing=true;rate=label.startsWith('艾琳')||label==='卫士转身' ? .25 : .5}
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
$('actor').onchange=()=>{setScenes(mapMode?'map':'battle');setActions();openClip()};
$('scene').onchange=()=>{setActions(mapMode&&$('scene').value!=='battle'?route:0);openClip()};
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
choose('1_ally','battle',131,0,'骑兵回身');requestAnimationFrame(tick);
