/* Isolated review prototype. No connection to the Godot runtime or save files. */
const $ = id => document.getElementById(id);
const canvas = $('game'); let ctx = canvas.getContext('2d');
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
const HUD_STATS = {"hunapu":{"defence":6,"speed":6},"daan":{"defence":4,"speed":4},"lance":{"defence":7,"speed":7},"roan":{"defence":4,"speed":4},"mireille":{"defence":1,"speed":5},"otto":{"defence":6,"speed":4}};
roster.forEach(u=>Object.assign(u,HUD_STATS[u.id]));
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
const S = {profile:'pc',view:'settings',enabled:false,battleEnabled:false,chosen:[],pair:[],scenario:'normal',hp:[28,24],resolved:false,healUsed:false,skip:false,result:[],message:'',focused:'',battleStarted:false,configuredPair:[],draftEnabled:false,rosterPage:0,reviewFixture:false,detailId:'hunapu'};
let motion=null, animationFrame=0, selectionTimers=[];
const images = {}, tinted = new Map(); let hits=[], audits=[], errors=[], snapshots=[], layoutAudit=[];
const assets = {settings:'reference-settings.webp',wide:'reference-wide.webp',compact:'reference-compact.webp',world:'world.webp',battle:'battle.webp',border:'journal-border.png',center:'journal-center.png',button:'journal-panel.png',font12:'font12.png',font8:'font8.png',equipment:'icon-equipment.png',quest:'icon-quest.png',worldIcon:'icon-world.png',memories:'icon-memories.png',save:'icon-save.png',title:'icon-title.png',return:'icon-return.png',hunapu:'hunapu.png',daan:'daan.png',lance:'lance.png',roan:'roan.png',mireille:'mireille.png',otto:'otto.png'};
for(const [id,sprite] of Object.entries(ANIM.sprites))assets['body-'+id]=sprite.path;
assets.hitFx=ANIM.effects.hit.path;
assets.enemyPortrait='enemy-portrait.png';
for(const [id,asset] of Object.entries(ART))assets['r3-'+id]=asset.path;
Object.assign(assets,REVIEW.assets);
function load(name,path){return new Promise((resolve,reject)=>{const im=new Image();im.onload=()=>{images[name]=im;resolve()};im.onerror=()=>reject(Error(path));im.src='assets/'+path+'?v=4d'})}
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

const artCache=new Map();
function artTexture(kind,w,h){
 const key=kind+':'+w+':'+h;if(artCache.has(key))return artCache.get(key);
 const source=images['r3-'+kind],sw=source.width,sh=source.height;
 const specs={dialog:[24,24,24,24,40,58],'main-hud':[12,12,12,12,22,34],'partner-hud':[8,8,8,8,20,20],button:[10,10,8,8,34,15],roster:[44,8,8,8,66,20],'toggle-on':[32,10,6,6,54,12],'toggle-off':[30,10,6,6,50,12]};
 const [l,r,t,b,sampleX,sampleY]=specs[kind]||specs.button;
 const c=document.createElement('canvas');c.width=w;c.height=h;const d=c.getContext('2d');d.imageSmoothingEnabled=false;
 const sx=Math.min(sw-r-8,Math.max(l,sampleX)),sy=Math.min(sh-b-8,Math.max(t,sampleY));
 const tile=document.createElement('canvas');tile.width=Math.min(16,sw-r-sx);tile.height=Math.min(16,sh-b-sy);tile.getContext('2d').drawImage(source,sx,sy,tile.width,tile.height,0,0,tile.width,tile.height);d.fillStyle=d.createPattern(tile,'repeat');d.fillRect(l,t,w-l-r,h-t-b);
 for(let x=l;x<w-r;x+=8){const n=Math.min(8,w-r-x);d.drawImage(source,sx,0,n,t,x,0,n,t);d.drawImage(source,sx,sh-b,n,b,x,h-b,n,b)}
 if(h===sh){d.drawImage(source,0,0,l,sh,0,0,l,sh);d.drawImage(source,sw-r,0,r,sh,w-r,0,r,sh)}else for(let y=t;y<h-b;y+=8){const n=Math.min(8,h-b-y);d.drawImage(source,0,sy,l,n,0,y,l,n);d.drawImage(source,sw-r,sy,r,n,w-r,y,r,n)}
 d.drawImage(source,0,0,l,t,0,0,l,t);d.drawImage(source,sw-r,0,r,t,w-r,0,r,t);d.drawImage(source,0,sh-b,l,b,0,h-b,l,b);d.drawImage(source,sw-r,sh-b,r,b,w-r,h-b,r,b);
 artCache.set(key,c);return c;
}
function artFrame(kind,r,selected=false,opacity=1){ctx.save();ctx.globalAlpha=opacity;if(selected){ctx.shadowColor='#bca57580';ctx.shadowBlur=5}ctx.drawImage(artTexture(kind,Math.round(r.w),Math.round(r.h)),Math.round(r.x),Math.round(r.y));ctx.restore()}
function artIcon(kind,r,opacity=1){const im=images['r3-'+kind],scale=Math.min(r.w/im.width,r.h/im.height),w=Math.round(im.width*scale),h=Math.round(im.height*scale);ctx.save();ctx.globalAlpha=opacity;ctx.drawImage(im,Math.round(r.x+(r.w-w)/2),Math.round(r.y+(r.h-h)/2),w,h);ctx.restore()}
function artButton(id,label,r,fn,{disabled=false,selected=false,small=false,kind='button'}={}){artFrame(kind,r,selected,disabled?.34:1);const size=small?8:12,left=kind.startsWith('toggle')?34:10;text(label,rect(r.x+left,r.y+6,r.w-left-10,r.h-12),size,disabled?'#73808c':selected?C.gold:C.ink);hotspot(id,label,r,fn,disabled,selected)}
function artHeading(label,r){artIcon('crest',rect(r.x+r.w/2-14,r.y,28,22));text(label,rect(r.x+24,r.y+25,r.w-48,14),12,C.ink)}
function pairBoard(pair,W,y=38){const x=Math.round(W/2-48);artIcon('pair',rect(x,y,96,44));for(let i=0;i<2;i++){const u=roster.find(u=>u.id===pair[i]),at=x+(i?63:9);if(u){image(u.portrait,at,y+10,24,24);if(S.view==='choose')hotspot('pair-slot-'+i,'取消'+u.name,rect(at-3,y+7,30,30),()=>{stopSelection();S.chosen.splice(i,1);render()},false,true)}text(u?u.name:(i?'第二人':'第一人'),rect(x-7+i*54,y+46,56,8),8,u?C.gold:C.muted)}}

function bg(kind,dim=false){
 const p=profiles[S.profile];ctx.fillStyle='#0c151f';ctx.fillRect(0,0,p.w,p.h);
 if(S.profile!=='pc')image(S.profile,0,0,p.w,p.h);
 ctx.save();ctx.translate(p.x,p.y);
 if(kind==='settings'){if(S.profile==='pc')image('settings',0,0,p.bw,240);}
 else {const sourceX=kind==='battle'?426-p.bw:Math.floor((426-p.bw)/2);ctx.drawImage(images[kind],sourceX,0,p.bw,240,0,0,p.bw,240);}
 if(dim){ctx.fillStyle=kind==='world'?'#071020b8':'#0810206b';ctx.fillRect(0,0,p.bw,240)}
}

function names(pair=S.pair){return pair.map(id=>roster.find(u=>u.id===id)).filter(Boolean)}
function stopSelection(){selectionTimers.forEach(clearTimeout);selectionTimers=[]}
function stopMotion(){cancelAnimationFrame(animationFrame);if(motion)motion.playing=false}
function openSettings(){stopSelection();stopMotion();motion=null;S.battleStarted=false;S.view='settings';S.message='';render()}
function openToggle(){S.draftEnabled=S.enabled;S.chosen=[...S.configuredPair];S.view='toggle';S.message='';render()}
function closeToggle(){stopSelection();S.draftEnabled=S.enabled;S.chosen=[...S.configuredPair];S.view='settings';render()}
function closeChoose(){stopSelection();S.chosen=[...S.configuredPair];S.view='toggle';S.message='';render()}
function startChoose(){if(!S.draftEnabled)return;stopSelection();stopMotion();motion=null;S.chosen=[...S.configuredPair];S.rosterPage=0;S.view='choose';S.message='';render()}
function confirmLink(){if(S.chosen.length!==2||!S.draftEnabled)return;stopSelection();S.configuredPair=[...S.chosen];S.enabled=true;S.view='toggle';S.message='';render()}
function disableLink(){S.draftEnabled=false;S.enabled=false;S.configuredPair=[];S.chosen=[];render()}
function enterBattle(){stopSelection();stopMotion();motion=null;S.battleEnabled=S.enabled&&S.configuredPair.length===2;S.pair=S.battleEnabled?[...S.configuredPair]:[];S.battleStarted=true;S.reviewFixture=false;S.detailId=S.pair[0]||'hunapu';S.view='map';setCase('normal',false);render()}
function setCase(key,rerender=true){stopMotion();motion=null;S.scenario=key;const v=cases[key];S.hp=[...v.hp];if(S.pair.length===2)S.hp=key==='normal'?names().map(u=>u.max):S.hp.map((hp,i)=>Math.min(hp,names()[i].max));S.resolved=false;S.healUsed=false;S.result=[];S.message='';if(rerender)render()}
function gotoStep(step){if(step==='map')enterBattle();else openSettings()}
function drawWorld(W){} // Keep the original world entry and styling; no added button.
function drawSettings(W){
 const pw=Math.min(W-16,326),r=rect(Math.floor((W-pw)/2),17,pw,206);panel(r);text('设置',rect(r.x+16,r.y+10,r.w-32,18),12);
 const entries=[['部队整备','equipment'],['当前任务','quest'],['世界全图','worldIcon'],['剧情回忆','memories'],['生命链接','r3-badge'],['保存进度','save'],['返回标题','title'],['返回大地图','return']];
 const inset=14,cw=Math.floor((r.w-inset*2-6)/2),top=r.y+37;
 entries.forEach(([label,icon],i)=>{const rr=rect(r.x+inset+i%2*(cw+6),top+Math.floor(i/2)*36,cw,32);ctx.fillStyle=i===4?'#354858':'#1e3045';ctx.fillRect(rr.x,rr.y,rr.w,rr.h);if(icon==='r3-badge')artIcon('badge',rect(rr.x+6,rr.y+8,16,16));else image(icon,rr.x+6,rr.y+8,16,16);text(label,rect(rr.x+27,rr.y+5,rr.w-33,22),W<300?8:12,i===4?C.gold:C.ink);hotspot('settings-'+i,label,rr,()=>{if(i===4)openToggle();else if(i===7){S.view='world';render()}else{S.message='本次预览只演示生命链接';render()}},false,i===4)});
}
function drawToggle(W){
 const w=Math.min(300,W-16),r=rect(Math.round((W-w)/2),8,w,224);artFrame('dialog',r);artHeading('生命链接',r);
 text('选择两名同伴，确认后开启生命链接',rect(r.x+25,60,r.w-50,15),8,C.muted);
 const tw=84,gap=12,x=Math.round(W/2-tw-gap/2);
 artButton('enable','开启',rect(x,85,tw,28),()=>{S.draftEnabled=true;render()},{selected:S.draftEnabled,kind:S.draftEnabled?'toggle-on':'toggle-off'});
 artButton('disable','关闭',rect(x+tw+gap,85,tw,28),disableLink,{selected:!S.draftEnabled,kind:!S.draftEnabled?'toggle-on':'toggle-off'});
 if(S.enabled&&S.configuredPair.length===2){const us=names(S.configuredPair),base=Math.round(W/2-83);us.forEach((u,i)=>{image(u.portrait,base+i*94,122,18,18);text(u.name,rect(base+23+i*94,123,54,14),8,C.gold)});artIcon('badge',rect(W/2-8,122,16,16))}
 else text(S.draftEnabled?'待确认角色后生效':'当前未开启',rect(r.x+25,123,r.w-50,18),8,S.draftEnabled?C.gold:C.muted);
 text('双方平分伤害，分担者最低1HP。\n可在大世界设置里更换角色。',rect(r.x+25,148,r.w-50,25),8,C.ink);
 const iw=r.w-48,left=Math.floor(iw*.37),g=10;
 artButton('back-settings','返回',rect(r.x+24,178,left,30),closeToggle,{small:false});
 artButton('next-choose','角色链接',rect(r.x+24+left+g,178,iw-left-g,30),startChoose,{disabled:!S.draftEnabled,selected:S.draftEnabled});
}
function rowPortrait(u,r,chosen){
 artFrame('roster',r,chosen);image(u.portrait,r.x+7,r.y+10,24,24);const x=r.x+47,w=r.w-56;
 text(u.name,rect(x,r.y+7,w,13),r.w<125?8:12,chosen?C.gold:C.ink);text('HP '+u.max+'/'+u.max,rect(x,r.y+25,w,9),8,C.muted);
}
function drawChoose(W){
 const r=rect(8,0,W-16,240);artFrame('dialog',r);artHeading('角色链接',r);pairBoard(S.chosen,W,37);
 const pages=Math.ceil(roster.length/4),page=Math.min(S.rosterPage,pages-1);
 artButton('roster-prev','上页',rect(r.x+24,24,38,24),()=>{S.rosterPage--;render()},{disabled:page===0,small:true});
 artButton('roster-next','下页',rect(r.x+r.w-62,24,38,24),()=>{S.rosterPage++;render()},{disabled:page===pages-1,small:true});
 const cw=Math.floor((r.w-48-8)/2),left=r.x+24;
 roster.slice(page*4,page*4+4).forEach((u,i)=>{const rr=rect(left+i%2*(cw+8),92+Math.floor(i/2)*48,cw,44),selected=S.chosen.includes(u.id);rowPortrait(u,rr,selected);hotspot('choose-'+u.id,u.name+(selected?'，已选择':'，选择链接'),rr,()=>{stopSelection();if(selected)S.chosen.splice(S.chosen.indexOf(u.id),1);else if(S.chosen.length<2)S.chosen.push(u.id);else S.message='已选两人，请先取消一人';render()},false,selected)});
 const iw=r.w-48,half=Math.floor((iw-10)/2);
 artButton('return-choose','返回',rect(r.x+24,190,half,26),closeChoose,{small:true});
 artButton('confirm-pair','确认链接',rect(r.x+34+half,190,iw-half-10,26),confirmLink,{disabled:S.chosen.length!==2,selected:S.chosen.length===2,small:true});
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

function hudBar(hp,maximum,r,color){const slots=Math.min(26,maximum),step=Math.max(2,Math.floor(r.w/slots)),cw=step-1,total=slots*step-1,x=r.x+(r.w-total)/2,fill=hp/maximum*slots;for(let i=0;i<slots;i++){ctx.fillStyle=i<fill?color:'#43505d';ctx.fillRect(Math.round(x+i*step),r.y,cw,r.h)}}
function mainHud(u,hp,r,enemy=false,flash=false,linked=false){
 layoutAudit.push({kind:'main-hud',actor:u.name,rect:r});artFrame('main-hud',r,flash);image(u.portrait,r.x+14,r.y+14,24,24);
 text(u.name,rect(r.x+46,r.y+14,r.w-46-(linked?30:14),14),12,C.ink);
 if(linked)artIcon('badge',rect(r.x+r.w-28,r.y+13,14,12),S.hp[0]>0?1:.22);
 text('HP '+Math.ceil(hp)+'/'+u.max,rect(r.x+14,r.y+34,r.w-28,10),8,C.ink);
 hudBar(hp,u.max,rect(r.x+14,r.y+50,r.w-28,4),enemy?'#d3a397':'#b6c9e1');
 text(enemy?'伤害'+cases[S.scenario].damage+'  命中100%':'防御'+(u.defence||0)+'  速度'+(u.speed||0),rect(r.x+14,r.y+64,r.w-28,10),8,C.muted);
}
function partnerHud(u,hp,r,flash=false){
 layoutAudit.push({kind:'partner-hud',actor:u.name,rect:r});artFrame('partner-hud',r,flash,S.hp[0]===0?.35:S.hp[1]===1?.78:1);image(u.portrait,r.x+10,r.y+10,12,12);text(u.name,rect(r.x+28,r.y+8,Math.min(56,r.w-80),8),8,C.ink);text('HP '+Math.ceil(hp)+'/'+u.max,rect(r.x+r.w-58,r.y+8,50,8),8,C.muted);hudBar(hp,u.max,rect(r.x+28,r.y+21,r.w-38,2),C.teal);
}
function drawBattle(W){
 const us=names(),linked=S.battleEnabled&&us.length===2;if(!linked&&!motion)return;
 const target=linked?us[0]:roster[0],partner=linked?us[1]:null,shown=displayedHP(),arena=(W-256)/2,feet=110;
 ctx.fillStyle='#0b121c';ctx.fillRect(0,0,W,240);ctx.fillStyle='#101d2b';ctx.fillRect(0,112,W,128);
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

 const cw=Math.floor((W-24)/2),left=8,right=W-8-cw,mainY=116,mainH=86;
 mainHud({name:'士兵',portrait:'enemyPortrait',max:22},22,rect(left,mainY,cw,mainH),true,false,false);
 mainHud(target,shown[0],rect(right,mainY,cw,mainH),false,age>=0&&age<.45,linked);
 if(linked){const pr=rect(right,206,cw,32),sharing=motion?.type==='attack'&&current?.shared>0&&age>=0&&age<.8;partnerHud(partner,shown[1],pr,sharing);if(sharing)text('-'+current.shared,rect(pr.x+pr.w-40,98-Math.round(age*6),30,14),8,C.teal);if(motion?.type==='heal'&&motion.elapsed>=.2&&motion.elapsed<1.1)text('+'+(motion.events[0].after[1]-motion.initial[1]),rect(pr.x+pr.w-40,98,30,14),8,C.teal)}

}
function render(frameOnly=false){
 const p=profiles[S.profile];if(canvas.width!==p.w||canvas.height!==p.h){canvas.width=p.w;canvas.height=p.h}ctx.imageSmoothingEnabled=false;hits=[];audits=[];errors=[];layoutAudit=[];
 const screen=$('screen');screen.style.aspectRatio=p.w+'/'+p.h;screen.style.maxWidth=(p.w*2)+'px';screen.style.width='100%';
 const menu=!['battle','map','detail'].includes(S.view);bg(S.view==='battle'?'battle':'world',menu&&S.view!=='world');
 const draw={world:drawWorld,settings:drawSettings,toggle:drawToggle,choose:drawChoose,battle:drawBattle,map:drawMap,detail:drawDetail}[S.view];draw(p.bw);ctx.restore();
 for(const f of layoutAudit){const border=f.kind==='main-hud'?12:8,safe=f.safe||rect(f.rect.x+border,f.rect.y+border,f.rect.w-2*border,f.rect.h-2*border);for(const a of audits){const k=a.ink,overlap=k.x<f.rect.x+f.rect.w&&k.x+k.w>f.rect.x&&k.y<f.rect.y+f.rect.h&&k.y+k.h>f.rect.y;if(overlap&&(k.x<safe.x||k.y<safe.y||k.x+k.w>safe.x+safe.w||k.y+k.h>safe.y+safe.h))errors.push({kind:'hud-border-clearance',text:a.text,ink:k,safe})}}
 const h=$('hotspots');if(!frameOnly){const active=document.activeElement?.id;h.replaceChildren();for(const item of hits){const b=document.createElement('button');b.type='button';b.className='hit';b.id=item.id;b.setAttribute('aria-label',item.label);if(item.pressed!==undefined)b.setAttribute('aria-pressed',String(item.pressed));b.style.left=(item.r.x+p.x)/p.w*100+'%';b.style.top=(item.r.y+p.y)/p.h*100+'%';b.style.width=item.r.w/p.w*100+'%';b.style.height=item.r.h/p.h*100+'%';b.disabled=item.disabled;b.onclick=()=>{S.message='';item.fn()};h.append(b)}if(active&&$(active)&&!$(active).disabled)$(active).focus({preventScroll:true})}
 const step=menu?'settings':['map','detail'].includes(S.view)?'map':'comparison';
 document.querySelectorAll('[data-step]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.step===step)));document.querySelectorAll('[data-profile]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.profile===S.profile)));document.querySelectorAll('[data-case]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.case===S.scenario)));
 $('simulation').hidden=S.view!=='battle';$('case-description').textContent=cases[S.scenario].desc;$('swap-target').disabled=S.pair.length!==2||motion?.playing;$('take-hit').textContent=motion?.type==='attack'?'重播攻击':'播放攻击';$('heal-partner').disabled=Boolean(motion?.playing)||S.pair.length!==2||S.hp[0]===0||S.hp[1]===0||S.hp[1]>=names()[1]?.max;
 $('pause-animation').textContent=motion&&motion.elapsed>=motion.duration?'播放完毕':motion?.playing?'暂停':'继续播放';$('pause-animation').disabled=!motion||motion.elapsed>=motion.duration;$('impact-frame').disabled=!motion||motion.type!=='attack';
 $('animation-phase').textContent=motion?.phase||'等待播放';$('animation-time').textContent=(motion?.elapsed||0).toFixed(1)+' / '+(motion?.duration||waveSpan+.28).toFixed(1)+' 秒';$('timeline').value=motion?Math.round(motion.elapsed/motion.duration*1000):0;

 $('selection-guide').hidden=S.view!=='choose';const stage=Math.min(2,S.chosen.length);document.querySelectorAll('[data-selection-stage]').forEach(el=>el.dataset.active=String(Number(el.dataset.selectionStage)===stage));const chosenNames=names(S.chosen).map(u=>u.name);$('selection-status').textContent=S.message||(!chosenNames.length?'尚未开启：请选择两名角色，确认后才生效。':chosenNames.length===1?'已选'+chosenNames[0]+'，再选第二人；点“返回”不提交。':'已选'+chosenNames.join('、')+'，点“确认链接”立即保存。');
 const titles={world:'大世界 · 无额外链接入口',settings:'大世界设置 · 保持两列',toggle:'生命链接 · 新版弹框',choose:'角色链接 · 新版选人UI',battle:'战斗画面 · 实机样式与上一版对比',map:'战斗地图 · 角色详情入口',detail:'角色详情 · 链接状态与同伴HP'};
 $('scene-title').textContent=titles[S.view];$('dimensions').textContent=p.w+' × '+p.h+' 原生像素';canvas.setAttribute('aria-label',titles[S.view]);

 const captions={world:'生命链接只从设置进入；地图切换不弹选人框。',settings:'生命链接入口仅在设置中。点选该项修改开关与配对。',toggle:'选“开启”后才能点“角色链接”；选满两人并确认才生效。',choose:'选满两人后确认保存；“返回”不提交，也没有二次确认。',battle:S.pair.length?'本场自动沿用大世界已保存配对。主角色保留正常信息框，分担者只显示头像、姓名与HP。':'未配置链接，按正常流程进入地图，没有额外提示。'};
 $('caption').textContent=S.message&&S.view==='settings'?S.message:captions[S.view];$('announce').textContent=titles[S.view]+(S.view==='battle'?'，双方HP '+S.hp.join('、'):'');
 updateR4(p,frameOnly);
 window.previewAudit={detail:S.view==='detail'?detailAudit:null,nativeComparison:nativeComparisonAudit,profile:S.profile,view:S.view,errors:[...errors],glyphCount:audits.length,frames:layoutAudit,hotspots:hits.map(h=>({id:h.id,label:h.label,rect:h.r,disabled:h.disabled})),state:JSON.parse(JSON.stringify(S)),motion:motion?{type:motion.type,elapsed:motion.elapsed,duration:motion.duration,phase:motion.phase,playing:motion.playing,contactCount:motion.contactCount,contactTimes:motion.events.map(e=>e.time),displayHP:displayedHP()}:null};
 canvas.dataset.audit=JSON.stringify(window.previewAudit);if(!frameOnly){snapshots.push({profile:S.profile,view:S.view,errors:[...errors]});if(snapshots.length>200)snapshots.shift();try{canvas.dataset.nativeCapture=canvas.toDataURL('image/png')}catch{delete canvas.dataset.nativeCapture}}window.previewHistory=snapshots;
}
document.querySelectorAll('[data-step]').forEach(b=>b.onclick=()=>gotoStep(b.dataset.step));
document.querySelectorAll('[data-profile]').forEach(b=>b.onclick=()=>{S.profile=b.dataset.profile;render()});
document.querySelectorAll('[data-case]').forEach(b=>b.onclick=()=>{setCase(b.dataset.case,false);startAttack()});

$('reset').onclick=()=>{stopSelection();stopMotion();motion=null;Object.assign(S,{view:'settings',enabled:false,draftEnabled:false,configuredPair:[],rosterPage:0,battleEnabled:false,chosen:[],pair:[],scenario:'normal',hp:[31,23],resolved:false,healUsed:false,skip:false,result:[],message:'',battleStarted:false,reviewFixture:false,detailId:'hunapu'});render()};
$('swap-target').onclick=()=>{if(S.pair.length!==2)return;S.pair.reverse();setCase(S.scenario)};
$('take-hit').onclick=startAttack;$('pause-animation').onclick=pauseResume;$('impact-frame').onclick=()=>seek((motion?.events[0]?.time||contactAt)+.24);$('timeline').oninput=e=>{if(motion)seek(Number(e.target.value)/1000*motion.duration)};$('heal-partner').onclick=heal;$('restart-battle').onclick=openSettings;
$('play-selection').onclick=()=>{if(!S.draftEnabled)return;startChoose();S.chosen=[];render();selectionTimers=[setTimeout(()=>{S.chosen=['hunapu'];render()},650),setTimeout(()=>{S.chosen=['hunapu','daan'];render()},1450)]};
$('open-comparison').onclick=openComparison;$('use-link-example').onclick=loadMapExample;$('view-selected-detail').onclick=()=>showDetail();$('back-to-map').onclick=showMap;$('compare-to-map').onclick=()=>{S.detailId=S.pair[0]||'hunapu';showMap()};
$('show-designs').onclick=()=>$('design-gallery')?.scrollIntoView({behavior:'smooth',block:'start'});
document.addEventListener('keydown',e=>{if(e.key==='Escape'||e.key.toLowerCase()==='x'){e.preventDefault();stopSelection();if(S.view==='toggle')closeToggle();else if(S.view==='choose')closeChoose();else if(S.view==='settings'){S.view='world';render()}else if(S.view==='detail')showMap()}else if(e.key.toLowerCase()==='s'&&S.view==='map'){e.preventDefault();showDetail()}else if(S.view==='choose'&&['ArrowLeft','ArrowRight','ArrowUp','ArrowDown'].includes(e.key)){e.preventDefault();const shown=roster.slice(S.rosterPage*4,S.rosterPage*4+4),id=document.activeElement?.id.replace('choose-',''),current=Math.max(0,shown.findIndex(u=>u.id===id)),delta={ArrowLeft:-1,ArrowRight:1,ArrowUp:-2,ArrowDown:2}[e.key];$('choose-'+shown[(current+delta+shown.length)%shown.length].id).focus()}else if(e.key.toLowerCase()==='z'&&S.view==='choose'){e.preventDefault();const id=document.activeElement?.id;if(id&&$(id)?.classList.contains('hit'))$(id).click();else if(S.chosen.length===2)$('confirm-pair').click();else $('choose-'+roster[S.rosterPage*4].id).click()}});
Promise.all(Object.entries(assets).map(([k,p])=>load(k,p))).then(()=>{render();document.documentElement.dataset.ready='true'}).catch(error=>{$('load-error').hidden=false;console.error(error)});
