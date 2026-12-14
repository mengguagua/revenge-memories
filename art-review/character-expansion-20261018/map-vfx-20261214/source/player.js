'use strict';
const $=id=>document.getElementById(id),v=$('reel'),range=$('slider'),nav=$('skills');
const version=location.protocol==='file:'?'':'?v=sunring4';
const slots=[0,1,4,2,3,5,6,7,8].map(n=>MAPS[n]);
const notes={
 hunapu_base:['冰蓝剑气','剑锋划出一道月牙，依次扫过前方两列，碎石顺势飞出。','#6595ae'],
 hunapu_advanced:['弧光斩','一道弯月形剑气扫过四列敌人。亮光沿着刃口滑下，碎光顺势散开。','#7978b8'],
 hunapu_bow:['一弓五箭','胡纳普拉满弓弦，五支冰蓝色的箭分别飞向目标。','#72a4bc'],
 eileen_base:['吟唱起焰','艾琳合掌吟唱，双手托起火种，再向前送出。火种落地成环，艾琳提剑复位。','#bd856c'],
 eileen_advanced:['双层焰环','火流沿地面旋起，在上方展开第二道焰环。中心格额外造成 4 点伤害。','#b47e73'],
 healer:['新芽环护','绿光飞向受术者，藤蔓从脚下合拢，白花在两侧绽开。','#72b6a1'],
 saint:['金莲绽放','双股光带引向单个目标，莲瓣逐层展开，金色光点从足下升起。','#94bdb5'],
 bastion:['震地战吼','裂纹从奥托脚下向外扩散，碎石落回地面。两名被嘲讽的敌人出现红盔标记。','#a28b73'],
 cross_rain:['十字落箭','五支箭沿抛物线落下，中心为金箭，四翼为青箭。仅中心目标出现破甲图标。','#73a5b4']
};
const paths={
 play:'<path fill="currentColor" stroke="none" d="M5 3v18l15-9z"/>',
 pause:'<path fill="currentColor" stroke="none" d="M5 4h5v16H5zm9 0h5v16h-5z"/>',
 back:'<path d="M5 5v14"/><path fill="currentColor" d="m18 5-9 7 9 7z"/>',
 next:'<path d="M19 5v14"/><path fill="currentColor" d="m6 5 9 7-9 7z"/>',
 again:'<path d="M4 10a8 8 0 1 1 1 7M4 4v6h6"/>',
 mute:'<path d="M3 9h4l5-4v14l-5-4H3zm13 1 5 5m0-5-5 5"/>',
 audio:'<path d="M3 9h4l5-4v14l-5-4H3zm13 0q3 3 0 6m3-9q6 6 0 12"/>',
 cycle:'<path d="M3 12v-2q0-4 4-4h13l-3-3m3 3-3 3M21 12v2q0 4-4 4H4l3 3m-3-3 3-3"/>',
 all:'<path d="M3 6h17M3 12h9M3 18h9m4-7v9l6-4.5z"/>'
};
const svg=name=>'<svg viewBox="0 0 24 24" aria-hidden="true">'+paths[name]+'</svg>';
const canv=Array.from(document.querySelectorAll('canvas')),ctx=canv.map(c=>c.getContext('2d',{alpha:false}));
let job,idx=4,wide=false,solo=false,rate=1,sequence=false,run=true,index=0,scene,topStrip,serial=0,painted=-1;
let focusActor=false,preferActor=new URLSearchParams(location.search).get('view')==='actor';
const initial=slots.findIndex(j=>j.key===location.hash.substring(1));
const clamp=(a,b=1)=>Math.max(0,Math.min(b,a));
const smooth=(start,end,n)=>{let u=clamp((n-start)/(end-start));return u*u*(3-2*u)};
const active=(group,i)=>Array.from($(group).children).forEach((b,n)=>b.setAttribute('aria-pressed',n===i));
function showControls(){
 $('play').innerHTML=svg(run?'pause':'play')+(run?'暂停':'播放');
 $('play').title='空格键播放或暂停';
 const au=$('audio');au.innerHTML=svg(v.muted?'mute':'audio');au.title=v.muted?'开启游戏音效':'关闭游戏音效';au.setAttribute('aria-label',au.title);au.setAttribute('aria-pressed',!v.muted);
 const mode=$('repeat');mode.innerHTML=svg(sequence?'all':'cycle')+(sequence?'九招连播':'单招循环');mode.setAttribute('aria-pressed',sequence);mode.title=sequence?'切换到单招循环':'切换到九招连播';
}
function clocks(i){
 index=i;range.value=i;const d=job.frames-1;
 range.style.setProperty('--fill',(i/d*100)+'%');$('now').textContent=(i/60).toFixed(2);
 $('counter').textContent=String(i+1).padStart(2,'0')+' / '+job.frames;
}
function draw(i,force=false){
 if(!job||v.readyState<2||v.seeking||!v.currentSrc.split('?')[0].endsWith('/'+job.key+'.mp4'))return;
 i=clamp(i,job.frames-1);
 if(!force&&i===painted)return;
 painted=i;clocks(i);
 const [left,top,w,h]=job.rect,t=(i-job.lead)/60;
 for(let n=0;n<2;n++){
  if(n===0&&solo)continue;
  const c=ctx[n],ox=wide?left:0,oy=wide?top:0;
  c.imageSmoothingEnabled=false;
  if(wide){
   const [x,y,W,H]=job.view;
   if(!scene.naturalWidth)continue;
   c.drawImage(scene,0,0);
   const banner=t>=0&&t<job.banner&&topStrip?.naturalWidth;
   if(banner)c.drawImage(topStrip,x,y);
   if(n===1){
    const k=job.shade*smooth(.02,.24,t)*(1-smooth(job.skillSeconds-.37,job.skillSeconds-.026,t));
    c.globalCompositeOperation='multiply';
    c.fillStyle='rgb('+[1,.94,.72].map(f=>Math.round(255*(1-f*k))).join(',')+')';
    c.fillRect(x,y,W,H);c.globalCompositeOperation='source-over';
   }
   if(n===1&&banner)c.drawImage(topStrip,388,48,688,72,x+388,y+48,688,72);
  }
  if(focusActor){
   // A native-scale 192 x 120 crop leaves headroom for both the sword and spark.
   c.drawImage(v,n*w+4*job.from[0]-100,4*job.from[1]-80,192,120,0,0,192,120);
  }else c.drawImage(v,n*w,0,w,h,ox,oy,w,h);
 }
}
function size(){
 const [w,h]=focusActor?[192,120]:wide?job.screen:job.rect.slice(2);
 document.body.classList.toggle('portrait',focusActor);
 document.body.classList.toggle('casting',!!job.lead);
 $('portrait').hidden=!job.lead;
 active('zoom',focusActor?2:wide?1:0);
 $('cast').textContent=focusActor?'持剑':job.lead?'吟唱':job.key==='hunapu_bow'?'拉弓':'出手';
 $('contact').textContent=focusActor?'吟唱':'命中';
 $('peak').textContent=focusActor?'提剑复位':'特效定格';
 document.body.classList.toggle('wide',wide);document.body.classList.toggle('solo',solo);
 for(const c of canv){c.width=w;c.height=h}
 draw(index,true)
}
function imageFor(file){
 let it=new Image(),stamp=serial;
 it.onload=()=>{if(stamp===serial&&wide)draw(index,true)};
 it.onerror=()=>{if(stamp===serial)$('err').textContent='全景背景未载入，请切回近景。'};
 it.src='media/'+file+'.webp';return it
}
function play(){
 run=true;showControls();const stamp=serial;v.playbackRate=rate;
 v.play().catch(e=>{if(stamp!==serial||e.name==='AbortError')return;run=false;showControls();if(e.name!=='NotAllowedError')$('err').textContent='播放失败，请打开本地 MP4 文件。'})
}
function pause(){run=false;v.pause();showControls()}
function toggle(){if(run)pause();else play()}
function load(i){
 serial++;v.pause();idx=i;const skill=slots[i],lead=skill.lead||0;
 job={...skill,lead,skillSeconds:skill.seconds,seconds:(skill.frames+2*lead)/60,frames:skill.frames+2*lead};
 painted=-1;focusActor=!!lead&&preferActor&&!wide;
 $('timing').hidden=!lead;
 $('timing').textContent=lead?'完整动作 '+job.seconds.toFixed(2)+' 秒，含前后各 0.40 秒的持剑衔接。技能本身 '+skill.seconds.toFixed(2)+' 秒。':'';
 const bow=job.key==='hunapu_bow';

 $('title').textContent=job.caster+' · '+job.name+(bow?'（持弓）':'');
 $('where').textContent=job.stage+'  /  '+job.map;
 $('description').innerHTML='<span>'+notes[job.key][0]+'</span>'+notes[job.key][1];
 $('err').textContent='';range.max=job.frames-1;$('duration').textContent=job.seconds.toFixed(2);
 $('mark').style.left='calc(7.5px + (100% - 15px) * '+((lead+Math.ceil(job.hit*60))/(job.frames-1))+')';
 active('skills',i);const tab=nav.children[i];
 if(tab.offsetLeft-nav.offsetLeft<nav.scrollLeft||tab.offsetLeft-nav.offsetLeft+tab.offsetWidth>nav.scrollLeft+nav.clientWidth)
  nav.scrollLeft=tab.offsetLeft-nav.offsetLeft-nav.clientWidth/2+tab.offsetWidth/2;
 v.src='media/'+job.key+'.mp4'+version;v.defaultPlaybackRate=rate;v.loop=!sequence;
 scene=imageFor(job.still);topStrip=job.banner?imageFor(job.key+'-banner'):null;
 clocks(0);size();play()
}
function seek(i){
 pause();i=clamp(i,job.frames-1);clocks(i);
 v.currentTime=(i+.18)/60;
 if(!v.seeking)draw(i,true)
}
function videoFrame(now,m){
 if(!v.seeking&&run)draw(Math.round(m.mediaTime*60));
 v.requestVideoFrameCallback(videoFrame)
}
if(v.requestVideoFrameCallback)v.requestVideoFrameCallback(videoFrame);
else {const tick=()=>{if(run)draw(Math.floor(v.currentTime*60));requestAnimationFrame(tick)};requestAnimationFrame(tick)}
v.addEventListener('seeked',()=>draw(Math.floor(v.currentTime*60+.0001),true));
v.addEventListener('loadeddata',()=>draw(Math.floor(v.currentTime*60),true));
v.addEventListener('ended',()=>{if(run){if(sequence)load((idx+1)%slots.length);else{v.currentTime=0;play()}}});
v.addEventListener('error',()=>{$('err').textContent='视频加载失败。请检查本地预览文件。';pause()});
nav.replaceChildren(...slots.map((j,i)=>{
 let b=document.createElement('button'),art=document.createElement('img');art.alt='';art.src='media/'+j.key+'-fx.webp'+version;
 b.style.setProperty('--tint',notes[j.key][2]);b.append(art,j.key==='hunapu_bow'?'破阵·持弓':j.name);b.title=j.caster+' · '+j.name+(j.key==='hunapu_bow'?'（持弓）':'');
 b.onclick=()=>load(i);return b
}));
for(const id of ['again','back','next'])$(id).innerHTML=svg(id);
$('again').onclick=()=>{v.currentTime=0;play()};$('play').onclick=toggle;canv.forEach(c=>c.onclick=toggle);
$('next').onclick=()=>seek(index+1);$('back').onclick=()=>seek(index-1);
$('cast').onclick=()=>seek(focusActor?0:job.lead?job.lead+17:job.key==='hunapu_bow'?19:Math.ceil(job.release*60));
$('contact').onclick=()=>seek(job.lead+(focusActor?17:Math.ceil(job.hit*60)));
$('peak').onclick=()=>seek(focusActor?job.frames-1:job.lead+Math.round(job.peak*60));
$('audio').onclick=()=>{v.muted=!v.muted;showControls();if(!v.muted&&!run)play()};
$('repeat').onclick=()=>{sequence=!sequence;v.loop=!sequence;showControls();if(!run)play()};
range.oninput=()=>seek(+range.value);
for(const name of ['zoom','layout','speed']){
 Array.from($(name).children).forEach((button,i)=>button.onclick=()=>{
   active(name,i);
   if(name==='speed'){rate=[.25,.5,1][i];v.playbackRate=rate}
   else{if(name==='zoom'){wide=i===1;preferActor=i===2;focusActor=!!job.lead&&preferActor}else solo=!!i;size()}
 })
}
document.onkeydown=e=>{
 if(e.ctrlKey||e.altKey||e.metaKey)return;
 if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();seek(index+(e.key==='ArrowRight'?1:-1))}
 if(e.code==='Space'&&e.target.tagName!=='BUTTON'){e.preventDefault();toggle()}
};
window.addEventListener('hashchange',()=>{
 const id=slots.findIndex(j=>j.key===location.hash.slice(1));
 if(id>=0&&id!==idx)load(id)
});
v.muted=true;load(initial>=0?initial:4);
