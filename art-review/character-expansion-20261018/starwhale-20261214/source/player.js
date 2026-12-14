const $=s=>document.querySelector(s),all=s=>[...document.querySelectorAll(s)];
const {render,setCoast}=mods['view.mjs'],{refFrame}=mods['compare.mjs'],{soundtrack}=mods['sound.mjs'];
const stage=$('#stage'),main=$('#main'),remote=$('#reference'),progress=$('#seek');
const clips=[['引星',12],['出水',39],['展鳍',69],['俯冲',97],['入水',102],['卷浪',124]];
let mode='sea',comparing=false,playing=true,repeat=true,native=false,speed=1,sound=false,time=0,frame=-1,prevT=0;
const ctx=main.getContext('2d'),rctx=remote.getContext('2d'),notes={
 sea:'原创夜海场景　·　256 × 128 像素　·　60 帧／秒',
 battle:'沿用游戏的海岸背景和敌方士兵，按近景战斗比例合成。仅演示一次受击。',
 ground:'与 PixelFX 相同的暗色地面，便于观察水花、光晕和尾迹。',
 light:'浅色背景　·　检查鲸身轮廓和水滴边缘。',
 clear:'透明图层　·　棋盘格仅用于显示透明度。',
 compare:'原创星鲸与 PixelFX 的 Wave crash 共用地面、像素倍率和 3.20 秒时间轴。'
};
let cache=new Map(),thumbs=[],thumbKey='';
const plot=(context,rgba)=>context.putImageData(new ImageData(rgba,256,128),0,0);
const saved=(i,kind)=>{
 const k=kind+'-'+i;
 if(!cache.has(k)){
   if(cache.size>=221)cache.delete(cache.keys().next().value);
   cache.set(k,render(i,kind,true))
 }
 return cache.get(k);
};
function drawFrame(force=false){
 let i=Math.max(0,Math.min(192,Math.round(time*60)));if(!force&&frame===i)return;frame=i;
 const bg=comparing?'ground':mode;
 plot(ctx,saved(i,bg));
 if(comparing)plot(rctx,refFrame(i));
 progress.value=i;progress.style.setProperty('--done',(i/192*100)+'%');$('#time').textContent=(i/60).toFixed(2);
 $('#phase').textContent=i<24?'引星':i<52?'出水':i<84?'展鳍':i<102?'俯冲':i<110?'入水':i<148?'卷浪':'余波';
 $('#keys').querySelectorAll('button').forEach((b,j)=>b.classList.toggle('active',!playing&&i===clips[j][1]));
}
function stageView(){
 const bg=comparing?'ground':mode;stage.dataset.view=comparing?'compare':bg;
 $('#compare').setAttribute('aria-pressed',comparing);
 all('[data-mode]').forEach(el=>el.setAttribute('aria-pressed',String(!comparing&&el.dataset.mode===mode)));
 $('#native').setAttribute('aria-pressed',String(native));stage.classList.toggle('native',native);
 $('#note').textContent=notes[comparing?'compare':mode];drawFrame(true);
 if(thumbKey!==bg){
   thumbs.forEach((canvas,j)=>plot(canvas.getContext('2d'),saved(clips[j][1],bg)));
   thumbKey=bg
 }
}
let ac,pcm,src;
function stopAudio(){
 if(src){src.onended=null;try{src.stop()}catch{}src.disconnect();src=null}
}
function audioStart(){
 stopAudio();if(!sound||!playing||document.hidden||time>=3.2||!pcm)return;
 src=ac.createBufferSource();src.buffer=pcm;src.playbackRate.value=speed;src.connect(ac.destination);src.start(0,time)
}
function indicate(){
 $('#play').innerHTML='<svg viewBox="0 0 24 24"><path d="'+(playing?'M6 4h4v16H6zM14 4h4v16h-4z':'M6 3 21 12 6 21Z')+'"/></svg>';
 $('#play').setAttribute('aria-label',playing?'暂停':'播放');
}
function go(t,state){
 time=Math.min(3.2,Math.max(0,t));playing=state;prevT=performance.now();drawFrame(true);indicate();audioStart()
}
function toggle(){go(!playing&&time>=3.20?0:time,!playing)}
function step(n){go((frame+n)/60,false)}
function tick(now){
 if(playing&&!document.hidden){
   time+=Math.max(0,now-prevT)*speed/1000;
   if(time>=3.2){
     if(repeat){time%=3.2;audioStart()}
     else{time=3.2;playing=false;indicate();stopAudio()}
   }
   drawFrame()
 }
 prevT=now;requestAnimationFrame(tick)
}
function init(){
 const img=new Image();
 img.onload=()=>{
   const c=document.createElement('canvas');c.width=256;c.height=128;
   const x=c.getContext('2d');x.drawImage(img,0,0);
   setCoast(new Uint32Array(x.getImageData(0,0,256,128).data.buffer));
 };
 img.src='data:image/png;base64,COAST_PNG';
 for(let [name,i] of clips){
   let b=document.createElement('button');
   b.innerHTML='<canvas width="256" height="128"></canvas><div class="keytxt"><span>'+name+'</span><span>'+(i/60).toFixed(2)+' s</span></div>';
   b.setAttribute('aria-label','定格'+name);b.onclick=()=>{go(i/60,false);if(stage.getBoundingClientRect().top<0)stage.scrollIntoView({block:'nearest',behavior:'smooth'})};$('#keys').appendChild(b);thumbs.push(b.querySelector('canvas'));
 }
 $('#play').onclick=toggle;main.onclick=remote.onclick=toggle;
 $('#restart').onclick=()=>go(0,true);$('#prev').onclick=()=>step(-1);$('#next').onclick=()=>step(1);
 $('#repeat').onclick=()=>{$('#repeat').setAttribute('aria-pressed',String(repeat=!repeat))};
 $('#speed').onchange=e=>{speed=Number(e.target.value);prevT=performance.now();audioStart()};
 $('#sound').onclick=async()=>{
   if(!ac){ac=new (window.AudioContext||window.webkitAudioContext)();const a=soundtrack();pcm=ac.createBuffer(2,a[0].length,48000);a.forEach((ch,j)=>pcm.copyToChannel(ch,j))}
   await ac.resume();sound=!sound;
   $('#sound').setAttribute('aria-pressed',String(sound));$('#sound span').textContent=sound?'音效开':'音效关';
   $('#soundGlyph').setAttribute('d',sound?'M17 8q4 4 0 8M20 5q7 7 0 14':'m17 10 5 5m0-5-5 5');
   if(sound)go(0,true);else stopAudio()
 };
 $('#native').onclick=()=>{native=!native;if(comparing)comparing=false;stageView()};
 $('#compare').onclick=()=>{comparing=!comparing;native=false;stageView();prevT=performance.now();audioStart()};
 for(let b of all('[data-mode]'))b.onclick=()=>{mode=b.dataset.mode;comparing=false;stageView()};
 progress.oninput=()=>go(+progress.value/60,false);
 document.addEventListener('visibilitychange',()=>{prevT=performance.now();audioStart()});
 document.addEventListener('keydown',e=>{
   if(e.target.matches('select,input')||e.metaKey||e.ctrlKey||e.altKey)return;
   if(e.code==='Space'&&!e.target.matches('button')){e.preventDefault();toggle()}
   if(e.code==='ArrowRight'||e.code==='ArrowLeft'){e.preventDefault();step(e.code==='ArrowRight'?1:-1)}
 });
 $('#expand').onclick=async()=>{
    try{if(document.fullscreenElement)await document.exitFullscreen();else if($('.player').requestFullscreen)await $('.player').requestFullscreen();else $('.player').classList.toggle('focusview')}
    catch{$('.player').classList.toggle('focusview')}
 };
 stageView();$('#poster').hidden=true;prevT=performance.now();requestAnimationFrame(tick);
 // Keep the reference seekable without advancing the original simulation.
 let next=0;
 function pre(){const end=performance.now()+2;do{refFrame(next++);}while(next<193&&performance.now()<end);
   if(next<193)setTimeout(pre,34)}
 setTimeout(pre,600)
}
init();
