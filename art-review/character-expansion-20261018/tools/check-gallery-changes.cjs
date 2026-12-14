const {chromium}=require('playwright'),path=require('node:path'),fs=require('node:fs'),{pathToFileURL}=require('node:url');
const base=path.resolve(__dirname,'..'),out=path.join(base,'poses-20261213/checks');
const url=file=>pathToFileURL(path.join(base,file)).href;
(async()=>{
 const b=await chromium.launch({headless:true,executablePath:process.env.CHROME_PATH});
 const qa={errors:[],layouts:[],links:0,checked:0,compared:0};
 const test=(ok,msg)=>{if(!ok)qa.errors.push(msg)};
 try{
 const p=await b.newPage({viewport:{width:1430,height:1000},offline:true});
 p.on('pageerror',e=>{console.log(e.message);qa.errors.push(e.message)});p.on('requestfailed',r=>qa.errors.push(r.url()));
 async function ready(){await p.waitForFunction(()=>window.motionReview?.getState?.().ready,null,{timeout:7000})}
 async function shot(name){await p.screenshot({path:path.join(out,'gallery-'+name+'.png'),animations:'disabled'})}
 async function layout(scope){
 const detail=await p.evaluate(scope=>{
  const clipped=el=>{
   const r=el.getBoundingClientRect(),parent=el.closest('#change-actors');
   if(!parent)return r;
   const b=parent.getBoundingClientRect();
   return {top:Math.max(b.top,r.top),bottom:Math.min(b.bottom,r.bottom),left:Math.max(b.left,r.left),right:Math.min(b.right,r.right)}
  };
  const problems=[],visible=Array.from(document.querySelectorAll(scope)).filter(e=>e.offsetWidth&&e.offsetHeight);
  for(let el of visible){
   if(el.scrollWidth>el.clientWidth+2)problems.push('width '+el.id+' '+el.innerText.slice(0,15));
   if(el.tagName==='SELECT'){
    const ctx=document.createElement('canvas').getContext('2d');ctx.font=getComputedStyle(el).font;
    if(ctx.measureText(el.selectedOptions[0].text).width+28>el.clientWidth)problems.push('select '+el.selectedOptions[0].text);
   }
   if(el.tagName==='BUTTON'&&parseFloat(getComputedStyle(el).paddingBlockStart)<4)problems.push('inset '+el.id);
   const rect=clipped(el);
   for(let j of visible.slice(visible.indexOf(el)+1)){
    if(el.contains(j)||j.contains(el))continue;
    const r=clipped(j);
    if(Math.min(rect.right,r.right)>Math.max(rect.left,r.left)+1&&Math.min(rect.bottom,r.bottom)>Math.max(rect.top,r.top)+1)problems.push('overlap '+(el.id||el.innerText.slice(0,15))+' / '+(j.id||j.innerText.slice(0,15)));
   }
  }
  if(document.documentElement.scrollWidth>innerWidth+1)problems.push('overflow');
  return {width:innerWidth,elements:visible.length,problems}
 },scope);
 qa.layouts.push(detail);test(!detail.problems.length,'layout '+JSON.stringify(detail))
 }
 await p.goto(url('index.html'));await ready();await shot('main');
 const print=await p.evaluate(()=>[galleryChanges.summary(),motionReview.getState(),document.querySelector('#change-results').textContent]);
 const summary=JSON.parse(fs.readFileSync(path.join(out,'rollback.json'))).summary;
 console.log(print);test(print[0].groups===summary.groups&&print[0].entries===summary.remaining&&print[0].restored===summary.restored&&print[0].entries+print[0].restored===537,'counts');
 const mainScope='#poses-20261213 button,#poses-20261213 select,#poses-20261213 input,#change-text,.screen-title,.rev-head h2,#change-title,#change-position,.rev-audit a,.rev-audit p';
 await layout(mainScope);
 await p.locator('#compare-original').click();test(await p.locator('#source-label').textContent()==='原作','original');
 await p.locator('#compare-last').click();await p.locator('#next').click();
 test(await p.evaluate(()=>motionReview.getState().tick)===print[1].tick+1,'step');
 await p.locator('#seen-change').click();await p.locator('#only-unseen').click();
 test(await p.evaluate(()=>document.getElementById('change-results').textContent.includes((galleryChanges.summary().groups-1)+' 项')),'seen');
 await p.locator('#only-unseen').click();await p.locator('#seen-change').click();
 await p.locator('#next-change').click();await ready();await p.locator('#prev-change').click();await ready();
 test(await p.evaluate(()=>motionReview.getState().action)===print[1].action,'navigate');
 await p.locator('#change-mode').selectOption('each');
 test(await p.locator('#change-results').textContent().then(s=>s.includes(summary.remaining+' 项')),'expanded');
 await p.locator('#change-search').fill('盾牌');test(await p.locator('.rev-item').count()>0,'query');await p.locator('#change-search').fill('');
 await p.locator('[data-type=cinema]').click();await ready();await shot('bow');await p.locator('#next-change').click();await ready();
 await p.locator('[data-type=map]').click();await ready();await shot('map');
 await p.locator('[data-type=all]').click();
 await p.evaluate(()=>motionReview.select('professions-class-7-ally-battle--original_class_7_normal'));await ready();
 for(let width of [1260,1024,960,768,600,390,360,320]){
   await p.setViewportSize({width,height:940});await p.evaluate(()=>scrollTo(0,0));await layout(mainScope);if(width===390){await shot('mobile');await p.locator('#review-player').evaluate(e=>e.scrollIntoView());await shot('mobile-player')}
 }
 await p.setViewportSize({width:1340,height:960});
 const list=await p.evaluate(()=>Array.from(galleryChanges.items.keys()));
 await p.goto(url('poses-20261213/changes.html'));await shot('list');
 const links=await p.evaluate(()=>Array.from(document.querySelectorAll('td.link a'),a=>new URL(a.href).searchParams.get('action')));
 qa.links=links.length;test(new Set(links).size===summary.remaining&&list.every((x,i)=>links[i]===x),'links');
 await layout('header a,form button,form input,form select,tbody tr:first-child a');
 await p.locator('#q').fill('飞马');test(await p.locator('tbody tr:visible').count()>0,'search');
 await p.setViewportSize({width:390,height:910});await layout('header a,form button,form input,form select,tbody tr:first-child a');await shot('list-mobile');
 await p.locator('tbody tr:visible a').first().click();await ready();
 test(await p.evaluate(()=>motionReview.getState().action===new URL(location.href).searchParams.get('action')),'deep link');
 await p.setViewportSize({width:1320,height:900});
 await p.goto(url('index.html')+'?action=water-monkey-walk-up#motion-player');await ready();
 test(await p.evaluate(()=>!motionReview.getState().revision&&document.getElementById('action').value==='water-monkey-walk-up'),'old reference');
 const samples={
   'professions-class-12-ally-maps-tactical-walk--walk-right':45,
   'hunapu-battle--original_class_21_normal':139,
   'professions-class-9-ally-maps-tactical-walk--walk-up':20,
   'professions-class-16-ally-battle--class_16_ally_item_23':79,
   'professions-class-17-enemy-battle--original_class_17_enemy_normal':84
 };
 for(const [id,tick] of Object.entries(samples)){
   await p.locator('.rev-audit a[href*="'+id+'"]').click();await ready();
   const state=await p.evaluate(()=>motionReview.getState());
   test(state.tick===tick&&state.action===id&&!state.revision&&state.restored,'restored link '+id);
   await p.locator('#review-player').evaluate(e=>e.scrollIntoView());await shot('restored-'+(tick+1));
 }
 await p.goto(url('poses-20261213/audit/index.html'));
 const auditScope='header a,button,input,h1,section div,article:first-child a,article:first-child p,article:first-child div,nav a';
 await layout(auditScope);await shot('audit');
 test(await p.locator('article').count()===summary.restored,'default restored');
 await p.locator('[data-key=initial]').click();
 const auditIds=await p.evaluate(()=>Array.from(document.querySelectorAll('article a'),a=>new URL(a.href).searchParams.get('action')));
 test(auditIds.length===summary.initial&&new Set(auditIds).size===summary.initial,'audit links');
 await p.setViewportSize({width:360,height:850});await layout(auditScope);await shot('audit-mobile');
 await p.locator('[data-key=restored]').click();await p.locator('#q').fill('胡纳普 普通攻击');
 await p.locator('article a').first().click();await ready();await layout(mainScope);
 await p.setViewportSize({width:1320,height:900});
 test(await p.evaluate(ids=>ids.every(id=>galleryChanges.restored.has(id)||galleryChanges.items.has(id)),auditIds),'audit routes');
 const stats=await p.evaluate(async feedback=>{
   const issues=[];let checked=0,compared=0;
   const wait=()=>new Promise(resolve=>requestAnimationFrame(resolve));
   for(const [id,r]of galleryChanges.items){
     motionReview.select(id);
     let lim=0;while(!motionReview.getState().ready&&lim++<180)await wait();
     const s=motionReview.getState();
     if(!s.ready||s.action!==id||!s.revision||!r.ranges.some(([l,h])=>s.tick>=l&&s.tick<=h)||!document.querySelector('#new-missing').hidden||!document.querySelector('#old-missing').hidden||!document.querySelector('#poses canvas'))issues.push('initial '+id);
     for(const t of galleryChanges.stops(r)){
       motionReview.seek(t);compared++;
       if(document.getElementById('original').width!==document.getElementById('redrawn').width)issues.push('size '+id);
     }
     if(r.entry.contactTick!=null)motionReview.seek(r.entry.contactTick);
     motionReview.seek(r.entry.frames.length+(r.entry.reviewTailFrames?.length||0)-1);checked++;
   }
   // Local file canvases are opaque to readback. Compare every draw command
   // including texture URL, crop, transform, alpha, and colour modulation instead.
   let restored=0,equalDraws=0;
   const commands={original:[],redrawn:[]};
   // A restored action may share a new sheet with another ability. The
   // audit checked the corresponding cells byte for byte. Only normalize
   // the URL when the draw actually selects one of those unchanged cells.
   let sheet;
   const proto=CanvasRenderingContext2D.prototype,draw=proto.drawImage;
   proto.drawImage=function(img,...args){
     const list=commands[this.canvas.id];
     if(list){
       let src=img.src;
       const slot=args[1]/sheet.h*sheet.c+args[0]/sheet.w;
       if(sheet.q && !sheet.edited.includes(slot) && args[2]===sheet.w && args[3]===sheet.h &&
          new URL(src).pathname===new URL('poses-20261213/'+sheet.q,document.baseURI).pathname){
         src=new URL('poses-20261213/'+sheet.p,document.baseURI).href;
       }
       list.push([src,...args,...this.getTransform().toFloat64Array(),this.globalAlpha,this.filter]);
     }
     return draw.call(this,img,...args)
   };
   for(const [id,r] of galleryChanges.restored){
     sheet=r.sheet||r.role.d.b;motionReview.select(id);
     let lim=0;while(!motionReview.getState().ready&&lim++<180)await wait();
     const s=motionReview.getState();
     if(!s.restored||s.action!==id||s.revision||!s.ready||!document.querySelector('#new-missing').hidden||!document.querySelector('#old-missing').hidden)issues.push('load '+id);
     const samples=new Set([s.tick,...r.ranges.flatMap(([l,h])=>[l,h])]);
     if(Object.hasOwn(feedback,id)){
       for(let i=0;i<r.entry.frames.length;i++)samples.add(i);
     }
     for(const t of samples){
       commands.original.length=commands.redrawn.length=0;motionReview.seek(t);
       const left=document.getElementById('original'),right=document.getElementById('redrawn');
       if(left.width!==right.width||left.height!==right.height||JSON.stringify(commands.original)!==JSON.stringify(commands.redrawn))issues.push('draw '+id+' '+t);
       else equalDraws++;
     }
     restored++;
   }
   proto.drawImage=draw;return {checked,compared,restored,equalDraws,issues}
 },samples);
 Object.assign(qa,stats);test(stats.restored===summary.restored&&stats.checked===summary.remaining&&stats.issues.length===0,'missing '+JSON.stringify(stats.issues.slice(0,6)));
 }finally{
 await b.close();fs.writeFileSync(path.join(out,'gallery.json'),JSON.stringify(qa,null,2)+'\n');
 console.log(JSON.stringify({errors:qa.errors.slice(0,8),links:qa.links,checked:qa.checked,compared:qa.compared}));if(qa.errors.length)process.exitCode=1
 }
})().catch(e=>{console.error(e);process.exitCode=1});
