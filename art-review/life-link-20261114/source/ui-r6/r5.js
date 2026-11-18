/* Fifth review: keep the actual combat material and fit the linked ally below. */
let linkedCombatAudit=null;
function fullNativeInfo(u,hp,x,enemy){
 const tx=x+12;nativePanel(rect(x,128,128,112),rect(tx,138,104,94));
 nativeText(u.name,rect(tx,138,104,12));nativeText('生命'+Math.ceil(hp),rect(tx,152,104,12));
 const reply=enemy||!['daan','roan','mireille'].includes(u.id),weapon=enemy?'普通枪':REVIEW.units[u.id].weapon;
 if(reply)nativeText((enemy?'武器：':'反击：')+weapon,rect(tx,166,104,12),'#faf0cc');
 ctx.fillStyle=enemy?'#b53120':'#155fd9';ctx.fillRect(tx-4,180,112,54);nativeHealth(hp,u.max,tx,182,enemy?'enemy':'ally');
 nativeText(reply?'命中100%':'无法反击',rect(tx,204,104,12));nativeText((reply?'伤害'+(enemy?cases[S.scenario].damage:7)+' ':'')+'物防'+(enemy?3:u.defence),rect(tx,220,104,12));
}
function compressedAllyInfo(u,hp,x){
 const r=rect(x,128,128,84),tx=x+12;nativePanel(r,rect(tx,138,104,64));
 nativeText(u.name,rect(tx,138,104,12));nativeText('生命'+Math.ceil(hp),rect(tx,150,104,12));
 ctx.fillStyle='#155fd9';ctx.fillRect(x+8,162,112,42);nativeHealth(hp,u.max,tx,162);
 const reply=!['daan','roan','mireille'].includes(u.id);
 nativeText(reply?'命中100%':'无法反击',rect(tx,178,104,12));
 nativeText((reply?'伤害7 ':'')+'物防'+u.defence,rect(tx,190,104,12));
 return r;
}

function shortPartnerInfo(u,hp,x){
 const r=rect(x,214,128,26);nativePanel(r,rect(x+10,222,108,10));
 ctx.fillStyle='#155fd9';ctx.fillRect(x+8,222,112,10);
 text(u.name,rect(x+12,222,28,8),8,C.ink,false);
 // Original 4×8 HP cells at one half scale: exact points, not a percentage meter.
 const cw=u.max<=32?2:1,ch=cw*2,columns=Math.floor(64/cw),filled=Math.max(0,Math.min(u.max,Math.ceil(hp))),rows=Math.ceil(u.max/columns),top=224-Math.max(0,rows*ch-4)/2;
 for(let i=0;i<u.max;i++)image('health-ally-'+(i<filled?'filled':'empty'),x+48+i%columns*cw,top+Math.floor(i/columns)*ch,cw,ch);
 return {rect:r,visibleText:[u.name],pointCells:u.max,filledCells:filled,bar:rect(x+48,top,Math.min(u.max,columns)*cw,rows*ch)};
}
function drawLinkedNativeCombat(W){
 const us=names(),linked=S.battleEnabled&&us.length===2,target=us[0]||roster[0],partner=linked?us[1]:null,shown=displayedHP(),arena=Math.floor((W-256)/2),right=arena+128;
 ctx.fillStyle='#000';ctx.fillRect(0,0,W,240);image('nativeBattleBackground',arena,0,256,128);
 if(S.scenario!=='aoe'||motion?.type==='heal')nativeActors(W);else ctx.drawImage(images.nativeMap,85,0,256,128,arena,0,256,128);
 fullNativeInfo({name:'士兵',max:22},22,arena,true);
 let mainRect,partnerInfo=null;
 if(linked){mainRect=compressedAllyInfo(target,shown[0],right);partnerInfo=shortPartnerInfo(partner,shown[1],right)}
 else{fullNativeInfo(target,shown[0],right,false);mainRect=rect(right,128,128,112)}
 linkedCombatAudit={style:'native',enemyRect:rect(arena,128,128,112),mainRect,partner:partnerInfo?{...partnerInfo,id:partner.id,name:partner.name,hp:shown[1],max:partner.max}:null,target:{id:target.id,name:target.name,hp:shown[0],max:target.max},clock:motion?.elapsed||0,contactTimes:motion?.events.map(e=>e.time)||[],linked};
}
function openLinkedDetailExample(){
 if(!S.battleEnabled||S.pair.length!==2)loadMapExample();
 showDetail(S.pair.includes(S.detailId)?S.detailId:S.pair[0]);
}
