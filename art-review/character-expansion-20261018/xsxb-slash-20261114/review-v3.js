"use strict";
const D=window.SLASH_REVIEW;
const [W,H]=D.size;
const $=id=>document.getElementById(id);
const canvases=[$('current'),$('candidate')];
const contexts=canvases.map(c=>c.getContext('2d'));
contexts.forEach(c=>c.imageSmoothingEnabled=false);
let frame=D.peak,playing=false,lastTime=0,carry=0,loaded=false;
const atlas=[];
function loadImage(src){return new Promise((resolve,reject)=>{const image=new Image();image.onload=()=>resolve(image);image.onerror=()=>reject(new Error(src));image.src=src;});}
function range(){return $('loop').checked?[Math.floor(Math.max(0,D.release-.3)*D.fps),Math.min(D.frames-1,Math.ceil((D.contact+.95)*D.fps))]:[0,D.frames-1];}
function draw(){
 if(!loaded)return;
 const cell=frame%D.atlasCells,index=Math.floor(frame/D.atlasCells);
 contexts.forEach((ctx,i)=>{ctx.clearRect(0,0,W,H);ctx.drawImage(atlas[index][i],cell%4*W,Math.floor(cell/4)*H,W,H,0,0,W,H);});
 $('seek').value=frame;
 $('readout').value=`${(frame/D.fps).toFixed(3)} 秒 · ${frame+1} / ${D.frames} 帧`;
 const t=frame/D.fps;
 $('status').textContent=t<D.stage1?'举剑与接近 · 两侧共用当前实机动作':t<D.stage1End?'第一段 · 原工程完整材质随挥剑出现':t<D.contact?'第二段展开 · 原工程光丝、泛光与粒子':t<=D.lastTrail?'一次命中后的余势 · 保留原工程烟雾、火星与液滴':'刀光消散 · 原动作继续收势与回位';
}
function pause(){playing=false;$('play').textContent='同步播放';}
function seek(value){pause();frame=Math.max(0,Math.min(D.frames-1,Math.round(value)));draw();}
function play(){playing=!playing;$('play').textContent=playing?'暂停对照':'同步播放';lastTime=0;carry=0;if(playing){const [a,b]=range();if(frame>=b||frame<a)frame=a;}draw();}
function resize(){const requested=Number($('zoom').value);document.querySelectorAll('.stage').forEach((stage,i)=>{const available=stage.clientWidth;const actual=Math.max(1,Math.min(requested,Math.floor(available/256)));canvases[i].style.width=256*actual+'px';canvases[i].style.height=128*actual+'px';stage.style.minHeight=128*actual+'px';stage.dataset.scale=actual;});}
$('play').onclick=play;
$('replay').onclick=()=>{frame=range()[0];playing=false;play();};
$('previous').onclick=()=>seek(frame-1);$('next').onclick=()=>seek(frame+1);
$('seek').max=D.frames-1;$('seek').oninput=event=>seek(Number(event.target.value));
$('release').onclick=()=>seek(Math.ceil(D.stage1*D.fps));
$('second').onclick=()=>seek(Math.round(D.stage2Peak*D.fps));
$('contact').onclick=()=>seek(Math.ceil(D.contact*D.fps));
$('recover').onclick=()=>seek(Math.ceil(D.lastTrail*D.fps)+1);
$('zoom').onchange=resize;window.addEventListener('resize',resize);
$('loop').onchange=()=>{const[a,b]=range();if(frame<a||frame>b)seek(a);};
document.addEventListener('keydown',e=>{if(/INPUT|SELECT|VIDEO/.test(e.target.tagName))return;if(e.code==='Space'){e.preventDefault();play();}if(e.code==='ArrowRight'){e.preventDefault();seek(frame+1);}if(e.code==='ArrowLeft'){e.preventDefault();seek(frame-1);}});
function tick(t){if(playing&&loaded){if(!lastTime)lastTime=t;carry+=(t-lastTime)/1000*D.fps*Number($('speed').value);const step=Math.floor(carry);carry-=step;if(step){frame+=step;const[a,b]=range();if(frame>b)frame=a+(frame-b-1)%(b-a+1);draw();}lastTime=t;}else lastTime=0;requestAnimationFrame(tick);}
window.slashReview={get ready(){return loaded;},get frame(){return frame;},get playing(){return playing;},seek,draw,resize};
Promise.all(D.atlases.map(pair=>Promise.all(pair.map(loadImage)))).then(ordered=>{atlas.splice(0,atlas.length,...ordered);loaded=true;resize();draw();requestAnimationFrame(tick);}).catch(e=>{$('status').textContent='预览资源未能加载：'+e.message;console.error(e);});
