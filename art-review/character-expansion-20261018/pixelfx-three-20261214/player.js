'use strict'
const $=s=>document.querySelector(s), all=s=>Array.from(document.querySelectorAll(s))
const game={...window.tracks.game}, ref=window.tracks.ref
const scenes={
  wind:'近距 · 初始职业','wind-promoted':'近距 · 进阶职业','wind-far':'远距 · 宽体目标','wind-counter':'远距 · 进阶反击',
  stone:'远距反击','stone-near':'近距主动攻击',
  sun:'远距反击','sun-near':'近距主动攻击','sun-heavy':'近距 · 宽体目标'
}
let scene='wind'
function setScene(id){
  const attack=id.split('-')[0]
  const archive=Object.hasOwn(profiles,attack)&&id===attack+'-approved'
  scene=archive||Object.hasOwn(scenes,id)?id:'wind'
  trial=scene.split('-')[0]
  game[trial]=archive?window.tracks.game[trial]:{...window.gameTakes[scene],root:'game/'}
  const options=Object.entries(scenes)
    .filter(([k])=>k.split('-')[0]===trial)
    .map(([k,label])=>new Option(label,k))
  $('#take').replaceChildren(...options,new Option('此前确认稿',trial+'-approved'))
  $('#take').value=scene
  cache.clear()
}
const profiles={
  wind:{
    title:'艾琳 · 风刃', phase:[-30,-6,0,8], refs:['wind','reap'],
    idea:'原版的风刃飞到半途，只剩一条细弧。新版让气流先在手边卷起，再压成青白色的弯刃。叶片沿着尾迹翻转，命中时随斜切的气流散开。',
    rating:'刃口清晰，尾迹还可以更细腻。',
    detail:'新版飞行时能一眼看出弯刃的朝向。命中后，刃口会逐段散开，但消散比 Scythe reap 快。Leaf storm 的叶片在角色前后穿插，空间感更强。'
  },
  stone:{
    title:'石翼兽 · 碎岩喷吐',phase:[-22,-9,0,9],refs:['stone'],
    idea:'原版的碎石太小，飞行时容易跟丢。新版让碎石在嘴边聚成带矿脉的岩块，旋转着飞向目标。击中躯干后，大块弹落，小颗粒贴地散开。',
    rating:'碎裂和回弹接近 Boulder，扬尘更轻。',
    detail:'矿脉随岩块转动，短距离也能看清抛物线。新版的飞石先打中人，再落地弹起。Boulder 直接砸地，扬起的尘土更厚，落地更有分量。'
  },
  sun:{
    title:'神躯 · 日冠聚光',phase:[-20,-4,0,7],refs:['sun','corona'],
    idea:'原版的火团看不出光是怎么聚起来的。新版先在喙前收拢日轮，金色细线汇成一道亮芯。命中后，光芒从目标身后张开，再化成星点。',
    rating:'聚光与爆发的衔接最接近参考。',
    detail:'日轮收拢后才射出光束，起手比 Arcane beam 更容易辨认。光束内部的明暗变化仍少一些。目标背后的光芒用了 Sunburst，缩短持续时间以配合受击。'
  }
}
const anchors={wind:56,reap:43,stone:15,sun:43,corona:27}
const refsInfo={wind:'看叶片翻转',reap:'看弧刃消散',stone:'看落地回弹',sun:'看光束层次',corona:'看日轮光芒'}
const listening={
  wind:'气流在掌心聚拢，从右向左掠过，命中后叶片声渐弱。',
  stone:'岩块在嘴边摩擦，撞碎后能听见石子先后落地。',
  sun:'日轮收拢时音调升高，光束命中后留下清亮的余音。'
}
let mix='new'
const voices={new:new Audio(),old:new Audio()}
let trial='wind',mode='game',view='2',benchmark='wind',playing=false,muted=false,loop=true
let ready=false,seq=0,frame=0,start=0,nowAt=0,speed=1,g0=0,r0=0,total=0,hit=0,raf,marks=[]
const cache=new Map()
function trackImages(track) {
  if(cache.has(track))return cache.get(track)
  const imgs=track.images.map(path=>{
    const el=new Image()
    el.src=(track.root||'media/')+path
    return el
  })
  cache.set(track,imgs)
  return imgs
}
const cueIndex=()=>marks.indexOf(frame)
function check(selector,fn){
  all(selector).forEach(el=>el.setAttribute('aria-pressed',String(fn(el))))
}
function source(ctx,track,index,w,h,cropX,cropW,cropH){
  const count=track.nx*track.ny, img=trackImages(track)[Math.floor(index/count)]
  const x=index%track.nx*w+cropX,y=Math.floor((index%count)/track.nx)*h
  ctx.drawImage(img,x,y,cropW,cropH,0,0,cropW,cropH)
}
function layout(){
  const scale=view==='2'?2:1, showFull=view==='full',compare=mode==='ref'
  const track=ref[benchmark],extra=compare?track.h:0
  const left=$('#before'),right=$('#after')
  left.width=compare?track.w:(showFull?592:256)
  left.height=compare?track.h:(showFull?240:128)
  right.width=showFull?592:256
  right.height=showFull?240:128
  const available=right.parentElement.clientWidth
  const z=showFull?Math.min(1,available/592):Math.min(scale,available/Math.max(right.width,left.width))
  for(const canvas of [left,right]){
    canvas.style.width=canvas.width*z+'px'
    canvas.getContext('2d').imageSmoothingEnabled=false
  }
  document.body.style.setProperty('--sh',Math.ceil(Math.max(right.height,extra)*z)+'px')
  $('#leftLabel').textContent=compare?refsInfo[benchmark]:'Godot 录制'
  $('#rightLabel').textContent=profiles[trial].title
  const label=showFull?'手机布局':(z+.001<scale?'适应宽度':scale+'×')
  $('#timing').textContent=(compare?(['sun','stone','reap'].includes(benchmark)?'按命中点对齐':'循环示例按原速播放'):'按命中与扣血帧对齐')+' · '+label
  draw()
}
const limit=(x,n)=>Math.max(0,Math.min(x,n-1))
function draw(){
  if(!ready)return
  const g=game[trial],r=ref[benchmark]
  const gi=g.frames[limit(frame-g0,g.frames.length)]
  const full=view==='full',x=full?0:191,w=full?592:256,h=full?240:128
  const a=$('#before').getContext('2d'),b=$('#after').getContext('2d')
  if(mode==='game')source(a,g,gi,1184,240,x,w,h)
  else {
    const index=Math.floor((frame-r0)*r.fps/60)
    const cyclic=['wind','corona'].includes(benchmark)
    source(a,r,cyclic?(index+r.n)%r.n:limit(index,r.n),r.w,r.h,0,r.w,r.h)
  }
  source(b,g,gi,1184,240,592+x,w,h)
  $('#seek').value=frame
  $('#seek').style.setProperty('--pos',100*frame/(total-1)+'%')
  $('#time').textContent=(frame/60).toFixed(2)+' / '+((total-1)/60).toFixed(2)+' s'
  $('#seek').setAttribute('aria-valuetext','第 '+(frame+1)+' 帧，共 '+total+' 帧')
  check('[data-cue]',el=>Number(el.dataset.cue)===cueIndex())
}
function setModeButtons(){
  document.body.dataset.trial=trial
  document.body.dataset.view=view
  document.body.dataset.mode=mode
  check('button[data-trial]',el=>el.dataset.trial===trial)
  check('button[data-mode]',el=>el.dataset.mode===mode)
  check('button[data-view]',el=>el.dataset.view===view)
  check('[data-ref]',el=>el.dataset.ref===benchmark&&mode==='ref')
  $('[data-view="full"]').hidden=mode==='ref'
  $('[data-cue="4"]').hidden=mode==='ref'
}
function symbol(el,id){
  $(el+' use').setAttribute('href','#'+id)
}
function playButton(){
  symbol('#toggle',playing?'pause':'play')
  $('#toggle span').textContent=playing?'暂停':'播放'
  $('#toggle').setAttribute('aria-label',playing?'暂停':'播放')
}
function pause(){
  cancelAnimationFrame(raf);playing=false;stopSound();playButton()
}
function stopSound(){
  for(const voice of Object.values(voices))voice.pause()
}
function soundControls(){
  check('button[data-sound]',el=>el.dataset.sound===mix)
  $('#sound').setAttribute('aria-pressed',String(!muted))
  $('#sound').title=muted?'取消静音':'静音'
  symbol('#sound',muted?'mute':'volume')
  $('#listenNote').textContent=muted?'已静音，点击任一音效按钮可从头试听。':
    mix==='new'?listening[trial]:'原版沿用此前的游戏录音，包含原音量的扣血提示。'
}
function soundAt(){
  stopSound()
  if(!playing||muted||frame<g0||frame-g0>=game[trial].frames.length)return
  const audio=voices[mix], offset=(frame-g0)/60
  if(offset>=audio.duration)return
  audio.currentTime=offset
  audio.playbackRate=speed
  audio.preservesPitch=true
  audio.play().catch(err=>{
    if(err.name==='AbortError')return
    $('#message').hidden=false
    $('#message').textContent='当前浏览器未能播放音效，仍可继续查看画面。'
  })
}
function animate(t){
  if(!playing)return
  const old=frame
  let n=nowAt+Math.floor(Math.max(0,t-start)*speed*.06)
  // Drive the viewport from the playing track. Browser decode latency must
  // not move the strike ahead of the sound on the first pass or after seeking.
  const voice=voices[mix]
  if(!muted&&!voice.paused&&!voice.ended&&old>=g0){
    n=voice.seeking?old:Math.max(old,g0+Math.floor(voice.currentTime*60))
    nowAt=n;start=t
  }
  if(n>=total){
    if(!loop){pause();frame=total-1;draw();return}
    n=0;nowAt=0;start=t
  }
  frame=n
  if(frame<old || (old<g0&&frame>=g0))soundAt()
  if(frame!==old)draw()
  raf=requestAnimationFrame(animate)
}
function play(restart=false){
  if(!ready)return
  hasPlayed=true
  cancelAnimationFrame(raf)
  if(restart||frame===total-1)frame=0
  playing=true
  nowAt=frame;start=performance.now()
  playButton();draw();soundAt()
  raf=requestAnimationFrame(animate)
}
function jump(n){
  pause()
  hasPlayed=true
  frame=limit(n,total)
  draw()
}
function describe(){
  const p=profiles[trial],g=game[trial]
  $('#subject').textContent=p.title
  $('#idea').textContent=p.idea
  const rating=document.createElement('b')
  rating.textContent=p.rating
  $('#assessment').replaceChildren(rating,p.detail)
  $('#result').textContent='目标生命 40 → '+g.hp+'　·　结算 1 次'
  $('#leftTitle').textContent=mode==='ref'?'PixelFX · '+ref[benchmark].name:'接入前'
  $('#rightTitle').textContent=g.root?'接入后':'确认稿'
  $('#site').href='https://patch-gg.github.io/pixelfx/#'+ref[benchmark].ref.split('/')[0]
  $('#benchmarks').replaceChildren(...p.refs.map(id=>{
    const button=document.createElement('button')
    button.dataset.ref=id
    button.innerHTML='<svg aria-hidden="true"><use href="#play"/></svg>'
    button.append(ref[id].name)
    button.title='播放 PixelFX 的 '+ref[id].name+' 与重制方案'
    button.onclick=()=>{mode='ref';benchmark=id;if(view==='full')view='2';syncLink();select(true)}
    return button
  }))
}
async function select(auto=false){
  const request=++seq, g=game[trial],r=ref[benchmark]
  ready=false;hasPlayed=false;pause()
  for(const el of all('button[data-sound], #toggle, #restart'))el.disabled=true
  const inRef=mode==='ref'
  hit=inRef?Math.max(g.hit,Math.round(anchors[benchmark]*60/r.fps)):g.hit
  g0=hit-g.hit;r0=hit-Math.round(anchors[benchmark]*60/r.fps)
  total=Math.max(g.frames.length+g0,inRef&&!['wind','corona'].includes(benchmark)?r0+Math.ceil(r.n*60/r.fps):0)
  marks=[...profiles[trial].phase.map(d=>hit+d),g0+g.drop+5]
  frame=inRef?hit+({wind:5,reap:24,stone:8,sun:1,corona:3})[benchmark]:marks[1]
  $('#seek').max=total-1
  $('#impact').style.left='calc('+(hit/(total-1)*100)+'% + '+(7.5-15*hit/(total-1))+'px)'
  $('#message').hidden=true
  voices.new.src=g.root?g.root+scene+'-new.m4a':'media/'+trial+'-new.wav'
  voices.old.src=(g.root||'media/')+g.audio
  for(const v of Object.values(voices))v.preload='auto'
  soundControls()
  describe();setModeButtons();layout()
  const data=[...trackImages(g),...(inRef?trackImages(r):[])]
  try{
    await Promise.all(data.map(el=>el.decode()))
    if(seq!==request)return
    ready=true;draw()
    for(const el of all('button[data-sound], #toggle, #restart'))el.disabled=false
    if(auto)play(true)
  }catch(e){
    if(seq!==request)return
    $('#message').textContent='画面载入失败，请重新打开此页面。'
    $('#message').hidden=false
  }
}
function route(){
  const [id,side]=location.hash.slice(1).split('/')
  setScene(id)
  benchmark=profiles[trial].refs.includes(side)?side:profiles[trial].refs[0]
  mode=side?'ref':'game'
  if(mode==='ref'&&view==='full')view='2'
  select()
}
function syncLink(){
  const path='#'+scene+(mode==='ref'?'/'+benchmark:'')
  if(location.protocol!=='file:'&&path!==location.hash)history.replaceState(null,'',path)
}
all('[data-trial]').forEach(el=>el.onclick=()=>{
  setScene(el.dataset.trial);benchmark=profiles[trial].refs[0];syncLink();select()
})
$('#take').onchange=()=>{setScene($('#take').value);syncLink();select()}
all('[data-mode]').forEach(el=>el.onclick=()=>{
  mode=el.dataset.mode
  if(mode==='ref'&&view==='full')view='2'
  syncLink();select()
})
all('[data-view]').forEach(el=>el.onclick=()=>{view=el.dataset.view;setModeButtons();layout()})
all('[data-cue]').forEach(el=>el.onclick=()=>{
  if(el.dataset.cue==='4'){view='full';setModeButtons();layout()}
  jump(marks[Number(el.dataset.cue)])
})
$('#toggle').onclick=()=>playing?pause():play(!hasPlayed)
let hasPlayed=false
$('#restart').onclick=()=>play(true)
$('#back').onclick=()=>jump(frame-1)
$('#forward').onclick=()=>jump(frame+1)
$('#speed').onchange=e=>{speed=Number(e.target.value);if(playing)play()}
$('#repeat').onclick=e=>{loop=!loop;e.currentTarget.setAttribute('aria-pressed',String(loop))}
all('button[data-sound]').forEach(el=>el.onclick=()=>{
  mix=el.dataset.sound
  muted=false
  $('#message').hidden=true
  soundControls()
  play(true)
})
$('#sound').onclick=()=>{
  muted=!muted
  soundControls()
  soundAt()
}
$('#seek').oninput=e=>jump(Number(e.target.value))
document.addEventListener('keydown',e=>{
  if(e.altKey||e.metaKey||e.ctrlKey||['SELECT','INPUT'].includes(e.target.tagName))return
  if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();jump(frame+(e.key==='ArrowLeft'?-1:1))}
  if(e.code==='Space'&&!e.target.closest('button,a')){e.preventDefault();$('#toggle').click()}
})
document.addEventListener('visibilitychange',()=>{if(document.hidden)pause()})
window.addEventListener('resize',layout)
window.addEventListener('hashchange',route)
route()
