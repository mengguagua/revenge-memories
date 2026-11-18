/* Review-only native style reference and map details. No game integration. */
let nativeComparisonAudit=null, detailAudit=null;
function nativePanel(r,safe){
 const im=images.button,e=8,sx=[0,Math.floor(im.width/2),im.width-e],sy=[0,Math.floor(im.height/2),im.height-e],dx=[r.x,r.x+e,r.x+r.w-e],dy=[r.y,r.y+e,r.y+r.h-e],dw=[e,r.w-e*2,e],dh=[e,r.h-e*2,e];
 for(let y=0;y<3;y++)for(let x=0;x<3;x++)ctx.drawImage(im,sx[x],sy[y],x===1?1:e,y===1?1:e,dx[x],dy[y],dw[x],dh[y]);
 layoutAudit.push({kind:'native-panel',rect:r,safe:safe||rect(r.x+10,r.y+10,r.w-20,r.h-20)});
}
function nativeWidth(str){return [...str].reduce((n,ch)=>n+(NFONT[ch]?.advance||12),0)}
function nativeText(str,r,color=C.ink,center=false){
 const tw=nativeWidth(str);let x=Math.round(r.x+(center?(r.w-tw)/2:0));const y=Math.round(r.y+(r.h-12)/2);
 ctx.save();
 for(const ch of str){const g=NFONT[ch]||NFONT['？'];if(!g)continue;const q=g.rect;
  const atlasKey='native:'+color;let at=tinted.get(atlasKey);if(!at){at=document.createElement('canvas');at.width=images.nativeFont.width;at.height=images.nativeFont.height;const ac=at.getContext('2d');ac.drawImage(images.nativeFont,0,0);ac.globalCompositeOperation='source-in';ac.fillStyle=color;ac.fillRect(0,0,at.width,at.height);tinted.set(atlasKey,at)}
  ctx.drawImage(at,q[0],q[1],q[2],q[3],x,y,q[2],q[3]);const b=g.ink;if(b&&b[2]>0&&b[3]>0){const ink=rect(x+b[0],y+b[1],b[2],b[3]),ok=ink.x>=r.x&&ink.y>=r.y&&ink.x+ink.w<=r.x+r.w&&ink.y+ink.h<=r.y+r.h;audits.push({text:str,ink,safe:r,ok});if(!ok)errors.push({kind:'native-glyph',text:str,ink,safe:r})}x+=g.advance;
 }
 ctx.restore();
}
function nativeHealth(hp,max,x,y,side='ally'){
 const n=Math.max(1,Math.min(255,max)),columns=n>52?52:26,cw=n>52?2:4,ch=n>52?4:8;
 for(let i=0;i<n;i++)image('health-'+side+'-'+(i<Math.ceil(hp)?'filled':'empty'),x+i%columns*cw,y+Math.floor(i/columns)*ch,cw,ch);
}
function nativeActors(W,feet=124){
 const target=names()[0]||roster[0],arena=Math.floor((W-256)/2),current=motion?.type==='attack'?motion.events[Math.min(motion.events.length-1,Math.floor(motion.elapsed/waveSpan))]:null,age=current?motion.elapsed-current.time:-100,tick=motion?.type==='attack'?Math.floor(((motion.elapsed%waveSpan)-lead)*ANIM.attack.fps):-1;
 const pose=tick>=0&&tick<ANIM.attack.frames.length?ANIM.attack.frames[tick]:null;
 body('enemy',pose?.frame??ANIM.sprites.enemy.idle,arena+64+(pose?.offset[0]||0),feet+(pose?.offset[1]||0),0,1,pose?.flip||false);
 const reaction=age>=0&&age<.6?ANIM.sprites[target.id].reaction[Math.min(ANIM.sprites[target.id].reaction.length-1,Math.floor(age*60))]:null;
 const fatal=motion?.events.find(e=>e.after[0]===0),fade=fatal?Math.max(0,1-Math.max(0,motion.elapsed-fatal.time-.35)/.55):1;
 body(target.id,reaction?.frame??ANIM.sprites[target.id].idle,arena+176,feet,reaction?.shake||0,(reaction?.tint??1)*fade);
 if(motion?.type==='attack'&&age>=0)hitEffect(arena+176,feet-8,age);
}
function drawNativeCombat(W){
 const x=Math.floor((W-256)/2),target=names()[0]||roster[0],shown=displayedHP();ctx.fillStyle='#000';ctx.fillRect(0,0,W,240);image('nativeBattleBackground',x,0,256,128);if(S.scenario!=='aoe'||motion?.type==='heal')nativeActors(W);else ctx.drawImage(images.nativeMap,85,0,256,128,x,0,256,128);
 [{name:'士兵',max:22,hp:22,enemy:true},{...target,hp:shown[0]}].forEach((u,i)=>{
  const px=x+i*128,tx=px+12;nativePanel(rect(px,128,128,112),rect(tx,138,104,94));
  nativeText(u.name,rect(tx,138,104,12));nativeText('生命'+Math.ceil(u.hp),rect(tx,152,104,12));
  const canReply=u.enemy||!['daan','roan','mireille'].includes(u.id),weapon=u.enemy?'普通枪':REVIEW.units[u.id].weapon;
  if(canReply)nativeText((u.enemy?'武器：':'反击：')+weapon,rect(tx,166,104,12),'#faf0cc');
  ctx.fillStyle=u.enemy?'#b53120':'#155fd9';ctx.fillRect(tx-4,180,112,54);nativeHealth(u.hp,u.max,tx,182,u.enemy?'enemy':'ally');
  nativeText(canReply?'命中100%':'无法反击',rect(tx,204,104,12));nativeText((canReply?'伤害'+(u.enemy?cases[S.scenario].damage:7)+' ':'')+'物防'+(u.enemy?3:u.defence),rect(tx,220,104,12));
 });
}
function renderNativeComparison(p,frameOnly){
 const out=$('runtime-game'),screen=$('runtime-screen');out.width=p.w;out.height=p.h;screen.style.aspectRatio=p.w+'/'+p.h;screen.style.width='100%';
 const old={ctx,audits,errors,layoutAudit};ctx=out.getContext('2d');ctx.imageSmoothingEnabled=false;audits=[];errors=[];layoutAudit=[];ctx.fillStyle='#0c151f';ctx.fillRect(0,0,p.w,p.h);
 if(S.profile!=='pc')image(S.profile,0,0,p.w,p.h);ctx.save();ctx.translate(p.x,p.y);drawNativeCombat(p.bw);ctx.restore();
 for(const f of layoutAudit)for(const a of audits){const k=a.ink,s=f.safe;if(k.x<f.rect.x+f.rect.w&&k.x+k.w>f.rect.x&&k.y<f.rect.y+f.rect.h&&k.y+k.h>f.rect.y&&(k.x<s.x||k.y<s.y||k.x+k.w>s.x+s.w||k.y+k.h>s.y+s.h))errors.push({kind:'native-panel-clearance',text:a.text,ink:k,safe:s})}
 nativeComparisonAudit={errors:[...errors],frames:layoutAudit,hp:Math.ceil(displayedHP()[0]),source:'actual/core/legacy_main.gd::_draw_combat',reviewOnly:true};out.dataset.audit=JSON.stringify(nativeComparisonAudit);if(!frameOnly)out.dataset.nativeCapture=out.toDataURL('image/png');
 ({ctx,audits,errors,layoutAudit}=old);
}
function openComparison(){stopSelection();stopMotion();motion=null;S.reviewFixture=true;S.battleEnabled=true;S.pair=S.enabled&&S.configuredPair.length===2?[...S.configuredPair]:['hunapu','daan'];S.view='battle';S.detailId=S.pair[0];setCase('normal',false);render()}
function loadMapExample(){stopSelection();stopMotion();motion=null;S.reviewFixture=true;S.battleEnabled=true;S.pair=['hunapu','daan'];S.hp=[31,23];S.detailId='hunapu';S.view='map';render()}
function hpOf(id){const i=S.pair.indexOf(id);return i<0?roster.find(u=>u.id===id).max:S.hp[i]}
function linkInfo(id){const i=S.pair.indexOf(id);if(!S.battleEnabled||i<0)return null;const partner=roster.find(u=>u.id===S.pair[1-i]);return {partner,hp:hpOf(partner.id),active:hpOf(id)>0&&hpOf(partner.id)>0}}
function showDetail(id=S.detailId){stopMotion();S.detailId=id||S.pair[0]||'hunapu';S.view='detail';render()}
function showMap(){stopMotion();S.view='map';render()}
function drawMap(W){
 const crop=Math.floor((426-W)/2);ctx.drawImage(images.nativeMap,crop,0,W,240,0,0,W,240);
 const units=names().length===2?names():[roster[0],roster[1]];
 units.forEach((u,i)=>{const x=188+i*32-crop,y=187;image('map-'+u.id,x-12,y-20,24,24);if(S.detailId===u.id){ctx.save();ctx.shadowColor='#9cbdda';ctx.shadowBlur=4;ctx.fillStyle='#d4e3e916';ctx.fillRect(x-10,y-18,20,24);ctx.restore()}hotspot('map-unit-'+u.id,'查看'+u.name+'详情',rect(x-14,y-22,28,30),()=>showDetail(u.id))});
 const u=roster.find(u=>u.id===S.detailId)||units[0],r=rect(12,15,144,104);nativePanel(r);nativeText(u.name,rect(r.x+12,r.y+12,120,12));text('等级'+REVIEW.units[u.id].level+' '+u.job,rect(r.x+12,r.y+30,120,10),8,C.muted,false);nativeText('生命'+hpOf(u.id)+'/'+u.max,rect(r.x+12,r.y+45,120,12));nativeHealth(hpOf(u.id),u.max,r.x+12,r.y+62);text('S：状态详情',rect(r.x+12,r.y+80,120,8),8,C.ink);hotspot('map-detail-card','打开'+u.name+'角色详情',r,()=>showDetail(u.id));
}
function drawDetail(W){
 const crop=Math.floor((426-W)/2);ctx.drawImage(images.nativeMap,crop,0,W,240,0,0,W,240);
 const u=roster.find(u=>u.id===S.detailId)||roster[0],d=REVIEW.units[u.id],ox=Math.floor((W-256)/2),r=rect(ox+8,12,240,220);nativePanel(r);nativeText('队伍 '+(roster.indexOf(u)+1)+'/'+roster.length,rect(ox+40,24,176,12),C.ink,true);image(u.portrait,ox+24,40,48,48);
 nativeText(u.name,rect(ox+96,40,136,12));nativeText('职业：'+u.job,rect(ox+96,56,136,12),'#f0e0ab');nativeText('等级'+d.level+' 经验'+d.exp,rect(ox+96,72,136,12));nativeText('生命'+hpOf(u.id)+'/'+u.max,rect(ox+96,88,136,12));nativeHealth(hpOf(u.id),u.max,ox+96,104);
 const info=linkInfo(u.id);if(info){artIcon('badge',rect(ox+24,94,10,8),info.active?1:.3);text(info.active?'生命链接中':'生命链接终止',rect(ox+36,94,52,8),8,info.active?C.teal:C.muted,false);text(info.partner.name,rect(ox+24,104,64,8),8,C.gold);text('HP '+info.hp+'/'+info.partner.max,rect(ox+24,114,64,8),8,C.ink);hotspot('detail-partner','查看链接同伴'+info.partner.name+'，HP '+info.hp+'/'+info.partner.max,rect(ox+22,102,68,21),()=>showDetail(info.partner.id));}else text('未链接',rect(ox+24,104,64,8),8,C.muted);
 const stats=[['攻击',d.strength],['技巧',d.skill],['速度',d.speed],['幸运',d.luck],['物防',d.defence],['魔防',d.resistance],['移动',d.move],['射程',d.reach]];
 stats.forEach(([label,value],i)=>{const x=ox+32+104*(i%2),y=124+16*Math.floor(i/2);nativeText(label,rect(x,y,56,12));nativeText(String(value),rect(x+64,y,32,12))});
 nativeText('装备：'+d.weapon,rect(ox+24,206,208,14),C.ink,true);detailAudit={id:u.id,hp:hpOf(u.id),max:u.max,linked:Boolean(info),state:info?.active?'linked':info?'ended':'none',statusLabel:info?.active?'生命链接中':info?'生命链接终止':'未链接',partner:info?{id:info.partner.id,name:info.partner.name,hp:info.hp,max:info.partner.max}:null,linkArea:rect(ox+24,94,64,28),reviewFixture:Boolean(S.reviewFixture)};
}
function updateR4(p,frameOnly){
 const compare=S.view==='battle';document.querySelector('.preview').classList.toggle('is-comparing',compare);$('runtime-screen').hidden=!compare;$('battle-compare-heading').hidden=!compare;if(compare)renderNativeComparison(p,frameOnly);else nativeComparisonAudit=null;
 $('open-comparison').setAttribute('aria-pressed',String(compare));$('map-actions').hidden=!['map','detail'].includes(S.view);$('view-selected-detail').disabled=S.view==='detail';$('back-to-map').disabled=S.view==='map';
 $('map-description').textContent=(S.reviewFixture?'当前为临时评审样例，不改变大世界设置。':'本场沿用大世界已保存的设置。')+' 点击地图角色查看详情；点击详情中的同伴姓名可相互跳转，数字HP读取同一场战斗状态。';
 if(!frameOnly){const row=$('detail-members');row.replaceChildren();for(const u of roster){const b=document.createElement('button');b.textContent=u.name;b.id='detail-member-'+u.id;b.setAttribute('aria-pressed',String(S.view==='detail'&&u.id===S.detailId));b.onclick=()=>showDetail(u.id);row.append(b)}}
 if(compare)$('caption').textContent='左：当前实机样式；右：按批注缩短主角色框、下方放链接角色，仅显示姓名与血条。两侧同进度，分担在同一命中时刻扣血。';
 if(S.view==='map')$('caption').textContent='点角色或左上信息框进入详情；地图中不提供修改链接入口。';
 if(S.view==='detail')$('caption').textContent='头像下显示链接状态、同伴和数字HP；点击同伴姓名切换到对方详情。原有属性与装备位置保留。';
}
