import {DURATION,ACTOR,CENTER,IMPACT,STATUS,values} from './rules.mjs';
import * as R from './render.mjs';
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)];
let kind='foot',tier=0,turn=0,time=.82,playing=false,last=0,selected=0,started=false,raf=0,preparing=false,runSerial=0;
let audioContext=null,buffers=new Map(),nodes=[],sounds=[];
const CUES=[['draw',.04,.55],['release',.30,.55],['flight',.36,.38],['impact',.60,.64]];
function stopSounds(){for(const n of nodes){try{n.stop();}catch{}}nodes=[];}
async function playSounds(serial){stopSounds();if(!$('#sound').checked)return;audioContext??=new (window.AudioContext||window.webkitAudioContext)();await audioContext.resume();await Promise.all(CUES.map(async([key])=>{if(buffers.has(key))return;const raw=await(await fetch('assets/'+key+'.wav')).arrayBuffer();buffers.set(key,await audioContext.decodeAudioData(raw));}));if(!playing||serial!==runSerial)return;const speed=Number($('#speed').value);sounds=[];for(const [key,t,gain] of CUES){if(t+1e-6<time)continue;const source=audioContext.createBufferSource(),amp=audioContext.createGain();source.buffer=buffers.get(key);source.playbackRate.value=speed;amp.gain.value=gain;source.connect(amp);amp.connect(audioContext.destination);source.start(audioContext.currentTime+(t-time)/speed);nodes.push(source);sounds.push({key,time:t});}document.body.dataset.audio=JSON.stringify({enabled:true,scheduled:sounds,loaded:[...buffers.keys()]});}
function setPlaying(value){playing=value;$('#play').textContent=value?'暂停':'播放动画';$('#play').setAttribute('aria-label',value?'暂停动画':'播放动画');if(!value){runSerial++;preparing=false;stopSounds();}}
function pressed(selector,key,value){for(const b of $$(selector))b.setAttribute('aria-pressed',String(b.dataset[key]===String(value)));}
function stateIcon(name){return name==='迟缓'?'slow':name==='破甲'?'broken-armour':'accuracy';}
function statusHTML(name,n){return '<span class="status-badge"><img src="assets/'+stateIcon(name)+'.png" alt=""><b>'+n+'</b></span>'+name+' · '+n+'回合';}
function update(){
 const v=R.render($('#scene'),{kind,tier,turn,time,range:$('#range').checked,selected});R.render($('#native'),{kind,tier,turn,time,range:$('#range').checked,selected});R.render($('#phone'),{kind,tier,turn,time,range:$('#range').checked,selected});
 $('#clock').textContent=(turn?DURATION:time).toFixed(2)+' / '+DURATION.toFixed(2)+' s';$('#seek').value=String(turn?DURATION:time);
 $('#phase').textContent=turn?'回合状态快照':time<.04?'就绪':time<.30?'拉弓 / 蓄势':time<.43?'离弦 / 仰射':time<IMPACT?'十字落箭':time<STATUS?'一次伤害结算':time<.96?'中心状态 / 收弓':'收势完成';
 $('#scene-caption').textContent=turn?'第'+(turn+1)+'回合 · 状态快照':'中心最远7格 · 外侧可到8格';
 pressed('[data-kind]','kind',kind);pressed('[data-tier]','tier',tier);pressed('[data-turn]','turn',turn);
 $('#actor-hp').textContent='40 → '+v.hpNow;
 $('#self-status').innerHTML=v.remaining?statusHTML('失准',v.remaining)+'<br>基础命中−15个百分点 · 80%→65%':tier===2?(turn>=2?'失准已解除，基础命中率恢复。':'第三次结算后获得失准，持续2回合。'):'本次无失准代价。';
 const targetEl=$('#targets');targetEl.replaceChildren();
 for(const h of v.targets){const b=document.createElement('button');b.className='target-row';b.dataset.target=String(h.index);b.setAttribute('aria-pressed',String(selected===h.index));b.setAttribute('aria-label','查看'+h.name+'详情');const a=document.createElement('span');a.textContent=h.name;const note=document.createElement('small');note.textContent=h.index===0?(h.active?h.status+' · '+h.remaining+'回合':v.hit?'中心状态'+(turn>=3?'已解除':'待施加'):'中心 · 命中后附加状态'):'仅受伤害 · 无附加效果';a.append(note);const d=document.createElement('span');d.className='loss';d.textContent='−'+h.damage;b.append(a,d);b.addEventListener('click',()=>inspect(h.index));targetEl.append(b);}
 const h=v.targets[selected];$('#enemy-name').textContent=h.name;$('#enemy-hp').textContent='生命 '+h.hpNow+' / '+h.hp;R.portrait($('#portrait'),kind,selected);
 $('#enemy-status').classList.toggle('active',h.active);$('#enemy-status').innerHTML=h.active?statusHTML(h.status,h.remaining):h.index!==0?'外围格 · 无本技能状态':turn>=3?'状态已解除':time<STATUS?'命中后为中心施加状态':'无状态';
 $('#enemy-status').dataset.state=h.active?h.status:(h.index!==0?'outer':turn>=3?'expired':'pending');$('#enemy-status').dataset.remaining=String(h.remaining);
 $('#enemy-def').textContent=h.def+(h.defNow!==h.def?' → '+h.defNow:'');$('#enemy-move').textContent=h.move+(h.moveNow!==h.move?' → '+h.moveNow:'');$('#enemy-def').classList.toggle('changed',h.defNow!==h.def);$('#enemy-move').classList.toggle('changed',h.moveNow!==h.move);
 $('#enemy-note').textContent=h.index===0?(h.active?(h.mounted?'迟缓：移动−1，物防不变。':'破甲：物防−1，移动不变。')+'来源：十字箭雨；同状态只刷新时长。':turn>=3?'已恢复原有物防与移动；本次伤害不会恢复。':'先按原物防计算这一次伤害，再附加状态。'):'这名敌人在十字外围格，即使骑马，也不会获得迟缓。';
 const center=v.targets[0];$('#timer-center').innerHTML=center.active?statusHTML(center.status,center.remaining)+(center.mounted?' · 移动−1':' · 物防−1'):turn>=3?'中心状态已解除，物防与移动恢复。':'命中后，中心状态持续3回合。';$('#timer-self').innerHTML=tier===2?(v.remaining?statusHTML('失准',v.remaining)+' · 命中−15个百分点':turn>=2?'自身失准已解除。':'第三次结算后施加失准。'):'第'+(tier+1)+'次使用，没有命中率代价。';
 document.body.dataset.preview=JSON.stringify({kind,tier,turn,time,playing,selected,...JSON.parse($('#scene').dataset.audit)});
}
function inspect(i){selected=i;setPlaying(false);if(!turn&&time<STATUS)time=.82;update();}
function tick(now){if(playing&&!preparing){if(last)time+=Math.min(.08,(now-last)/1000)*Number($('#speed').value);if(time>=DURATION){time=DURATION;setPlaying(false);}update();}last=now;raf=requestAnimationFrame(tick);}
async function start(reset=false){if(playing&&!reset){setPlaying(false);return;}if(reset||turn||time>=DURATION||!started)time=0;turn=0;started=true;preparing=true;const serial=++runSerial;setPlaying(true);update();try{await playSounds(serial);}catch(e){document.body.dataset.audioError=String(e);$('#self-status').textContent+=' 音效加载未完成，可关闭音效继续预览。';}if(serial===runSerial){preparing=false;last=0;}}
function seek(t){setPlaying(false);started=true;time=Math.max(0,Math.min(DURATION,Number(t)));turn=0;update();}
for(const b of $$('[data-kind]'))b.addEventListener('click',()=>{kind=b.dataset.kind;selected=0;setPlaying(false);if(time<STATUS)time=.82;update();});
for(const b of $$('[data-tier]'))b.addEventListener('click',()=>{tier=Number(b.dataset.tier);setPlaying(false);if(time<STATUS)time=.82;update();});
for(const b of $$('[data-turn]'))b.addEventListener('click',()=>{turn=Number(b.dataset.turn);time=DURATION;setPlaying(false);update();});
for(const b of $$('[data-time]'))b.addEventListener('click',()=>seek(b.dataset.time));
$('#play').addEventListener('click',()=>start());$('#restart').addEventListener('click',()=>start(true));$('#seek').addEventListener('input',()=>seek($('#seek').value));$('#range').addEventListener('change',update);$('#sound').addEventListener('change',()=>{if(!$('#sound').checked)stopSounds();});$('#speed').addEventListener('change',()=>{setPlaying(false);update();});$('#prev').addEventListener('click',()=>seek(time-1/30));$('#next').addEventListener('click',()=>seek(time+1/30));
$('#scene').addEventListener('click',ev=>{const r=$('#scene').getBoundingClientRect(),x=(ev.clientX-r.left)*256/r.width,y=(ev.clientY-r.top)*144/r.height;let index=-1,best=150;values(kind,tier).targets.forEach(h=>{let d=(x-h.x-8)**2+(y-h.y-7)**2;if(d<best){best=d;index=h.index;}});if(index>=0)inspect(index);});
const POSES=[['待机',0,0],['举弓',1,.08],['拉弦',2,.16],['满弓',3,.25],['离弦',4,.35],['收弓',5,.74]];
try{await R.load();for(const [name,index,t] of POSES){const b=document.createElement('button');b.className='pose-card';b.setAttribute('aria-label','查看'+name+'姿势');const c=document.createElement('canvas');c.width=128;c.height=128;R.poseThumb(c,index);const h=document.createElement('strong');h.textContent=name;const s=document.createElement('span');s.textContent=t.toFixed(2)+' s';b.append(c,h,s);b.addEventListener('click',()=>seek(t));$('#poses').append(b);}for(const bg of ['#192c35','#d8d7c6'])for(const t of [.12,.28,.42]){const c=document.createElement('canvas');c.width=176;c.height=240;c.setAttribute('aria-label','箭雨'+t+'秒'+(bg==='#192c35'?'深色':'浅色')+'背景');R.fxThumb(c,t,bg);$('#fx-check').append(c);}update();requestAnimationFrame(tick);document.body.dataset.ready='true';}catch(e){document.body.dataset.error=String(e);$('#phase').textContent='资源加载失败：'+e.message;throw e;}
