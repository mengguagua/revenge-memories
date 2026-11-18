'use strict';
const D=window.MEMORIES;
const $=id=>document.getElementById(id);
const CAT={main:'主线旅程',side:'支线见闻',background:'背景故事'};
const state={category:'main',id:D.stories.find(s=>s.chapter===1&&s.category==='main').id,spread:0,chapter:'all',catalogCategory:'main',screen:'reader',settingsIndex:3,progress:'all',outcome:'repair',pages:[]};
const isUnlocked=s=>state.progress==='all'||(s.category!=='background'&&s.chapter<=1)||(s.category==='background'&&s.title==='十年前的大断裂');
const current=()=>D.stories.find(s=>s.id===state.id);
const records=(cat=state.category)=>D.stories.filter(s=>s.category===cat);
const available=()=>records().filter(isUnlocked);
const escapeHTML=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const ordinal=chapter=>chapter===0?'序章':`第${'一二三四五'[chapter-1]}章`;
let paginationFrame=0;
function showScreen(name){cancelPageTurn();state.screen=name;for(const n of ['reader','settings','map'])$(n+'-screen').hidden=name!==n;fitLandscapePreview();if(name==='reader')schedulePagination();}
function announcement(message){$('notification').textContent=message;$('notification').hidden=false;clearTimeout(announcement.timer);announcement.timer=setTimeout(()=>$('notification').hidden=true,1800);}
function setRecord(s,reset=true){if(!s||!isUnlocked(s))return;state.id=s.id;state.category=s.category;if(reset){state.spread=0;}renderHeader();schedulePagination();}
function renderHeader(){const s=current(),r=records(),idx=r.indexOf(s);
 document.querySelectorAll('[data-category]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.category===state.category));
 for(const c of Object.keys(CAT))$('count-'+c).textContent=records(c).filter(isUnlocked).length;
 $('chapter-label').textContent=s.category==='background'?'背景故事 · '+(s.location.startsWith('人物')?'人物旧事':'世界旧闻'):s.chapterTitle;
 $('illustration').src=s.image;$('illustration').alt=s.location+' · 实机像素场景';
 $('scene-label').textContent=s.chapter===0&&s.category==='main'?'此刻 · 海峡城':s.chapter===1?'半年前 · 西大陆':s.chapter===2?'半年前 · 东群岛':s.category==='background'?'旧事与线索':s.chapter===5?'两队会合 · 神宫':s.chapter===4?'两岸来信 · 各自前行':'重逢之后 · 两岸';
 $('illustration-title').textContent=s.location;
 $('image-note').textContent=s.category==='side'?'旅途中走过的另一条路':s.category==='background'?'人们记得的名字，与从前的事':'翻开这一页，回到当时。';
 $('category-label').textContent=CAT[s.category]+(s.branches?' · '+(state.outcome==='repair'?'同意检修':'被击毁'):'');$('record-position').textContent=`${String(idx+1).padStart(2,'0')} / ${String(r.length).padStart(2,'0')}`;
 $('story-kicker').textContent=s.branches?'本次经历 · '+(state.outcome==='repair'?'同意检修':'被击毁'):s.category==='side'?'可选支线':s.category==='background'?'背景旧事':s.chapter===0?'序章':ordinal(s.chapter);
 $('story-title').textContent=s.title;
}
function fullParagraphs(){const s=current();const base=[...s.paragraphs];if(s.branches)base.splice(s.branchIndex??base.length,0,...(s.branches[state.outcome]||[]));return base;}
function schedulePagination(){cancelAnimationFrame(paginationFrame);paginationFrame=requestAnimationFrame(paginate);}
function paginate(){if(state.screen!=='reader')return;
 // Both illustration and text remain visible; measure only the available writing area.
 const anchor=state.pages.slice(0,state.spread).flat().join('').length;const book=$('book'),body=$('story-body');
 const width=body.clientWidth,height=body.clientHeight;
 if(width<40||height<24){state.pages=[['请扩大预览窗口后继续阅读。']];renderPage();return;}
 const probe=document.createElement('div');const css=getComputedStyle(body);probe.className='story-body';
 Object.assign(probe.style,{position:'fixed',left:'-20000px',top:'0',width:width+'px',height:'auto',minHeight:'0',flex:'none',visibility:'hidden',fontFamily:css.fontFamily,fontSize:css.fontSize,lineHeight:css.lineHeight,letterSpacing:css.letterSpacing,overflowWrap:css.overflowWrap,lineBreak:css.lineBreak});
 document.body.appendChild(probe);
 const fits=paras=>{probe.innerHTML=paras.map(p=>`<p>${escapeHTML(p)}</p>`).join('');return probe.getBoundingClientRect().height<=height-3;};
 const pages=[];let page=[];
 for(const para of fullParagraphs()){
  let remain=para;
  while(remain){
   if(fits([...page,remain])){page.push(remain);remain='';continue;}
   let lo=0,hi=remain.length;
   while(lo<hi){const mid=Math.ceil((lo+hi)/2);if(fits([...page,remain.slice(0,mid)]))lo=mid;else hi=mid-1;}
   if(lo===0&&page.length){pages.push(page);page=[];continue;}
   if(lo===0)lo=1;
   let cut=lo;
   // Prefer a sentence boundary. Never drop characters or mask overflow.
   if(lo<remain.length){const segment=remain.slice(0,lo);let punct=-1;for(const p of ['。','！','？','；'])punct=Math.max(punct,segment.lastIndexOf(p));if(punct>=lo*.75)cut=punct+1;if(remain[cut]==='”'&&fits([...page,remain.slice(0,cut+1)]))cut++;}
   page.push(remain.slice(0,cut));remain=remain.slice(cut);
   if(remain){pages.push(page);page=[];}
  }
 }
 if(page.length)pages.push(page);probe.remove();state.pages=pages.length?pages:[['这一页还没有写下故事。']];let consumed=0;state.spread=0;for(let i=0;i<state.pages.length;i++){const length=state.pages[i].join('').length;if(consumed+length>anchor){state.spread=i;break;}consumed+=length;state.spread=i;}renderPage();
}
function renderPage(){const p=state.pages[state.spread]||[];
 $('story-body').innerHTML=p.map(t=>`<p>${escapeHTML(t)}</p>`).join('');
 $('page-status').textContent=`第 ${state.spread+1} / ${state.pages.length} 页`;
 $('folio-left').textContent=String(state.spread*2+1).padStart(2,'0');$('folio-right').textContent=String(state.spread*2+2).padStart(2,'0');
 $('continuation').textContent=state.spread<state.pages.length-1?'故事未完 · 翻页继续':'这一则 · 记于此页';
 const list=available(),idx=list.indexOf(current());
 $('previous').disabled=idx===0&&state.spread===0;
 $('next').disabled=idx===list.length-1&&state.spread===state.pages.length-1;
 $('previous').textContent=state.spread===0?'上一则':'上一页';
 $('next').textContent=state.spread===state.pages.length-1?'下一则':'下一页';
 $('reading-help').textContent=$('device').classList.contains('phone-reading')?'点击左右页 · 左右滑动':matchMedia('(pointer:coarse)').matches?'左右轻扫 · 图文同页 · 目录选篇':'方向键翻页 · 图文同页 · Esc 返回';
}
// Godot equivalent: old-spread viewport texture + rectangular clipping + a tiled paper edge.
const PAGE_TURN_MS=380;
let pageTurn={active:false,frame:0,layer:null};
function cancelPageTurn(){
 if(pageTurn.frame)cancelAnimationFrame(pageTurn.frame);
 if(pageTurn.layer)pageTurn.layer.remove();
 pageTurn={active:false,frame:0,layer:null};
 $('book').removeAttribute('aria-busy');
 $('book').classList.remove('page-turning');
}
function applyTurn(delta){
 const list=available(),idx=list.indexOf(current());
 if(delta>0){
  if(state.spread<state.pages.length-1){state.spread++;renderPage();}
  else if(idx<list.length-1){setRecord(list[idx+1]);cancelAnimationFrame(paginationFrame);paginate();}
  else return false;
 }else{
  if(state.spread>0){state.spread--;renderPage();}
  else if(idx>0){setRecord(list[idx-1]);cancelAnimationFrame(paginationFrame);paginate();state.spread=state.pages.length-1;renderPage();}
  else return false;
 }
 return true;
}
function turn(delta){
 if(state.screen!=='reader'||!$('catalog-screen').hidden||pageTurn.active)return;
 const book=$('book');
 const oldView=book.cloneNode(true);
 oldView.removeAttribute('id');oldView.className='page-snapshot';oldView.setAttribute('aria-hidden','true');
 for(const n of oldView.querySelectorAll('[id]'))n.removeAttribute('id');
 for(const n of oldView.querySelectorAll('[aria-live]'))n.removeAttribute('aria-live');
 if(!applyTurn(delta))return;
 if(matchMedia('(prefers-reduced-motion:reduce)').matches)return;
 const layer=document.createElement('div');layer.className='page-turn-layer';layer.setAttribute('aria-hidden','true');
 const edge=document.createElement('div');edge.className='page-turn-edge';
 layer.append(oldView,edge);book.append(layer);
 pageTurn={active:true,frame:0,layer};book.setAttribute('aria-busy','true');book.classList.add('page-turning');
 const start=performance.now(),width=book.clientWidth;
 function tick(now){
  const elapsed=Math.max(0,now-start),t=Math.min(1,elapsed/PAGE_TURN_MS);
  // Twelve short steps keep the effect compatible with native pixel-art rendering.
  const progress=Math.round((1-Math.pow(1-t,2))*12)/12;
  const x=delta>0?Math.round(width*(1-progress)):Math.round(width*progress);
  oldView.style.clipPath=delta>0?`inset(0 ${Math.max(0,width-x)}px 0 0)`:`inset(0 0 0 ${x}px)`;
  edge.style.left=(x-6)+'px';edge.style.opacity=String(Math.sin(Math.PI*progress)*.9);
  layer.dataset.direction=delta>0?'next':'previous';layer.dataset.step=String(Math.round(progress*12));
  if(t<1)pageTurn.frame=requestAnimationFrame(tick);else cancelPageTurn();
 }
 pageTurn.frame=requestAnimationFrame(tick);
}
function openCatalog(cat=state.category){cancelPageTurn();state.catalogCategory=cat;state.chapter='all';$('catalog-screen').hidden=false;$('reader-screen').inert=true;renderCatalog();$('close-catalog').focus();}
function closeCatalog(){$('catalog-screen').hidden=true;$('reader-screen').inert=false;$('open-catalog').focus();}
function renderCatalog(){const cat=state.catalogCategory,group=records(cat);document.querySelectorAll('[data-catalog]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.catalog===cat));
 const chapters=[...new Set(group.map(s=>s.chapter))].sort();
 $('chapter-list').innerHTML=[['all','全部故事'],...chapters.map(ch=>[String(ch),ch===0?(cat==='background'?'世界旧闻':'序章'):ordinal(ch)])].map(([key,label])=>`<button data-chapter="${key}" aria-pressed="${state.chapter===key}">${label}</button>`).join('');
 let list=group.filter(s=>state.chapter==='all'||String(s.chapter)===state.chapter);
 $('catalog-count').textContent=`${CAT[cat]} · 已收录 ${group.filter(isUnlocked).length} / ${group.length} 则`;
 $('entry-list').innerHTML=list.length?list.map((s,i)=>{const open=isUnlocked(s);return `<button class="entry" data-record="${s.id}" aria-current="${state.id===s.id}" ${open?'':'disabled'}><span><strong>${open?escapeHTML(s.title):'尚未写下的故事'}</strong><small>${open?escapeHTML(s.category==='background'?s.location:s.chapterTitle):ordinal(s.chapter)+' · 随旅途解锁'}</small></span><span class="entry-state">${open?(state.id===s.id?'正在读':'已收录'):'未收录'}</span></button>`;}).join(''):'<p class="empty">这一章还没有收录故事。</p>';
}
function chooseCategory(cat){const list=records(cat).filter(isUnlocked);if(list.length){setRecord(list[0]);openCatalog(cat);}else openCatalog(cat);}
$('next').addEventListener('click',()=>turn(1));$('previous').addEventListener('click',()=>turn(-1));
$('open-catalog').addEventListener('click',()=>openCatalog());$('close-catalog').addEventListener('click',closeCatalog);
$('back-settings').addEventListener('click',()=>{showScreen('settings');$('open-memories').focus();});
$('open-memories').addEventListener('click',()=>{showScreen('reader');$('open-catalog').focus();});
$('back-map').addEventListener('click',()=>{showScreen('map');$('open-settings').focus();});$('open-settings').addEventListener('click',()=>{showScreen('settings');$('open-memories').focus();});
for(const b of document.querySelectorAll('[data-category]'))b.addEventListener('click',()=>chooseCategory(b.dataset.category));
for(const b of document.querySelectorAll('[data-catalog]'))b.addEventListener('click',()=>{state.catalogCategory=b.dataset.catalog;state.chapter='all';renderCatalog();});
$('chapter-list').addEventListener('click',e=>{const b=e.target.closest('[data-chapter]');if(b){state.chapter=b.dataset.chapter;renderCatalog();}});
$('entry-list').addEventListener('click',e=>{const b=e.target.closest('[data-record]');if(b&&!b.disabled){setRecord(D.stories.find(s=>s.id===b.dataset.record));closeCatalog();}});
$('preview-config').addEventListener('click',()=>{const open=$('config').hidden;$('config').hidden=!open;$('preview-config').setAttribute('aria-expanded',open);});
$('progress').addEventListener('change',e=>{state.progress=e.target.value;if(!isUnlocked(current()))setRecord(records('main').find(s=>s.chapter===1));renderHeader();if(!$('catalog-screen').hidden)renderCatalog();});
$('outcome').addEventListener('change',e=>{state.outcome=e.target.value;state.spread=0;renderHeader();schedulePagination();});
for(const b of document.querySelectorAll('[data-device]'))if(b.tagName==='BUTTON')b.addEventListener('click',()=>{$('device').dataset.device=b.dataset.device;fitLandscapePreview();document.querySelectorAll('button[data-device]').forEach(n=>n.setAttribute('aria-pressed',n===b));schedulePagination();});
document.addEventListener('keydown',e=>{
 if(['INPUT','SELECT','TEXTAREA'].includes(e.target.tagName)||e.metaKey||e.ctrlKey||e.altKey)return;
 if(['z','x','s'].includes(e.key.toLowerCase())){e.preventDefault();phoneAction({z:'confirm',x:'back',s:'menu'}[e.key.toLowerCase()]);return;}
 if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight'].includes(e.key)&&(!$('catalog-screen').hidden||state.screen==='settings')){e.preventDefault();phoneAction({ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right'}[e.key]);return;}
 if(!$('catalog-screen').hidden){if(e.key==='Escape'){e.preventDefault();closeCatalog();}else if(e.key==='Tab'){
  const f=[...$('catalog-screen').querySelectorAll('button:not(:disabled)')].filter(x=>x.offsetParent!==null),a=f[0],z=f.at(-1);if(e.shiftKey&&document.activeElement===a){e.preventDefault();z.focus();}else if(!e.shiftKey&&document.activeElement===z){e.preventDefault();a.focus();}}
  return;
 }
 if(state.screen==='reader'&&['ArrowRight','ArrowLeft','PageDown','PageUp'].includes(e.key)){e.preventDefault();turn(['ArrowRight','PageDown'].includes(e.key)?1:-1);}
 if(e.key==='Escape'){e.preventDefault();if(state.screen==='reader'){showScreen('settings');$('open-memories').focus();}else if(state.screen==='settings'){showScreen('map');$('open-settings').focus();}}
});
let lastBookSwipe=-Infinity;let touch=null;$('book').addEventListener('pointerdown',e=>{if(e.pointerType!=='mouse'||$('device').classList.contains('phone-reading')){touch={x:e.clientX,y:e.clientY,id:e.pointerId};$('book').setPointerCapture(e.pointerId);}});$('book').addEventListener('pointerup',e=>{if(!touch||touch.id!==e.pointerId)return;const dx=e.clientX-touch.x,dy=e.clientY-touch.y;touch=null;if(Math.abs(dx)>50&&Math.abs(dx)>Math.abs(dy)*1.7){lastBookSwipe=performance.now();turn(dx<0?1:-1);}});$('book').addEventListener('pointercancel',()=>touch=null);
$('book').addEventListener('click',e=>{
 if(!$('device').classList.contains('phone-reading')||performance.now()-lastBookSwipe<450)return;
 if(e.target.closest('button,a'))return;
 const rect=$('book').getBoundingClientRect();turn(e.clientX<rect.left+rect.width/2?-1:1);
});
function renderPhoneControls(layout){
 const host=$('phone-controls'),factor=layout.cssFactor,unit=layout.pixelScale*factor;
 host.innerHTML='';
 for(const entry of layout.buttons){
  const b=document.createElement('button');b.type='button';b.className='phone-key';b.id='phone-'+entry.key;b.dataset.phoneKey=entry.key;b.setAttribute('aria-label',entry.label);
  const hit=entry.physicalHit;
  Object.assign(b.style,{left:(hit[0]*factor)+'px',top:(hit[1]*factor)+'px',width:(hit[2]*factor)+'px',height:(hit[3]*factor)+'px'});
  const face=document.createElement('img');face.alt='';face.setAttribute('aria-hidden','true');face.className='phone-key-face';
  if(entry.arrow){
   face.src='media/phone-controls/direction-face.png';
   Object.assign(face.style,{left:unit+'px',top:unit+'px',width:(entry.face[2]*unit)+'px',height:(entry.face[3]*unit)+'px'});
   const arrow=document.createElement('img');arrow.src='media/phone-controls/cursor-'+entry.arrow+'.svg';arrow.alt='';arrow.setAttribute('aria-hidden','true');arrow.className='phone-key-arrow';
   const offset=Math.floor((entry.face[2]-8)/2+.5)+1;
   Object.assign(arrow.style,{left:(offset*unit)+'px',top:(offset*unit)+'px',width:(8*unit)+'px',height:(8*unit)+'px'});b.append(face,arrow);
  }else{
   face.src='media/phone-controls/action-'+entry.rect[3]+'.png';Object.assign(face.style,{left:(2*unit)+'px',top:(2*unit)+'px',width:(64*unit)+'px',height:(entry.rect[3]*unit)+'px'});
   const text=document.createElement('span');text.textContent=entry.label;text.className='phone-key-label';Object.assign(text.style,{left:(2*unit)+'px',top:(2*unit)+'px',width:(64*unit)+'px',height:(entry.rect[3]*unit)+'px',fontSize:(12*unit)+'px'});b.append(face,text);
  }
  b.addEventListener('click',()=>phoneAction(entry.key));host.append(b);
 }
 host.hidden=false;
}
function selectSetting(index){
 const rows=[...document.querySelectorAll('.settings-item')];state.settingsIndex=Math.max(0,Math.min(rows.length-1,index));
 rows.forEach((n,i)=>{n.classList.toggle('is-current',i===state.settingsIndex);if(i===state.settingsIndex)n.setAttribute('aria-current','true');else n.removeAttribute('aria-current');});
}
function phoneAction(key){
 if(key==='menu'){if(!$('catalog-screen').hidden)closeCatalog();showScreen(state.screen==='settings'?'map':'settings');return;}
 if(key==='back'){if(!$('catalog-screen').hidden)closeCatalog();else if(state.screen==='reader')showScreen('settings');else if(state.screen==='settings')showScreen('map');return;}
 if(!$('catalog-screen').hidden){
  const entries=[...$('entry-list').querySelectorAll('.entry:not(:disabled)')];
  if(key==='left'||key==='right'){
   const chapters=[...$('chapter-list').querySelectorAll('button')],at=chapters.findIndex(n=>n.getAttribute('aria-pressed')==='true');
   const next=chapters[Math.max(0,Math.min(chapters.length-1,at+(key==='right'?1:-1)))];if(next)next.click();return;
  }
  const at=entries.indexOf(document.activeElement),currentIndex=entries.findIndex(n=>n.getAttribute('aria-current')==='true');
  if(key==='up'||key==='down'){
   const next=entries[Math.max(0,Math.min(entries.length-1,(at<0?Math.max(0,currentIndex):at)+(key==='down'?1:-1)))];
   if(next){next.focus({preventScroll:true});const list=$('entry-list');if(next.offsetTop<list.scrollTop)list.scrollTop=next.offsetTop;else if(next.offsetTop+next.offsetHeight>list.scrollTop+list.clientHeight)list.scrollTop=next.offsetTop+next.offsetHeight-list.clientHeight;}return;
  }
  if(key==='confirm'){(entries[at<0?Math.max(0,currentIndex):at])?.click();return;}
  return;
 }
 if(state.screen==='settings'){
  if(['up','down','left','right'].includes(key)){
   const columns=getComputedStyle(document.querySelector('.settings-list')).gridTemplateColumns.split(' ').length;
   selectSetting(state.settingsIndex+({up:-columns,down:columns,left:-1,right:1}[key]));
  }else if(key==='confirm'){const row=document.querySelectorAll('.settings-item')[state.settingsIndex];if(row.tagName==='BUTTON')row.click();}
  return;
 }
 if(state.screen==='reader'){if(key==='left')turn(-1);if(key==='right'||key==='confirm')turn(1);return;}
 if(state.screen==='map'&&key==='confirm')$('open-settings').click();
}
function fitLandscapePreview(){cancelPageTurn();
 const wrap=document.querySelector('.preview-wrap'),device=$('device'),stage=$('display-stage'),mode=device.dataset.device;
 const phone=mode==='landscape'||(mode==='auto'&&(innerWidth<600||(innerWidth<960&&innerHeight<600)));
 device.classList.toggle('phone-mode',phone);device.classList.toggle('phone-reading',phone&&state.screen==='reader');$('phone-layout-note').hidden=!phone;
 // Clear preview-only sizing before selecting the next presentation.
 for(const prop of ['width','minWidth','maxWidth','height','flexBasis'])device.style[prop]='';
 for(const prop of ['width','height','transform','transformOrigin','position','left','top'])stage.style[prop]='';
 for(const prop of ['width','height','minHeight','transform','transformOrigin','position','left','top'])$('game').style[prop]='';
 const availableWidth=Math.max(200,wrap.clientWidth-32);
 if(phone){
  const reading=state.screen==='reader',layout=reading?PhoneLayout.reading($('phone-profile').value):PhoneLayout.layout($('phone-profile').value),[width,height]=layout.css;
  let scale=Math.min(1,availableWidth/width);
  if(innerHeight<600&&innerWidth>600){const padding=getComputedStyle(wrap);const availableHeight=innerHeight-document.querySelector('.preview-bar').offsetHeight-($('phone-layout-note').hidden?0:$('phone-layout-note').offsetHeight)-parseFloat(padding.paddingTop)-parseFloat(padding.paddingBottom);scale=Math.min(scale,Math.max(.3,availableHeight/height));}
  device.classList.add('scaled-landscape');device.classList.toggle('phone-compact',layout.logicalGame[0]<300);
  Object.assign(device.style,{width:(width*scale)+'px',minWidth:'0',maxWidth:'none',height:(height*scale)+'px',flexBasis:(width*scale)+'px'});
  Object.assign(stage.style,{width:width+'px',height:height+'px',position:'absolute',left:'0',top:'0',transform:'scale('+scale+')',transformOrigin:'top left'});
  Object.assign($('game').style,{position:'absolute',left:(layout.game[0]*layout.cssFactor)+'px',top:(layout.game[1]*layout.cssFactor)+'px',width:layout.logicalGame[0]+'px',height:layout.logicalGame[1]+'px',minHeight:'0',transform:'scale('+(layout.pixelScale*layout.cssFactor)+')',transformOrigin:'top left'});
  $('game').dataset.nativeSize=layout.logicalGame.join('x');device.dataset.phoneProfile=layout.profile;
  $('phone-layout-note').textContent=reading?'手机触屏阅读 · 点击左右书页或左右滑动翻页':layout.name+' · 保留实机左右操作区与安全区';
  if(reading)$('phone-controls').hidden=true;else renderPhoneControls(layout);
 }else{
  $('phone-controls').hidden=true;device.classList.remove('phone-compact');
  const narrow=wrap.clientWidth<600||(innerHeight>innerWidth&&wrap.clientWidth<960);device.classList.toggle('scaled-landscape',narrow);
  if(narrow){const width=1280,height=720,scale=Math.min(1,availableWidth/width);Object.assign(device.style,{width:(width*scale)+'px',minWidth:'0',maxWidth:'none',height:(height*scale)+'px',flexBasis:(width*scale)+'px'});Object.assign(stage.style,{width:width+'px',height:height+'px',position:'absolute',left:'0',top:'0',transform:'scale('+scale+')',transformOrigin:'top left'});Object.assign($('game').style,{width:width+'px',height:height+'px',minHeight:'0'});}
 }
 schedulePagination();
}
$('phone-profile').addEventListener('change',fitLandscapePreview);
for(const [i,row] of [...document.querySelectorAll('.settings-item')].entries())row.addEventListener('click',()=>selectSetting(i));
window.addEventListener('resize',fitLandscapePreview);
const ro=new ResizeObserver(schedulePagination);ro.observe($('game'));
fitLandscapePreview();document.fonts.ready.then(()=>{renderHeader();schedulePagination();});
$('scope-summary').textContent=`已整理 ${D.stories.length} 则：主线 ${records('main').length} 则、支线 ${records('side').length} 则、背景 ${records('background').length} 则；覆盖全部 31 场主线与 9 场支线战斗，以及序章、据点交谈、两岸来信、人物旧事和尾声。`;
renderHeader();schedulePagination();
