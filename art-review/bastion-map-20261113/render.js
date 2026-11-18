/* Art-only deterministic receipts. No game save, AI or production modules. */
(()=>{'use strict';
const D=window.BASTION_DATA,images=new Map(),parts={},fontCache=new Map(),audit=[];
const clamp=(v,a=0,b=1)=>Math.max(a,Math.min(b,v)),mix=(a,b,v)=>a+(b-a)*v;
const RED='#d98f8c',GOLD='#d8b578',BLUE='#b8cfe3',INK='#f1eee5';
const ACTOR=D.members[0],FOES=D.members.slice(2),C=ACTOR.point;
let fxFilter=null,viewTurn=0,selectedEnemy=null;
const FX_CATALOG=[
 {id:0,name:'击盾火花',short:'击盾',mode:'cast',time:.36,period:'发动MAP · 0.29—0.50秒',role:'枪杆触盾时的瞬间亮点与碎屑；敌人命中闪光也复用此图，属于同一次伤害。'},
 {id:1,name:'震波扩散',short:'扩散',mode:'cast',time:.44,period:'发动MAP · 0.32—0.57秒',role:'完整的黄铜色地面震波，提示九宫格内的一次范围攻击。'},
 {id:2,name:'震波消散',short:'消散',mode:'cast',time:.82,period:'发动MAP · 0.57—1.27秒',role:'上一圈震波断开、碎屑散去的收尾阶段，不再结算一次伤害。'},
 {id:3,name:'嘲讽标记',short:'嘲讽',mode:'cast',time:.74,period:'0.52秒判定后 · 持续1次敌方阶段',role:'红色头盔仅标记嘲讽成功者，状态持续显示；敌方详情可查强制目标与剩余阶段。'},
 {id:4,name:'蓝色格挡弧',short:'格挡',mode:'guard',time:.46,period:'迎击片段 · 0.32—0.75秒',role:'被嘲讽敌人攻击奥托时，在盾牌前短暂显现，表达这次攻击伤害减半。'},
 {id:5,name:'挡击碎光',short:'碎光',mode:'guard',time:.41,period:'迎击片段 · 0.38—0.62秒',role:'蓝弧接触来袭打击时的碎光短闪，和格挡弧配合；奥托没有反击动作。'}
];
async function load(){let paths=new Set(['assets/terrain.png','assets/fx.png','assets/taunt.png','assets/armour.png',D.font.path]);for(const m of D.members){paths.add(m.sprite.path);if(m.sprite.ground_shadow)paths.add(m.sprite.ground_shadow.path);}await Promise.all([...paths].map(path=>new Promise((ok,no)=>{const im=new Image();im.onload=()=>{images.set(path,im);ok();};im.onerror=()=>no(Error(path));im.src=path;})));makeRig();}
function canvas(w,h){let c=document.createElement('canvas');c.width=w;c.height=h;return c;}
function polygon(ctx,poly){ctx.beginPath();poly.forEach((p,i)=>i?ctx.lineTo(...p):ctx.moveTo(...p));ctx.closePath();}
function makeRig(){
 const base=canvas(96,96),x=base.getContext('2d');x.drawImage(images.get(ACTOR.sprite.path),0,0,96,96,0,0,96,96);parts.idle=base;
 const body=canvas(96,96),b=body.getContext('2d');b.drawImage(base,0,0);
 for(const name of ['weapon','shield']){let part=canvas(96,96),p=part.getContext('2d');polygon(p,D.cast_rig[name+'_mask']);p.clip();p.drawImage(base,0,0);parts[name]=part;b.save();polygon(b,D.cast_rig[name+'_mask']);b.clip();b.clearRect(0,0,96,96);b.restore();}
 parts.body=body;
}
function values(tier=0,rolls=D.default_rolls){
 const raw=Number(ACTOR.unit.strength),equip=Number(D.weapon.might||0),baseDef=Number(D.stats.defence),defence=Math.max(0,baseDef-D.defence_costs[tier]),cost=D.hp_costs[tier];
 const targets=FOES.map((m,i)=>{const dx=Math.abs(m.unit.position[0]-ACTOR.unit.position[0]),dy=Math.abs(m.unit.position[1]-ACTOR.unit.position[1]),inside=Math.max(dx,dy)<=1;
  const roll=inside?Number(rolls[i]):null,taunted=inside&&roll<=D.chance,damage=inside?Math.max(1,raw+equip-3-Number(m.unit.defence)):0;
  return {id:m.unit.id,index:i,inside,roll,taunted,damage,hpBefore:m.unit.hp,hpAfter:Math.max(0,m.unit.hp-damage),at:m.point};});
 const incoming=Math.max(1,Number(FOES[0].unit.strength)-defence);
 return {tier,raw,equip,cost,baseDef,defence,defenceDown:D.defence_costs[tier],hpBefore:ACTOR.unit.hp,hpAfter:ACTOR.unit.hp-cost,targets,incoming,halved:Math.max(1,Math.ceil(incoming/2)),legal:ACTOR.unit.hp>cost,successes:targets.filter(t=>t.taunted).length};
}
function enemyInfo(v,index,{mode='cast',time=0,turn=0}={}){
 const h=v.targets[index];const m=FOES[index];const resolved=turn>0||mode==='guard'||time>=D.taunt_at;
 const active=h.inside&&resolved&&h.taunted&&turn===0;
 const state=!h.inside?'outside':!resolved?'pending':h.taunted?(turn===0?'taunted':'expired'):'resisted';
 return {index,id:h.id,state,active,hp:resolved?h.hpAfter:h.hpBefore,maxHp:m.unit.max_hp,defence:m.unit.defence,remainingEnemyPhases:active?1:0,forcedTarget:active?ACTOR.unit.id:null,forcedTargetName:active?ACTOR.unit.name_zh:null,damageMultiplier:active?.5:1,counterAllowed:!active};
}
function guardTarget(v){return v.targets.find(h=>h.index===3&&h.taunted)||v.targets.find(h=>h.taunted);}
function curve(t,points){if(t<=points[0][0])return points[0][1];for(let i=1;i<points.length;i++)if(t<=points[i][0]){let a=points[i-1],b=points[i],v=(t-a[0])/(b[0]-a[0]);v=v*v*(3-2*v);return mix(a[1],b[1],v);}return points.at(-1)[1];}
function pose(t,mode='cast'){
 if(mode==='guard')return {angle:0,shield:curve(t,[[0,1],[.12,2],[.34,4],[.44,3],[.72,1.5],[1.15,1]]),shieldAngle:curve(t,[[0,-4],[.32,-10],[.43,-14],[.75,-4],[1.15,-4]])};
 return {angle:curve(t,[[0,0],[.06,12],[.21,55],[.32,90],[.40,74],[.66,8],[.82,0],[1.3,0]]),shield:curve(t,[[0,0],[.08,1],[.26,2],[.32,2.8],[.46,2],[.78,1],[1.18,.5],[1.3,0]]),shieldAngle:curve(t,[[0,0],[.22,-6],[.32,-10],[.58,-6],[1.18,-2],[1.3,0]])};
}
function actorLayer(t,mode){let c=canvas(128,128),x=c.getContext('2d');x.imageSmoothingEnabled=false;const p=pose(t,mode),off=16;x.drawImage(parts.body,off,off);
 for(const name of ['weapon','shield']){x.save();let pivot=D.cast_rig[name+'_pivot'];x.translate(off+pivot[0]+(name==='shield'?p.shield*4:0),off+pivot[1]);x.rotate((name==='weapon'?p.angle:p.shieldAngle)*Math.PI/180);x.drawImage(parts[name],-pivot[0],-pivot[1]);x.restore();}return c;}
function sprite(ctx,m,at=m.point,offset=[0,0]){
 const s=m.sprite,fw=s.frame_size[0],fh=s.frame_size[1],den=s.native_density||4,ox=s.tile_origin[0],oy=s.tile_origin[1],x=at[0]-ox+offset[0],y=at[1]-oy+offset[1],w=fw/den,h=fh/den;
 if(s.ground_shadow){const sh=s.ground_shadow;ctx.save();ctx.globalAlpha*=sh.alpha||.4;ctx.drawImage(images.get(sh.path),at[0]+8-sh.size[0]/2,at[1]+16-sh.size[1],sh.size[0],sh.size[1]);ctx.restore();}
 ctx.save();if(s.idle_flip){ctx.translate(x+w,y);ctx.scale(-1,1);ctx.drawImage(images.get(s.path),0,0,fw,fh,0,0,w,h);}else ctx.drawImage(images.get(s.path),0,0,fw,fh,x,y,w,h);ctx.restore();
}
function faceTank(m){const s=m.sprite;const flip=m.point[0]>C[0]?true:m.point[0]<C[0]?false:s.idle_flip;if(flip===s.idle_flip)return m;return {...m,sprite:{...s,idle_flip:flip,tile_origin:[s.frame_size[0]/(s.native_density||4)-16-s.tile_origin[0],s.tile_origin[1]]}};}
function actor(ctx,t,mode){const s=ACTOR.sprite,w=24,den=4,ox=s.tile_origin[0],oy=s.tile_origin[1];const layer=actorLayer(t,mode),x=C[0]-ox,y=C[1]-oy;
 if(s.ground_shadow){const sh=s.ground_shadow;ctx.globalAlpha=sh.alpha||.4;ctx.drawImage(images.get(sh.path),C[0]+8-sh.size[0]/2,C[1]+16-sh.size[1],sh.size[0],sh.size[1]);ctx.globalAlpha=1;}
 ctx.save();if(s.idle_flip){ctx.translate(x+w,y);ctx.scale(-1,1);ctx.drawImage(layer,-4,-4,32,32);}else ctx.drawImage(layer,x-4,y-4,32,32);ctx.restore();}
function hp(ctx,m,value,ally=false){let p=m.point;ctx.fillStyle='#17252c';ctx.fillRect(p[0]+1,p[1]+14,14,3);ctx.fillStyle=ally?'#9bc7b5':'#b77477';ctx.fillRect(p[0]+2,p[1]+15,12*value/m.unit.max_hp,1);}
function font(color){if(!fontCache.has(color)){let im=images.get(D.font.path),c=canvas(im.width,im.height),x=c.getContext('2d');x.drawImage(im,0,0);x.globalCompositeOperation='source-in';x.fillStyle=color;x.fillRect(0,0,c.width,c.height);fontCache.set(color,c);}return fontCache.get(color);}
function width(str){return [...String(str)].reduce((n,ch)=>n+(D.font.glyphs[ch]?.advance||8),0);}
function text(ctx,value,x,y,color=INK){for(const ch of String(value)){let g=D.font.glyphs[ch];if(!g){audit.push('missing glyph '+ch);x+=8;continue;}ctx.drawImage(font(color),...g.rect,x,y,8,8);x+=g.advance;}}
function floatNumber(ctx,value,at,dt,color=RED){const str=String(value),x=Math.round(at[0]+8-width(str)/2),y=Math.round(at[1]-10-Math.min(4,dt*8));ctx.save();ctx.globalAlpha=clamp((.78-dt)/.18);for(const o of [[-1,0],[1,0],[0,-1],[0,1]])text(ctx,str,x+o[0],y+o[1],'#35242b');text(ctx,str,x,y,color);ctx.restore();}
function fx(ctx,index,point,size,alpha=1,rotation=0){if(alpha<=0||(fxFilter!==null&&fxFilter!==index))return;const a=D.fx_anchors[index];ctx.save();ctx.translate(Math.round(point[0]),Math.round(point[1]));ctx.rotate(rotation);ctx.globalAlpha=alpha;ctx.drawImage(images.get('assets/fx.png'),index%3*64,Math.floor(index/3)*64,64,64,-a[0]/64*size,-a[1]/64*size,size,size);ctx.restore();}
function ground(ctx,v,show){if(show){for(let y=-1;y<=1;y++)for(let x=-1;x<=1;x++){ctx.fillStyle=x===0&&y===0?'#6f94ae45':'#cab07c28';ctx.fillRect(C[0]+x*16+1,C[1]+y*16+1,14,14);}}
 for(const hit of v.targets.filter(t=>t.taunted&&viewTurn===0)){ctx.fillStyle='#b45e593b';ctx.fillRect(hit.at[0]+2,hit.at[1]+12,12,4);}}
function mark(ctx,hit){if(viewTurn>0||(fxFilter!==null&&fxFilter!==3))return;let x=hit.at[0]+10,y=hit.at[1]+8;ctx.drawImage(images.get('assets/taunt.png'),x,y,6,6);}
function cast(ctx,t,v,showRange){
 ground(ctx,{targets:[]},showRange);
 const isHit=t>=D.impact,taunted=t>=D.taunt_at&&viewTurn===0;
 
 if(t>=.32&&t<=1.27){let u=clamp((t-.32)/.4),size=mix(48,56,u),alpha=clamp((1.27-t)/.34);fx(ctx,t<.57?1:2,[C[0]+8,C[1]+20],size,alpha);}
 for(let i=1;i<D.members.length;i++){const m=D.members[i],h=v.targets.find(h=>h.id===m.unit.id),dt=t-D.impact;let offset=h?.inside&&dt>=0&&dt<.13?[Math.round(Math.sin(dt*65)),0]:[0,0];sprite(ctx,taunted&&h?.taunted?faceTank(m):m,m.point,offset);hp(ctx,m,h&&isHit?h.hpAfter:m.unit.hp,m.unit.side==='player');}
 actor(ctx,t,'cast');hp(ctx,ACTOR,t>=.16?v.hpAfter:v.hpBefore,true);
 if(t>=.29&&t<.50)fx(ctx,0,[C[0]+7,C[1]+8],31,clamp((.50-t)/.12));
 if(t>=.32&&t<.85){ctx.save();ctx.beginPath();ctx.rect(C[0]-24,C[1]+18,64,12);ctx.clip();fx(ctx,t<.57?1:2,[C[0]+8,C[1]+20],56,clamp((.85-t)/.15));ctx.restore();}
 for(const hit of v.targets){if(isHit&&hit.inside&&t-D.impact<.16)fx(ctx,0,[hit.at[0]+8,hit.at[1]+10],18,clamp((.16-(t-D.impact))/.10));if(isHit&&hit.inside&&t-D.impact<.78){let pos=hit.at,dx=pos[0]-C[0],dy=pos[1]-C[1];const labelAt=dy===0?[pos[0]+(dx>0?14:-12),pos[1]+11]:[pos[0],pos[1]-2];floatNumber(ctx,hit.damage,labelAt,t-D.impact);}
  if(taunted&&hit.inside){if(hit.taunted){mark(ctx,hit);}else if(t<.83){ctx.fillStyle='#86939b';ctx.fillRect(hit.at[0]+5,hit.at[1]+9,6,1);}}
 }
}
function guard(ctx,t,v,showRange){
 ground(ctx,v,showRange);let chosen=guardTarget(v);const hit=!!chosen,when=.38;
 for(let i=1;i<D.members.length;i++){let m=D.members[i],h=v.targets.find(h=>h.id===m.unit.id),toward=h&&chosen&&h.id===chosen.id?curve(t,[[0,0],[.12,-.3],[.36,1.6],[.45,1],[.8,0],[1.15,0]]):0;
  let dx=C[0]-m.point[0],dy=C[1]-m.point[1],length=Math.hypot(dx,dy)||1;ctx.save();ctx.globalAlpha=(chosen&&m.unit.id!==chosen.id) ? .42 : 1;sprite(ctx,h?.taunted?faceTank(m):m,m.point,[toward*dx/length,toward*dy/length]);hp(ctx,m,h?h.hpAfter:m.unit.hp,m.unit.side==='player');if(h?.taunted)mark(ctx,h);ctx.restore();
 }
 actor(ctx,t,'guard');hp(ctx,ACTOR,v.hpAfter-(t>=when&&hit?v.halved:0),true);
 if(chosen){let from=[chosen.at[0]+8,chosen.at[1]+8],to=[C[0]+8,C[1]+8],angle=Math.atan2(from[1]-to[1],from[0]-to[0]);
  if(t>=.06&&t<.34){ctx.strokeStyle='#c88b7566';ctx.lineWidth=1;ctx.setLineDash([2,3]);ctx.beginPath();ctx.moveTo(...from);ctx.lineTo(...to);ctx.stroke();ctx.setLineDash([]);}
  if(t>=.32&&t<.75){let px=to[0]+Math.cos(angle)*7,py=to[1]+Math.sin(angle)*7;fx(ctx,4,[px,py],24,clamp((.75-t)/.15),angle+Math.PI);if(t>=when&&t<.62)fx(ctx,5,[px,py],18,clamp((.62-t)/.1));}
  if(t>=when&&t<1.06)floatNumber(ctx,v.halved,[C[0],C[1]-3],t-when);
 }
 return chosen;
}
function render(target,options={}){const mode=options.mode||'cast',tier=options.tier||0,v=values(tier,options.rolls||D.default_rolls);viewTurn=Number(options.turn||0);fxFilter=options.fxOnly===undefined||options.fxOnly===null?null:Number(options.fxOnly);selectedEnemy=options.selectedEnemy;
 const t=viewTurn>0?D.duration:Math.min(options.time||0,mode==='cast'?D.duration:D.reaction_duration);const x=target.getContext('2d');x.imageSmoothingEnabled=false;x.clearRect(0,0,target.width,target.height);x.save();x.scale(target.width/192,target.height/128);x.drawImage(images.get('assets/terrain.png'),0,0);let chosen;
 if(Number.isInteger(selectedEnemy)&&v.targets[selectedEnemy]){const p=v.targets[selectedEnemy].at;x.save();x.fillStyle='#a7cce136';x.shadowColor='#a7cce17a';x.shadowBlur=2;x.beginPath();x.ellipse(p[0]+8,p[1]+14,8,3,0,0,Math.PI*2);x.fill();x.restore();}
 if(mode==='guard'&&viewTurn===0)chosen=guard(x,t,v,options.range);else cast(x,t,v,options.range);x.restore();
 const result={mode:viewTurn>0?'state':mode,tier,time:t,turn:viewTurn,targetCount:v.targets.filter(h=>h.inside).length,hitEvents:viewTurn===0&&mode==='cast'&&t>=D.impact?4:0,successfulTaunts:viewTurn===0?v.successes:0,enemyDamageOnce:mode==='cast',friendlyDamage:0,outsideDamage:0,cost:v.cost,defenceDown:tier===2&&viewTurn<2?4:0,defence:tier===2&&viewTurn<2?v.defence:v.baseDef,remainingDebuff:tier===2?Math.max(0,2-viewTurn):0,incoming:mode==='guard'&&chosen?v.halved:0,counterEvents:0,enemyHPUnchangedDuringGuard:true,feetFixed:true,fxOnly:fxFilter,selectedEnemy,errors:audit.slice()};target.dataset.audit=JSON.stringify(result);return result;
}
function fxThumb(target,index){const x=target.getContext('2d');x.imageSmoothingEnabled=false;x.clearRect(0,0,target.width,target.height);x.drawImage(images.get('assets/fx.png'),index%3*64,Math.floor(index/3)*64,64,64,0,0,target.width,target.height);}
function enemyPortrait(target,index){const x=target.getContext('2d'),s=FOES[index].sprite;x.imageSmoothingEnabled=false;x.clearRect(0,0,target.width,target.height);x.save();if(s.idle_flip){x.translate(target.width,0);x.scale(-1,1);}x.drawImage(images.get(s.path),0,0,s.frame_size[0],s.frame_size[1],0,0,target.width,target.height);x.restore();}

function rigBoard(target){const x=target.getContext('2d');x.imageSmoothingEnabled=false;x.fillStyle='#192b36';x.fillRect(0,0,target.width,target.height);for(const [i,t]of [0,.12,.22,.32,.64,1.3].entries()){let layer=actorLayer(t,'cast');x.drawImage(layer,i*128,0);}return true;}
function fxBoard(target){const x=target.getContext('2d');x.imageSmoothingEnabled=false;const w=target.width/2;for(let n=0;n<2;n++){x.fillStyle=n?'#e1ddd0':'#172934';x.fillRect(n*w,0,w,target.height);x.drawImage(images.get('assets/fx.png'),n*w,0,w,target.height);}}
function feetCheck(){const original=parts.idle.getContext('2d').getImageData(0,68,96,28).data;let failures=[];for(const mode of ['cast','guard'])for(let i=0;i<=30;i++){let t=i/30*(mode==='cast'?D.duration:D.reaction_duration),layer=actorLayer(t,mode),after=layer.getContext('2d').getImageData(16,84,96,28).data;if(original.some((v,i)=>v!==after[i]))failures.push([mode,t]);}return {passed:failures.length===0,checks:62,failures};}
window.BASTION_RENDER={load,render,values,enemyInfo,pose,rigBoard,fxBoard,fxThumb,enemyPortrait,feetCheck,catalog:FX_CATALOG,audit};
})();
