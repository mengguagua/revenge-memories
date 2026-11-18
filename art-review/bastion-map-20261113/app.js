(()=>{'use strict';
const D=window.BASTION_DATA,R=window.BASTION_RENDER,$=s=>document.querySelector(s),scene=$('#scene');
const directions=['北侧','东北','东侧','西侧','范围外'];
let mode='cast',tier=0,time=0,playing=false,last=0,rolls=D.default_rolls.slice(),seed=113,turn=0,footAudit=null,selectedEnemy=3,selectedFx=null;
const duration=()=>mode==='cast'?D.duration:D.reaction_duration;
function setPlaying(value){playing=value;$('#play').textContent=value?'暂停':'播放';}
function rowNodes(v){
 return v.targets.map((h,i)=>{
  const info=R.enemyInfo(v,i,{mode,time,turn});const row=document.createElement('button');row.type='button';row.className='target-row'+(info.active?' ok':'')+(!h.inside?' outside':'');row.setAttribute('aria-pressed',String(selectedEnemy===i));row.setAttribute('aria-label',directions[i]+'敌兵，查看详情');row.dataset.enemy=String(i);
  const symbol=document.createElement('span');symbol.className='target-symbol';
  if(info.active){const im=document.createElement('img');im.src='assets/taunt.png';im.alt='已被嘲讽';symbol.append(im);}else{symbol.classList.add('neutral-symbol');symbol.textContent='·';}
  const name=document.createElement('span');name.className='name';name.textContent=directions[i];
  const damage=document.createElement('span');damage.className='damage';damage.textContent=h.inside?'−'+h.damage+' HP':'不受伤';
  const result=document.createElement('span');result.className='result';result.textContent=({outside:'范围外',pending:'待判定',taunted:'嘲讽生效',expired:'已解除',resisted:'未被嘲讽'})[info.state];
  row.append(symbol,name,damage,result);row.addEventListener('click',()=>inspectEnemy(i,true));return row;
 });
}
function enemyDetail(v){
 const h=R.enemyInfo(v,selectedEnemy,{mode,time,turn});const m=D.members[selectedEnemy+2];
 $('#enemy-name').textContent=directions[selectedEnemy]+'敌兵 · 士兵';$('#enemy-basic').textContent='生命 '+h.hp+'/'+h.maxHp+'　物防 '+h.defence;
 $('#enemy-view-turn').textContent='第'+(3+turn)+'回合'+(turn>0?' · 状态快照':'');R.enemyPortrait($('#enemy-portrait'),selectedEnemy);
 const status=$('#enemy-status');status.replaceChildren();status.dataset.state=h.state;status.dataset.remaining=String(h.remainingEnemyPhases);status.dataset.target=h.forcedTarget||'';
 const pill=document.createElement('span');pill.className='enemy-state'+(h.active?' active':'');
 if(h.active){const icon=document.createElement('span');icon.className='enemy-count-icon';const im=document.createElement('img');im.src='assets/taunt.png';im.alt='嘲讽图标';const count=document.createElement('b');count.textContent='1';icon.append(im,count);pill.append(icon);}
 const label=document.createElement('strong');label.textContent=({taunted:'已被嘲讽',resisted:'未被嘲讽',outside:'未被嘲讽 · 范围外',pending:'尚未判定',expired:'嘲讽已解除'})[h.state];pill.append(label);status.append(pill);
 $('#enemy-target').textContent=h.active?h.forcedTargetName+' · 壁垒卫士':h.state==='pending'?'等待本次判定':'无本技能限制';
 $('#enemy-duration').textContent=h.active?'1次敌方阶段':h.state==='pending'?'尚未施加':'无';
 $('#enemy-damage').textContent=h.active?'最终伤害减半':'无本技能减伤';
 $('#enemy-counter').textContent=h.active?'不会反击本单位':'按正常规则';
 $('#enemy-note').textContent=({taunted:'只能攻击奥托；下一己方阶段开始时，嘲讽图标与目标限制一起解除。',resisted:'本次抵抗成功，可正常选择合法目标。没有红色头盔标记。',outside:'在九宫格外，本次不受伤、不进行嘲讽判定。',pending:'播放到0.52秒后的判定，或点“看判定结果”。',expired:'有效的敌方阶段已结束，恢复正常目标选择、伤害与反击规则。'})[h.state];
 $('#enemy-expiry').textContent=turn>0?'返回施放回合':'看解除后';
 $('#enemy-result').disabled=h.state!=='pending';
 $('#enemy-status').dataset.audit=JSON.stringify(h);
}
function clearFx(){selectedFx=null;$('#fx-solo').checked=false;}
function inspectEnemy(index,scroll=false){clearFx();selectedEnemy=index;setPlaying(false);if(turn===0&&mode==='guard'){changeMode('cast');time=.68;}if(turn===0&&time<D.taunt_at)time=.68;preview();if(scroll)$('.enemy-detail').scrollIntoView({behavior:'smooth',block:'start'});}
function stateRows(v){
 const debuff=tier===2?Math.max(0,2-turn):0,taunt=turn===0&&v.successes>0;$('#turn-caption').textContent=['战吼之后','嘲讽已结束','破绽已恢复'][turn];let html='';
 if(taunt)html+='<span class="status-pill"><img src="assets/taunt.png" alt="">镇阵 · 1次敌方阶段</span>';
 if(debuff)html+='<span class="status-pill debuff"><img src="assets/armour.png" alt="">破绽 · 物防−4 · '+debuff+'回合</span>';
 if(!taunt&&!debuff)html='<span class="status-pill">无该MAP的临时状态</span>';
 $('#turn-status').innerHTML=html;const finalDef=v.baseDef-(debuff?4:0);
 $('#turn-taunt').textContent=taunt?'受嘲讽者攻击：伤害减半 · 不反击':'嘲讽已消失：恢复普通攻击/反击规则';$('#turn-defence').textContent='物防 '+v.baseDef+' → '+Math.max(0,finalDef)+(debuff?'（破绽剩余'+debuff+'回合）':'');
 $('#turn-text').textContent=turn===0&&v.successes===0?'本次没有敌人嘲讽成功，因此没有强制目标或半伤迎击。若为第三次施放，扣血与两回合破绽依然生效。':turn===0?(tier===2?'第三次使用后，破绽从本回合开始计时2回合。紧接的敌方阶段，嘲讽成功者只能攻击奥托；它们造成的伤害减半，奥托不反击。':'紧接的敌方阶段，嘲讽成功者只能攻击奥托。它们的直接攻击伤害减半，奥托不反击；本次没有物防下降代价。'):turn===1?(tier===2?'下一己方回合开始，嘲讽与镇阵结束。破绽还剩1回合，物防仍降低4点；接下来承受敌军攻击时已没有此次嘲讽带来的减伤保护。':'嘲讽与镇阵已结束，敌方恢复正常目标选择，奥托的反击回到普通规则。此次使用没有破绽代价。'):'再下一己方回合开始，第三次施放造成的破绽到期，物防恢复；状态图标与倒计时一同移除。';
 document.querySelectorAll('[data-turn]').forEach(b=>b.setAttribute('aria-pressed',String(+b.dataset.turn===turn)));
}
function preview(){
 const v=R.values(tier,rolls),fxOnly=$('#fx-solo').checked&&selectedFx!==null?selectedFx:null;
 const opts={mode,tier,time,rolls,turn,selectedEnemy,fxOnly};
 R.render(scene,{...opts,range:$('#range').checked});R.render($('#native'),{...opts,range:false});R.render($('#phone-scale'),{...opts,range:false});
 $('#clock').textContent=turn>0?'第'+(3+turn)+'回合状态':time.toFixed(2)+' / '+duration().toFixed(2)+' s';$('#seek').max=duration();$('#seek').value=turn>0?duration():time;
 $('#scene-title').textContent=turn>0?'嘲讽解除后的状态':mode==='cast'?'发动 MAP':'受嘲讽者来袭';
 $('#phase-chip').textContent=turn>0?'第'+(3+turn)+'回合 · 嘲讽已解除':mode==='guard'?(time<.32?'只能攻击壁垒卫士':time<.65?'减伤50% · 不反击':'收盾归位'):time<.08?'起势':time<.30?'压枪举盾':time<.48?'枪盾震响 · 单次伤害':time<.75?'逐人嘲讽判定':'收势 · 固守';
 $('#caster-hp').textContent=v.hpBefore+' → '+v.hpAfter;$('#caster-hp').className=tier>0?'costly':'';
 const defence=tier===2&&turn<2?v.defence:v.baseDef;$('#defence').textContent=v.baseDef+(defence!==v.baseDef?' → '+defence:'');$('#defence').className=defence!==v.baseDef?'costly':'';
 $('#risk').hidden=tier!==2||turn>=2;$('#risk strong').textContent='破绽 · 物防－4，剩余'+Math.max(0,2-turn)+'回合';
 $('#targets').replaceChildren(...rowNodes(v));$('#taunt-count').textContent=turn>0?'嘲讽已解除':(mode==='guard'||time>=D.taunt_at)?v.successes+' / 4 嘲讽成功':'每名敌人独立50%';$('#formula').textContent=v.raw+' ＋ '+v.equip+' − 3 − 敌方物防';
 $('#guard-numbers').textContent=turn>0?'已无本次嘲讽减伤':'伤害 '+v.incoming+' → '+v.halved+' · 反击0次';
 $('#guard-hp').textContent=turn>0?'奥托恢复普通受击与反击规则。':v.successes?'若受嘲讽者来袭：生命 '+v.hpAfter+' → '+Math.max(0,v.hpAfter-v.halved):'本次没有受嘲讽的攻击者';
 $('#guard-receipt strong').textContent=turn>0?'目标限制已解除':v.successes?'成功者只可攻击奥托':'本次无嘲讽成功目标';$('#guard-receipt > img').hidden=turn>0||v.successes===0;
 $('#guard-receipt > div > p').textContent=turn>0?'敌人可正常选择合法攻击目标。':'它们的攻击伤害减半，奥托不反击。';document.querySelector('[data-mode=guard]').disabled=v.successes===0;
 document.querySelectorAll('[data-mode]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.mode===mode&&turn===0)));document.querySelectorAll('[data-tier]').forEach(b=>b.setAttribute('aria-pressed',String(+b.dataset.tier===tier)));
 const item=selectedFx===null?null:R.catalog[selectedFx];$('#fx-active-label').textContent=item?'特效'+String(selectedFx+1).padStart(2,'0')+' · '+item.name+($('#fx-solo').checked?' · 单独查看':' · 对应时刻'):'全部特效 · 正常播放';
 document.querySelectorAll('[data-fx]').forEach(b=>b.setAttribute('aria-pressed',String(+b.dataset.fx===selectedFx)));document.querySelectorAll('.fx-card').forEach(c=>c.classList.toggle('is-current',+c.dataset.fxCard===selectedFx));
 stateRows(v);enemyDetail(v);window.BASTION_STATE={mode,tier,time,rolls:rolls.slice(),turn,values:v,feet:footAudit,audit:JSON.parse(scene.dataset.audit)};
}
function changeMode(value,keepFx=false){if(!keepFx){selectedFx=null;$('#fx-solo').checked=false;}mode=value;turn=0;time=0;setPlaying(false);const labels=mode==='cast'?[[.12,'压枪举盾'],[.32,'一次震响'],[.56,'逐人判定'],[1.22,'收势固守']]:[[.10,'锁定壁垒'],[.38,'挡住来袭'],[.56,'减半结算'],[1.08,'归位 · 不反击']];$('#phase-line').replaceChildren(...labels.map(([t,label])=>{let b=document.createElement('button');b.textContent=label;b.addEventListener('click',()=>{turn=0;setPlaying(false);time=t;preview();});return b;}));preview();}
function chooseFx(index,scroll=true){const item=R.catalog[index];selectedFx=index;if(item.mode==='guard'&&R.values(tier,rolls).successes===0)rolls=D.default_rolls.slice();if(item.mode==='guard'){const v=R.values(tier,rolls);selectedEnemy=(v.targets.find(h=>h.index===3&&h.taunted)||v.targets.find(h=>h.taunted)).index;}changeMode(item.mode,true);time=item.time;setPlaying(false);preview();if(scroll)$('#scene-title').scrollIntoView({behavior:'smooth',block:'start'});}
function buildFx(){
 for(const item of R.catalog){
  const quick=document.createElement('button');quick.dataset.fx=String(item.id);quick.textContent=String(item.id+1).padStart(2,'0')+' '+item.short;quick.addEventListener('click',()=>chooseFx(item.id,false));$('#fx-quick').append(quick);
  const card=document.createElement('article');card.className='fx-card';card.dataset.fxCard=String(item.id);const c=document.createElement('canvas');c.width=128;c.height=128;c.setAttribute('aria-label',item.name+'原图');R.fxThumb(c,item.id);
  const body=document.createElement('div'),number=document.createElement('span'),title=document.createElement('h3'),period=document.createElement('p'),role=document.createElement('p'),button=document.createElement('button');number.className='kicker';number.textContent='TILE '+String(item.id+1).padStart(2,'0');title.textContent=item.name;period.className='fx-period';period.textContent=item.period;role.className='fx-role';role.textContent=item.role;button.dataset.fx=String(item.id);button.textContent='定位到这帧';button.addEventListener('click',()=>chooseFx(item.id));body.append(number,title,period,role,button);card.append(c,body);$('#fx-grid').append(card);
 }
}
function tick(now){const dt=last?(now-last)/1000:0;last=now;if(playing){time=Math.min(duration(),time+dt*Number($('#speed').value));if(time>=duration())setPlaying(false);preview();}requestAnimationFrame(tick);}
$('#play').addEventListener('click',()=>{if(turn>0||time>=duration()){turn=0;time=0;}setPlaying(!playing);preview();});$('#restart').addEventListener('click',()=>{turn=0;time=0;setPlaying(true);preview();});$('#seek').addEventListener('input',()=>{turn=0;time=Number($('#seek').value);setPlaying(false);preview();});$('#impact').addEventListener('click',()=>{turn=0;time=mode==='cast'?.60:.48;setPlaying(false);preview();});$('#range').addEventListener('change',preview);
$('#reroll').addEventListener('click',()=>{clearFx();rolls=rolls.map(()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed%100+1;});changeMode('cast');turn=0;time=.68;setPlaying(false);preview();});
$('#fx-solo').addEventListener('change',()=>{if($('#fx-solo').checked&&selectedFx===null)chooseFx(0,false);else preview();});$('#fx-all').addEventListener('click',()=>{$('#fx-solo').checked=false;selectedFx=null;preview();});
$('#enemy-result').addEventListener('click',()=>{clearFx();changeMode('cast');turn=0;time=.68;setPlaying(false);preview();});$('#enemy-expiry').addEventListener('click',()=>{const nextTurn=turn>0?0:1;clearFx();changeMode('cast');turn=nextTurn;time=turn>0?D.duration:.68;setPlaying(false);preview();});
scene.addEventListener('click',event=>{const box=scene.getBoundingClientRect(),x=(event.clientX-box.left)*192/box.width,y=(event.clientY-box.top)*128/box.height;let pick=-1,best=180;D.members.forEach((m,i)=>{const d=(x-m.point[0]-8)**2+(y-m.point[1]-6)**2;if(d<best){best=d;pick=i;}});if(pick>=2)inspectEnemy(pick-2,true);});
document.querySelectorAll('[data-mode]').forEach(b=>b.addEventListener('click',()=>changeMode(b.dataset.mode)));document.querySelectorAll('[data-tier]').forEach(b=>b.addEventListener('click',()=>{tier=Number(b.dataset.tier);preview();}));document.querySelectorAll('[data-turn]').forEach(b=>b.addEventListener('click',()=>{turn=Number(b.dataset.turn);clearFx();setPlaying(false);preview();}));document.querySelectorAll('[data-time]').forEach(b=>b.addEventListener('click',()=>{turn=0;time=Number(b.dataset.time);setPlaying(false);preview();}));
R.load().then(()=>{
 footAudit=R.feetCheck();document.body.dataset.feet=JSON.stringify(footAudit);R.rigBoard($('#poses'));R.fxBoard($('#fx-check'));buildFx();$('#pixel-audit').textContent='每帧原生64×64像素，透明轮廓为0/255二值；分区有限色阶。地图脚位与下腿'+footAudit.checks+'次采样核对。';
 const detail=$('#unit-detail'),ctx=detail.getContext('2d');ctx.imageSmoothingEnabled=false;const native=document.createElement('canvas');native.width=192;native.height=128;R.render(native,{mode:'cast',tier:0,time:0,range:false});ctx.drawImage(native,82,54,28,28,0,0,96,96);
 $('#loading').hidden=true;preview();document.body.dataset.ready='true';
 const q=new URLSearchParams(location.search);if(q.has('export')){document.body.classList.add('export-mode');const c=document.createElement('canvas');c.width=768;c.height=512;document.body.append(c);R.render(c,{mode:q.get('export')||'cast',tier:Number(q.get('tier')||0),time:Number(q.get('t')||.6),range:q.get('range')!=='0'});document.body.dataset.exportReady='true';}
 requestAnimationFrame(tick);
}).catch(e=>{$('#loading').textContent='载入失败：'+e.message;document.body.dataset.error=e.message;});
})();
