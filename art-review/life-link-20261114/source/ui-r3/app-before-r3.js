/* Isolated review prototype. No connection to the Godot runtime or save files. */
const $ = id => document.getElementById(id);
const canvas = $('game'), ctx = canvas.getContext('2d');
const C = {ink:'#eee8d2', muted:'#a8b6c6', gold:'#d6ba80', teal:'#9ed8bd', red:'#efaa98'};
const profiles = {pc:{w:426,h:240,x:0,y:0,bw:426},wide:{w:639,h:295,x:160,y:19,bw:364},compact:{w:444,h:250,x:116,y:5,bw:258}};
const roster = [
 {id:'hunapu',name:'胡纳普',job:'战士',max:31,portrait:'hunapu'},
 {id:'daan',name:'达恩',job:'弓箭手',max:23,portrait:'daan'},
 {id:'lance',name:'兰斯',job:'骑士',max:26,portrait:'lance'},
 {id:'roan',name:'罗恩',job:'弓箭手',max:23,portrait:'roan'},
 {id:'mireille',name:'米蕾',job:'修女',max:18,portrait:'mireille'},
 {id:'otto',name:'奥托',job:'士兵',max:22,portrait:'otto'}
];
const cases = {
 normal:{damage:10,hp:[31,23],desc:'敌人只命中一次，10点伤害由双方各承担5点；可暂停或拖动进度查看HP变化。'},
 odd:{damage:11,hp:[28,24],desc:'11点伤害：受击者承担6点，同伴分担5点。'},
 low:{damage:10,hp:[28,3],desc:'同伴仅3HP，最多分担2点并保留1HP，其余8点由受击者承担。'},
 one:{damage:10,hp:[28,1],desc:'同伴仅1HP时无法分担。用下方按钮治疗同伴，查看分担自动恢复。'},
 multi:{damage:10,hp:[28,6],desc:'连续两击，每击10点。第一击各5点，同伴降至1HP；第二击由受击者承担10点。'},
 aoe:{damage:10,hp:[28,24],desc:'同一次群攻同时命中两人，双方各受10点，不互相分担。'},
 cover:{damage:10,hp:[28,24],desc:'另一名同伴有效掩护优先分担5点，本次生命链接不触发；掩护伤害不再转移。'},
 lethal:{damage:10,hp:[4,24],desc:'直接受击者仅4HP，分担后仍承受5点并濒死；保留1HP只保护分担者。'}
};
const S = {profile:'pc',view:'settings',enabled:false,battleEnabled:false,chosen:[],pair:[],scenario:'normal',hp:[28,24],resolved:false,healUsed:false,skip:false,result:[],message:'',focused:'',battleStarted:false};
let motion=null, animationFrame=0, selectionTimers=[];
const images = {}, tinted = new Map(); let hits=[], audits=[], errors=[], snapshots=[];
const assets = {settings:'reference-settings.webp',wide:'reference-wide.webp',compact:'reference-compact.webp',world:'world.webp',battle:'battle.webp',border:'journal-border.png',center:'journal-center.png',button:'journal-panel.png',font12:'font12.png',font8:'font8.png',equipment:'icon-equipment.png',quest:'icon-quest.png',worldIcon:'icon-world.png',memories:'icon-memories.png',save:'icon-save.png',title:'icon-title.png',return:'icon-return.png',hunapu:'hunapu.png',daan:'daan.png',lance:'lance.png',roan:'roan.png',mireille:'mireille.png',otto:'otto.png'};
for(const [id,sprite] of Object.entries(ANIM.sprites))assets['body-'+id]=sprite.path;
assets.hitFx=ANIM.effects.hit.path;
assets.enemyPortrait='enemy-portrait.png';
function load(name,path){return new Promise((resolve,reject)=>{const im=new Image();im.onload=()=>{images[name]=im;resolve()};im.onerror=()=>reject(Error(path));im.src='assets/'+path})}
function rect(x,y,w,h){return {x,y,w,h}}
function image(name,x,y,w,h){ctx.drawImage(images[name],Math.round(x),Math.round(y),Math.round(w),Math.round(h))}
function colorAtlas(size,color){const key=size+color;if(tinted.has(key))return tinted.get(key);const im=images['font'+size],c=document.createElement('canvas');c.width=im.width;c.height=im.height;const cctx=c.getContext('2d');cctx.drawImage(im,0,0);cctx.globalCompositeOperation='source-in';cctx.fillStyle=color;cctx.fillRect(0,0,c.width,c.height);tinted.set(key,c);return c}
function glyph(ch,size){const g=FONT[size][ch];if(g)return g;return FONT[size]['？']}
function width(str,size=12){return [...str].reduce((n,ch)=>n+(glyph(ch,size)?.advance||size),0)}
function text(str,r,size=12,color=C.ink,center=true){
 const lines=String(str).split('\n'),lh=size===12?16:12,hh=size+(lines.length-1)*lh,top=Math.round(r.y+(r.h-hh)/2),atlas=colorAtlas(size,color);
 for(let i=0;i<lines.length;i++){
  const line=lines[i],tw=width(line,size);let x=Math.round(center?r.x+(r.w-tw)/2:r.x),y=top+i*lh;
  for(const ch of line){const g=glyph(ch,size);if(!g)continue;const q=g.rect;ctx.drawImage(atlas,q[0],q[1],q[2],q[3],x,y,q[2],q[3]);const b=g.ink||[0,0,q[2],q[3]];if(b[2]>0&&b[3]>0){const ink=rect(x+b[0],y+b[1],b[2],b[3]);const ok=ink.x>=r.x-.5&&ink.y>=r.y-.5&&ink.x+ink.w<=r.x+r.w+.5&&ink.y+ink.h<=r.y+r.h+.5;audits.push({text:line,ink,safe:r,ok});if(!ok)errors.push({text:line,ink,safe:r});}x+=g.advance;}
 }
}
function panel(r,selected=false){
 if(selected){ctx.save();ctx.shadowColor='#d8c48a66';ctx.shadowBlur=6;ctx.fillStyle='#344656';ctx.fillRect(r.x+3,r.y+3,r.w-6,r.h-6);ctx.restore()}
 const e=6,t=images.border;const tile=ctx.createPattern(images.center,'repeat');ctx.fillStyle=tile;ctx.fillRect(r.x+e,r.y+e,r.w-2*e,r.h-2*e);
 const dx=[r.x,r.x+e,r.x+r.w-e],dy=[r.y,r.y+e,r.y+r.h-e],dw=[e,r.w-e*2,e],dh=[e,r.h-e*2,e];
 for(let yy=0;yy<3;yy++)for(let xx=0;xx<3;xx++){if(xx===1&&yy===1)continue;ctx.drawImage(t,xx===0?0:xx===1?8:9,yy===0?0:yy===1?8:9,xx===1?1:8,yy===1?1:8,dx[xx],dy[yy],dw[xx],dh[yy])}
 if(selected){ctx.fillStyle='#c1c69a10';ctx.fillRect(r.x+e,r.y+e,r.w-2*e,r.h-2*e)}
}
function hotspot(id,label,r,fn,disabled=false,pressed){hits.push({id,label,r,fn,disabled,pressed})}
function button(id,label,r,fn,{disabled=false,selected=false,small=true}={}){panel(r,selected);text(label,rect(r.x+8,r.y+7,r.w-16,r.h-14),small?8:12,disabled?C.muted:selected?C.gold:C.ink);hotspot(id,label,r,fn,disabled,selected)}
function flat(id,label,r,fn,icon,selected=false){ctx.fillStyle=selected?'#354858':'#1e3045';ctx.fillRect(r.x,r.y,r.w,r.h);if(selected){ctx.save();ctx.shadowColor='#d4c18a50';ctx.shadowBlur=5;ctx.fillStyle='#ffffff06';ctx.fillRect(r.x+2,r.y+2,r.w-4,r.h-4);ctx.restore()}if(icon)image(icon,r.x+6,r.y+(r.h-16)/2,16,16);text(label,rect(r.x+27,r.y+4,r.w-54,r.h-8),12,selected?C.gold:'#c2cbd0');hotspot(id,label,r,fn,false,selected)}
function bg(kind,dim=false){
 const p=profiles[S.profile];ctx.fillStyle='#0c151f';ctx.fillRect(0,0,p.w,p.h);
 if(S.profile!=='pc')image(S.profile,0,0,p.w,p.h);
 ctx.save();ctx.translate(p.x,p.y);
 if(kind==='settings'){if(S.profile==='pc')image('settings',0,0,p.bw,240);}
 else {const sourceX=kind==='battle'?426-p.bw:Math.floor((426-p.bw)/2);ctx.drawImage(images[kind],sourceX,0,p.bw,240,0,0,p.bw,240);}
 if(dim){ctx.fillStyle=kind==='world'?'#071020b8':'#0810206b';ctx.fillRect(0,0,p.bw,240)}
}
function rowPortrait(u,r,chosen,slot){panel(r,chosen);const begin=audits.length,side=32;image(u.portrait,r.x+7,r.y+6,side,side);const tx=r.x+side+14,tw=r.w-side-22;text(u.name,rect(tx,r.y+6,tw,12),r.w<145?8:12,chosen?C.gold:C.ink,false);text('HP '+u.max+'/'+u.max,rect(tx,r.y+19,tw,8),8,C.muted,false);if(chosen)text(slot===1?'第一人':'第二人',rect(tx,r.y+29,tw,8),8,C.teal,false);else text(u.job,rect(tx,r.y+29,tw,8),8,C.muted,false);for(const a of audits.slice(begin)){const b=a.ink,safe=rect(r.x+6,r.y+6,r.w-12,r.h-12);if(b.x<safe.x||b.y<safe.y||b.x+b.w>safe.x+safe.w||b.y+b.h>safe.y+safe.h)errors.push({text:a.text,ink:b,safe,kind:'card-frame-clearance'});}}
function names(pair=S.pair){return pair.map(id=>roster.find(u=>u.id===id)).filter(Boolean)}
function stopSelection(){selectionTimers.forEach(clearTimeout);selectionTimers=[]}
function stopMotion(){cancelAnimationFrame(animationFrame);if(motion)motion.playing=false}
function startChoose(){stopSelection();stopMotion();motion=null;S.battleEnabled=S.enabled;S.chosen=[];S.pair=[];S.battleStarted=false;S.skip=false;S.message='';if(!S.battleEnabled){beginBattle(true);return}S.view='choose';render()}
function beginBattle(skip=false){stopSelection();S.pair=skip?[]:[...S.chosen];S.skip=skip;S.battleStarted=true;S.view='battle';setCase('normal',false);render();if(!skip)startAttack()}
function setCase(key,rerender=true){stopMotion();motion=null;S.scenario=key;const v=cases[key];S.hp=[...v.hp];if(S.pair.length===2)S.hp=key==='normal'?names().map(u=>u.max):S.hp.map((hp,i)=>Math.min(hp,names()[i].max));S.resolved=false;S.healUsed=false;S.result=[];S.message='';if(rerender)render()}
function gotoStep(step){stopSelection();stopMotion();if(step==='settings'){S.view='settings';S.message='';render();return}if(step==='choose'){S.enabled=true;startChoose();return}if(step==='battle'){if(S.pair.length!==2){S.enabled=true;S.battleEnabled=true;S.chosen=['hunapu','daan'];S.pair=[...S.chosen]}S.battleStarted=true;S.view='battle';setCase('normal',false);render();startAttack()}}
function drawSettings(W){
 const wide=W>=320&&S.profile!=='pc',r=rect(wide?10:Math.floor((W-242)/2),wide?9:5,wide?W-20:242,230);panel(r);
 text('设置',rect(r.x+12,r.y+10,r.w-24,18),12);
 const entries=[['部队整备','equipment'],['当前任务','quest'],['世界全图','worldIcon'],['剧情回忆','memories'],['生命链接','equipment'],['保存进度','save'],['返回标题','title'],['返回大地图','return']];
 const inset=14,y=r.y+35,gap=wide?3:2,rh=wide?31:22,cw=wide?(r.w-inset*2-6)/2:r.w-inset*2;
 entries.forEach(([name,icon],i)=>{const rr=rect(r.x+inset+(wide?i%2*(cw+6):0),y+(wide?Math.floor(i/2):i)*(rh+gap),cw,rh);flat('settings-'+i,name,rr,()=>{if(i===4){S.view='toggle';render()}else{S.message='本次只演示生命链接';render()}},icon,i===4);});
 if(wide)text('点选生命链接，调整开关',rect(r.x+12,r.y+185,r.w-24,28),8,C.muted);
}
function drawToggle(W){
 const r=rect(10,15,W-20,210);panel(r);text('生命链接',rect(22,28,W-44,18));
 text('每场战斗，选择两名同伴互相分担伤害。',rect(24,55,W-48,20),8,C.muted);
 const bw=Math.min(116,(W-64)/2),x=(W-bw*2-12)/2;
 button('enable','开启',rect(x,87,bw,30),()=>{S.enabled=true;S.message='';render()},{selected:S.enabled,small:false});
 button('disable','关闭',rect(x+bw+12,87,bw,30),()=>{S.enabled=false;S.message='';render()},{selected:!S.enabled,small:false});
 text('分担者至少保留1HP；不足部分由受击者承担。\n同时受到范围攻击时，各自承受伤害。',rect(25,130,W-50,33),8,C.ink);
 text('修改从下一场战斗生效',rect(25,168,W-50,13),8,C.gold);
 button('back-settings','返回设置',rect(24,190,(W-60)/2,26),()=>{S.view='settings';render()});
 button('next-choose','前往战前',rect(36+(W-60)/2,190,(W-60)/2,26),startChoose,{selected:true});
}
function drawChoose(W){
 const r=rect(8,0,W-16,240);panel(r);text('选择链接同伴',rect(20,13,W-40,18));const selectedNames=names(S.chosen);const instruction=S.chosen.length===0?'第一步：点选第一位同伴':S.chosen.length===1?'已选'+selectedNames[0].name+'，再选第二人':'已选好两人，点下方确认链接';text(instruction,rect(20,35,W-40,12),8,C.gold);
 const gap=6,cw=Math.floor((W-42)/2),x=18,y=55;
 roster.forEach((u,i)=>{const rr=rect(x+(i%2)*(cw+6),y+Math.floor(i/2)*49,cw,45),idx=S.chosen.indexOf(u.id);rowPortrait(u,rr,idx>=0,idx+1);hotspot('choose-'+u.id,u.name+(idx>=0?'，已选中':'，选择链接'),rr,()=>{stopSelection();if(idx>=0)S.chosen.splice(idx,1);else if(S.chosen.length<2)S.chosen.push(u.id);else S.message='已选两人，请先取消一人';render()},false,idx>=0)});
 text(S.message||('已选 '+S.chosen.length+'/2 · 再次点选可取消'),rect(20,200,W-40,8),8,S.message?C.gold:C.muted);
 button('skip-pair','本场不链接',rect(18,211,(W-44)/2,23),()=>beginBattle(true),{small:true});
 button('confirm-pair','确认链接',rect(26+(W-44)/2,211,(W-44)/2,23),()=>{S.view='confirm';S.message='';render()},{disabled:S.chosen.length!==2,selected:S.chosen.length===2});
}
function drawConfirm(W){
 const us=names(S.chosen),r=rect(12,17,W-24,205);panel(r);text('确认生命链接',rect(25,29,W-50,20));
 const cardW=Math.min(130,(W-54)/2),x=(W-cardW*2-14)/2;
 us.forEach((u,i)=>{const xx=x+i*(cardW+14);image(u.portrait,xx+(cardW-40)/2,65,40,40);text(u.name,rect(xx,112,cardW,16));text('HP '+u.max+'/'+u.max,rect(xx,134,cardW,12),8,C.muted)});
 text('互相分担伤害 · 不限距离\n本场战斗中不能更换链接对象',rect(25,156,W-50,28),8,C.gold);
 button('return-choose','重新选择',rect(26,190,(W-64)/2,26),()=>{S.view='choose';render()});button('start-battle','开始战斗',rect(38+(W-64)/2,190,(W-64)/2,26),()=>beginBattle(),{selected:true});
}
function splitAt(hp){const d=cases[S.scenario].damage,valid=S.battleEnabled&&S.pair.length===2&&hp.every(h=>h>0);if(S.scenario==='cover')return {own:d-5,shared:0,cover:5};if(S.scenario==='aoe')return {own:d,shared:0,aoe:true};const share=valid?Math.min(Math.floor(d/2),Math.max(0,hp[1]-1)):0;return {own:d-share,shared:share};}
const lead=.28,waveSpan=ANIM.attack.frames.length/ANIM.attack.fps+lead+.18,contactAt=lead+ANIM.attack.contact/ANIM.attack.fps;
function planAttack(initial){const events=[];let hp=[...initial];for(let i=0;i<(S.scenario==='multi'?2:1);i++){if(hp[0]<=0)break;const before=[...hp],split=splitAt(hp);hp[0]=Math.max(0,hp[0]-split.own);if(S.pair.length===2)hp[1]=Math.max(0,hp[1]-(split.aoe?cases[S.scenario].damage:split.shared));events.push({...split,before,after:[...hp],time:i*waveSpan+contactAt})}return events}
function startAttack(){stopMotion();if(motion?.type==='attack')S.hp=[...motion.initial];const initial=[...S.hp],events=planAttack(initial);S.result=[];S.resolved=false;motion={type:'attack',initial,events,elapsed:0,duration:events.length*waveSpan+.28,playing:true,last:performance.now(),phase:'准备',contactCount:0};render();animationFrame=requestAnimationFrame(animate)}
function syncMotion(){if(!motion)return;let hp=[...motion.initial],count=0;for(const e of motion.events){if(motion.elapsed>=e.time){hp=[...e.after];count++}}S.hp=hp;motion.contactCount=count;if(motion.type==='attack')S.result=motion.events.slice(0,count).map(e=>({own:e.own,shared:e.shared,aoe:e.aoe,cover:e.cover}));S.resolved=motion.type==='attack'&&motion.elapsed>=motion.duration;motion.phase=motion.elapsed>=motion.duration?'完成':motion.type==='heal'?'治疗回复':(()=>{const local=motion.elapsed%waveSpan;if(local<lead)return '准备';if(local<contactAt)return '攻击';if(local<contactAt+.60){const e=motion.events[Math.floor(motion.elapsed/waveSpan)];return e?.shared>0?'命中 · 链接分担':S.scenario==='one'?'命中 · 暂停分担':'命中 · HP变化'}return '收势与回位'})()}
function animate(now){if(!motion?.playing)return;motion.elapsed=Math.min(motion.duration,motion.elapsed+(now-motion.last)/1000);motion.last=now;syncMotion();if(motion.elapsed>=motion.duration)motion.playing=false;render(motion.playing);if(motion.playing)animationFrame=requestAnimationFrame(animate)}
function seek(time){stopMotion();if(!motion)startAttack();stopMotion();motion.elapsed=Math.max(0,Math.min(motion.duration,time));syncMotion();render()}
function pauseResume(){if(!motion){startAttack();return}if(motion.elapsed>=motion.duration){startAttack();return}if(motion.playing)stopMotion();else{motion.playing=true;motion.last=performance.now();animationFrame=requestAnimationFrame(animate)}render()}
function displayedHP(){if(!motion)return [...S.hp];let hp=[...motion.initial];for(const e of motion.events){if(motion.elapsed<e.time)break;const progress=Math.min(1,(motion.elapsed-e.time)/.48),ease=1-(1-progress)**2;hp=e.before.map((v,i)=>v+(e.after[i]-v)*ease)}return hp}
function heal(){if(S.hp[0]===0||S.hp[1]===0||S.pair.length!==2)return;stopMotion();const before=[...S.hp],after=[S.hp[0],Math.min(names()[1].max,S.hp[1]+10)];S.resolved=false;S.healUsed=true;S.result=[];motion={type:'heal',initial:before,events:[{before,after,time:.20,own:0,shared:0}],duration:1.35,elapsed:0,playing:true,last:performance.now(),phase:'治疗回复',contactCount:0};render();animationFrame=requestAnimationFrame(animate)}
function body(id,frame,x,y,shake=0,alpha=1,poseFlip=false){const sprite=ANIM.sprites[id],q=sprite.frames[frame]||sprite.frames[sprite.idle],flip=(id==='enemy')!==poseFlip,offset=flip&&frame<sprite.sourceCount?sprite.flipOrigin[0]:0;ctx.save();ctx.globalAlpha=alpha;ctx.translate(Math.round(x-sprite.anchor[0]+shake+offset+(flip?q[2]:0)),Math.round(y-sprite.anchor[1]));ctx.scale(flip?-1:1,1);ctx.drawImage(images['body-'+id],q[0],q[1],q[2],q[3],0,0,q[2],q[3]);ctx.restore()}
function hitEffect(x,y,age){const f=ANIM.effects.hit,i=Math.floor(age*f.fps);if(i<0||i>=f.frames)return;const col=i%f.columns,row=Math.floor(i/f.columns);ctx.drawImage(images.hitFx,col*f.size[0],row*f.size[1],f.size[0],f.size[1],Math.round(x-f.pivot[0]),Math.round(y-f.pivot[1]),f.size[0],f.size[1])}
function healthCard(u,hp,r,kind,flash=0){panel(r,flash>0);const compact=r.w<95,sz=compact?16:20;image(u.portrait,r.x+8,r.y+8,sz,sz);text(u.name,rect(r.x+sz+12,r.y+8,r.w-sz-20,sz),compact?8:12,kind==='partner'?C.gold:C.ink);text('HP '+Math.ceil(hp)+'/'+u.max,rect(r.x+8,r.y+34,r.w-16,10),8,C.ink);const slots=Math.min(26,u.max),gap=1,bw=Math.max(1,Math.floor((r.w-16)/slots)-gap),total=slots*(bw+gap)-gap,bx=r.x+(r.w-total)/2,fill=hp/u.max*slots;for(let i=0;i<slots;i++){ctx.fillStyle=i<fill?(kind==='enemy'?'#d3a397':kind==='partner'?'#a6cebd':'#b6c9e1'):'#455360';ctx.fillRect(Math.round(bx+i*(bw+gap)),r.y+51,bw,5)}text(kind==='enemy'?'敌方':kind==='partner'?(S.hp[1]===1?'1HP · 暂停分担':'链接同伴'):'直接受击',rect(r.x+7,r.y+62,r.w-14,9),8,kind==='partner'&&S.hp[1]===1?C.gold:C.muted)}
function drawBattle(W){
 const us=names(),linked=S.battleEnabled&&us.length===2;if(!linked&&!motion)return;
 const target=linked?us[0]:roster[0],partner=linked?us[1]:null,shown=displayedHP(),arena=(W-256)/2,feet=126;
 ctx.fillStyle='#0b121c';ctx.fillRect(0,0,W,240);ctx.fillStyle='#101d2b';ctx.fillRect(0,124,W,116);
 const current=motion?.type==='attack'?motion.events[Math.min(motion.events.length-1,Math.floor(motion.elapsed/waveSpan))]:null,age=current?motion.elapsed-current.time:-100,attackTick=motion?.type==='attack'?Math.floor(((motion.elapsed%waveSpan)-lead)*ANIM.attack.fps):-1;
 text(motion?.type==='heal'?'同伴得到治疗':S.scenario==='aoe'?'范围攻击同时命中双方':'士兵攻击'+target.name,rect(12,10,W-24,16),8,C.muted);
 if(S.scenario!=='aoe'||motion?.type==='heal'){
  const attacking=motion?.type==='attack'&&attackTick>=0&&attackTick<ANIM.attack.frames.length,pose=attacking?ANIM.attack.frames[attackTick]:null;
  body('enemy',pose?.frame??ANIM.sprites.enemy.idle,arena+64+(pose?.offset[0]||0),feet+(pose?.offset[1]||0),0,1,pose?.flip||false);
  const reaction=age>=0&&age<.6?ANIM.sprites[target.id].reaction[Math.min(ANIM.sprites[target.id].reaction.length-1,Math.floor(age*60))]:null;
  const fatal=motion?.events.find(e=>e.after[0]===0),fade=fatal?Math.max(0,1-Math.max(0,motion.elapsed-fatal.time-.35)/.55):1;
  body(target.id,reaction?.frame??ANIM.sprites[target.id].idle,arena+176,feet,reaction?.shake||0,(reaction?.tint??1)*fade);
  if(motion?.type==='attack'&&age>=0)hitEffect(arena+176,feet-8,age);
 }else{ctx.drawImage(images.battle,426-W,0,W,128,0,0,W,128);ctx.fillStyle='#08131b9c';ctx.fillRect(0,0,W,128);text('双方承受各自伤害\n本次不互相分担',rect(20,39,W-40,42),12,C.ink)}
 if(age>=.05&&age<.85&&motion?.type==='attack')text('-'+current.own,rect(arena+150,65-Math.round(age*12),64,18),12,C.red);
 const count=linked?3:2,gap=5,cw=Math.floor((W-22-gap*(count-1))/count),start=Math.round((W-count*cw-gap*(count-1))/2),cardY=134,cardH=77;
 healthCard({name:'士兵',portrait:'enemyPortrait',max:22},22,rect(start,cardY,cw,cardH),'enemy');
 healthCard(target,shown[0],rect(start+(cw+gap),cardY,cw,cardH),'target',age>=0&&age<.45?.2:0);
 if(linked){const pr=rect(start+2*(cw+gap),cardY,cw,cardH),sharing=motion?.type==='attack'&&current?.shared>0&&age>=0&&age<.8;healthCard(partner,shown[1],pr,'partner',sharing?.3:0);if(sharing)text('分担 -'+current.shared,rect(pr.x,112-Math.round(age*6),pr.w,15),8,C.teal);if(motion?.type==='heal'&&motion.elapsed>=.2&&motion.elapsed<1.1)text('治疗 +'+(motion.events[0].after[1]-motion.initial[1]),rect(pr.x,113,pr.w,15),8,C.teal)}
 let status=linked?(S.hp[0]===0?'同伴濒死，链接终止':S.hp[1]===1?'同伴仅1HP，暂停替你分担':S.healUsed?'生命链接已恢复分担':target.name+' · '+partner.name+' 生命链接'):'';
 if(S.scenario==='cover'&&current&&age>=0)status='掩护优先，本击链接不触发';
 if(S.scenario==='aoe'&&linked)status='双方同时受击，本次不分担';
 if(status){panel(rect(8,215,W-16,23));text(status,rect(17,222,W-34,9),8,S.hp[0]===0?C.red:C.gold)}
}
function render(frameOnly=false){
 const p=profiles[S.profile];if(canvas.width!==p.w||canvas.height!==p.h){canvas.width=p.w;canvas.height=p.h}ctx.imageSmoothingEnabled=false;hits=[];audits=[];errors=[];
 const screen=$('screen');screen.style.aspectRatio=p.w+'/'+p.h;screen.style.maxWidth=(p.w*2)+'px';screen.style.width='100%';
 const menu=S.view==='settings'||S.view==='toggle';bg(menu?'settings':S.view==='battle'?'battle':'world',!menu&&S.view!=='battle');
 const draw={settings:drawSettings,toggle:drawToggle,choose:drawChoose,confirm:drawConfirm,battle:drawBattle}[S.view];draw(p.bw);ctx.restore();
 const h=$('hotspots');if(!frameOnly){const active=document.activeElement?.id;h.replaceChildren();for(const item of hits){const b=document.createElement('button');b.type='button';b.className='hit';b.id=item.id;b.setAttribute('aria-label',item.label);if(item.pressed!==undefined)b.setAttribute('aria-pressed',String(item.pressed));b.style.left=(item.r.x+p.x)/p.w*100+'%';b.style.top=(item.r.y+p.y)/p.h*100+'%';b.style.width=item.r.w/p.w*100+'%';b.style.height=item.r.h/p.h*100+'%';b.disabled=item.disabled;b.onclick=()=>{S.message='';item.fn()};h.append(b)}if(active&&$(active)&&!$(active).disabled)$(active).focus({preventScroll:true})}
 const step=menu?'settings':['choose','confirm'].includes(S.view)?'choose':'battle';
 document.querySelectorAll('[data-step]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.step===step)));document.querySelectorAll('[data-profile]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.profile===S.profile)));document.querySelectorAll('[data-case]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.case===S.scenario)));
 $('simulation').hidden=S.view!=='battle'||(!S.pair.length&&!motion);$('case-description').textContent=cases[S.scenario].desc;$('swap-target').disabled=S.pair.length!==2||motion?.playing;$('take-hit').textContent=motion?.type==='attack'?'重播攻击':'播放攻击';$('heal-partner').disabled=Boolean(motion?.playing)||S.pair.length!==2||S.hp[0]===0||S.hp[1]===0||S.hp[1]>=names()[1]?.max;
 $('pause-animation').textContent=motion&&motion.elapsed>=motion.duration?'播放完毕':motion?.playing?'暂停':'继续播放';$('pause-animation').disabled=!motion||motion.elapsed>=motion.duration;$('impact-frame').disabled=!motion||motion.type!=='attack';
 $('animation-phase').textContent=motion?.phase||'等待播放';$('animation-time').textContent=(motion?.elapsed||0).toFixed(1)+' / '+(motion?.duration||waveSpan+.28).toFixed(1)+' 秒';$('timeline').value=motion?Math.round(motion.elapsed/motion.duration*1000):0;
 $('selection-guide').hidden=!['choose','confirm'].includes(S.view);const stage=S.view==='confirm'?2:Math.min(2,S.chosen.length);document.querySelectorAll('[data-selection-stage]').forEach(el=>el.dataset.active=String(Number(el.dataset.selectionStage)===stage));const chosenNames=names(S.chosen).map(u=>u.name);$('selection-status').textContent=chosenNames.length===0?'开启后的选人流程：点击游戏中的任一头像或姓名，选择第一人。':chosenNames.length===1?'第一人：'+chosenNames[0]+'。再点一名同伴；再次点已选角色可取消。':'已选：'+chosenNames.join('、')+'。点击“确认链接”，核对后开始战斗。';
 const titles={settings:'设置 · 增加生命链接入口',toggle:'设置 · 生命链接开关',choose:'开启后的选人交互 · 点选两人',confirm:'战前整备 · 确认两人',battle:!S.pair.length&&!motion?'雪原村战场':'实机角色动作 · 生命链接分担动画'};
 $('scene-title').textContent=titles[S.view];$('dimensions').textContent=p.w+' × '+p.h+' 原生像素';canvas.setAttribute('aria-label',titles[S.view]);
 const captions={settings:'点击“生命链接”设置开关；顶部“链接选人”和“战斗分担动画”可直接打开对应示例。',toggle:'关闭时直接进入原有战场；开启时在战前选择链接同伴。',choose:'先点第一人，再点第二人，最后点“确认链接”。也可以播放选人过程。',confirm:'核对链接双方，点“开始战斗”播放分担动画；点“重新选择”返回。',battle:S.pair.length?'攻击动作来自现行游戏；同伴通过头像、分担数字与HP反馈，不进入攻击镜头。':'直接进入原有战场，没有“未开启”提示框。顶部可直接查看开启后的选人与分担示例。'};
 $('caption').textContent=S.message&&S.view==='settings'?S.message:captions[S.view];$('announce').textContent=titles[S.view]+(S.view==='battle'?'，双方HP '+S.hp.join('、'):'');
 window.previewAudit={profile:S.profile,view:S.view,errors:[...errors],glyphCount:audits.length,hotspots:hits.map(h=>({id:h.id,label:h.label,rect:h.r,disabled:h.disabled})),state:JSON.parse(JSON.stringify(S)),motion:motion?{type:motion.type,elapsed:motion.elapsed,duration:motion.duration,phase:motion.phase,playing:motion.playing,contactCount:motion.contactCount,contactTimes:motion.events.map(e=>e.time),displayHP:displayedHP()}:null};
 canvas.dataset.audit=JSON.stringify(window.previewAudit);if(!frameOnly){snapshots.push({profile:S.profile,view:S.view,errors:[...errors]});if(snapshots.length>200)snapshots.shift();try{canvas.dataset.nativeCapture=canvas.toDataURL('image/png')}catch{delete canvas.dataset.nativeCapture}}window.previewHistory=snapshots;
}
document.querySelectorAll('[data-step]').forEach(b=>b.onclick=()=>gotoStep(b.dataset.step));
document.querySelectorAll('[data-profile]').forEach(b=>b.onclick=()=>{S.profile=b.dataset.profile;render()});
document.querySelectorAll('[data-case]').forEach(b=>b.onclick=()=>{setCase(b.dataset.case,false);startAttack()});
$('reset').onclick=()=>{stopSelection();stopMotion();motion=null;Object.assign(S,{view:'settings',enabled:false,battleEnabled:false,chosen:[],pair:[],scenario:'normal',hp:[28,24],resolved:false,healUsed:false,skip:false,result:[],message:'',battleStarted:false});render()};
$('swap-target').onclick=()=>{if(S.pair.length!==2)return;S.pair.reverse();setCase(S.scenario)};
$('take-hit').onclick=startAttack;$('pause-animation').onclick=pauseResume;$('impact-frame').onclick=()=>seek((motion?.events[0]?.time||contactAt)+.24);$('timeline').oninput=e=>{if(motion)seek(Number(e.target.value)/1000*motion.duration)};$('heal-partner').onclick=heal;$('restart-battle').onclick=()=>{S.enabled=true;startChoose()};
$('play-selection').onclick=()=>{S.enabled=true;startChoose();selectionTimers=[setTimeout(()=>{S.chosen=['hunapu'];render()},650),setTimeout(()=>{S.chosen=['hunapu','daan'];render()},1450),setTimeout(()=>{S.view='confirm';render()},2400)]};
document.addEventListener('keydown',e=>{if(e.key==='Escape'||e.key.toLowerCase()==='x'){stopSelection();if(S.view==='toggle')S.view='settings';else if(S.view==='confirm')S.view='choose';else if(S.view==='choose'&&S.chosen.length)S.chosen.pop();else if(S.view==='choose')S.view='toggle';else return;e.preventDefault();render()}else if(S.view==='choose'&&['ArrowLeft','ArrowRight','ArrowUp','ArrowDown'].includes(e.key)){e.preventDefault();const id=document.activeElement?.id.replace('choose-',''),current=Math.max(0,roster.findIndex(u=>u.id===id)),delta={ArrowLeft:-1,ArrowRight:1,ArrowUp:-2,ArrowDown:2}[e.key];$('choose-'+roster[(current+delta+roster.length)%roster.length].id).focus()}else if(e.key.toLowerCase()==='z'&&['choose','confirm'].includes(S.view)){e.preventDefault();const id=document.activeElement?.id;if(id&&$(id)?.classList.contains('hit'))$(id).click();else if(S.view==='choose'&&S.chosen.length===2)$('confirm-pair').click();else if(S.view==='confirm')$('start-battle').click();else $('choose-hunapu').click()}});
Promise.all(Object.entries(assets).map(([k,p])=>load(k,p))).then(()=>{render();document.documentElement.dataset.ready='true'}).catch(error=>{$('load-error').hidden=false;console.error(error)});
