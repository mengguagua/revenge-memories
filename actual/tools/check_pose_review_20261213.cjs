const fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url'),{chromium}=require('playwright');
const out=path.resolve(__dirname,'../../art-review/character-expansion-20261018/poses-20261213'), url=pathToFileURL(path.join(out,'index.html')).href;
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:process.env.CHROME_PATH});
 const qa={errors:[],viewports:[],presets:0,profiles:0,actions:0,maps:0};
 try{
  const p=await browser.newPage({viewport:{width:1344,height:960},offline:true});
  p.on('pageerror',e=>qa.errors.push(e.message));p.on('requestfailed',r=>qa.errors.push(r.url()));
  await p.goto(url,{waitUntil:'load'});await p.waitForFunction(()=>ready);
  const test=(ok,label)=>{if(!ok)qa.errors.push(label)};
  async function shot(n){
   const file=path.join(out,'checks',n+'.png');
   await p.screenshot({path:file,animations:'disabled'});
   require('node:child_process').execFileSync('oxipng',['-o','2','--strip','safe','-q',file]);
  }
  async function layout(){
   const details=await p.evaluate(()=>{
    const elements=[...document.querySelectorAll('button,select,figure > figcaption, h1,h2,.inspect p,summary')].filter(el=>el.clientWidth);
    const problems=[];
    for(const el of elements){
     const rect=el.getBoundingClientRect();
     if(el.scrollWidth>el.clientWidth+1)problems.push('overflow '+el.innerText.slice(0,20));
     const style=getComputedStyle(el);
     if(el.matches('button,select')){
      const ctx=document.createElement('canvas').getContext('2d');ctx.font=style.font;
      const w=ctx.measureText(el.matches('select')?el.selectedOptions[0].textContent:el.textContent).width;
      if(el.matches('button')&&(rect.width<w+8||parseFloat(style.paddingTop)<4))problems.push('spacing '+el.textContent);
      if(el.matches('select')&&el.clientWidth<w+25)problems.push('select '+el.selectedOptions[0].textContent);
     }
     for(const next of elements.slice(elements.indexOf(el)+1)){
      const b=next.getBoundingClientRect();
      if(Math.min(b.right,rect.right)-Math.max(b.left,rect.left)>1&&Math.min(b.bottom,rect.bottom)-Math.max(b.top,rect.top)>1)problems.push('overlap '+el.innerText.slice(0,20));
     }
    }
    if(document.documentElement.scrollWidth>innerWidth)problems.push('page overflow');
    return {width:innerWidth,controls:elements.length,problems}
   });qa.viewports.push(details);test(!details.problems.length,'layout '+details.width);
  }
  await p.locator('#play').click();await p.locator('#next').click();const f=await p.evaluate(()=>current);
  await p.locator('#prev').click();test(await p.evaluate(()=>current)===f-1,'prev');
  await p.locator('#reset').click();test(await p.evaluate(()=>current===0&&!playing),'reset');
  await p.locator('#play').click();await p.waitForTimeout(180);test(await p.evaluate(()=>current>0),'play');
  await p.locator('#play').click();await p.locator('#rates button').last().click();test(await p.evaluate(()=>rate===1),'rate');
  for(const i of [0,1,2,3,4,5,6,7,8,9,10,11]){
   await p.locator('#presets button').nth(i).click();await p.waitForFunction(()=>ready);await p.evaluate(()=>{playing=false;hud();seek(nav.find(row=>row[0]===$('presets').querySelector('[aria-pressed=true]').textContent)[3])});
   const first=await p.locator('#before').screenshot(),second=await p.locator('#after').screenshot();
   test(!first.equals(second),'visible difference '+i);
   test(await p.evaluate(()=>!$('alert').textContent && $('before').width>0&&$('after').width>0),'preset '+i);
   qa.presets++;if(i<=5||i===10)await shot('case-'+i);if(i===0){await p.locator('#film button').first().click();test(await p.evaluate(()=>current===0),'strip');await p.locator('#strip').screenshot({path:path.join(out,'checks','film.png')});await p.evaluate(()=>window.scrollTo(0,0));}
  }
  await p.locator('#presets button').nth(1).click();await p.waitForFunction(()=>ready);
  await p.locator('#bg').selectOption('light');await p.locator('#zoom').selectOption('4');
  await p.evaluate(()=>seek(80));await shot('light-4x');
  await p.locator('#zoom').selectOption('1');await p.locator('#bg').selectOption('grid');await shot('grid-1x');
  await p.locator('#zoom').selectOption('auto');await p.locator('#bg').selectOption('dark');
  for(const width of [1344,1024,912,768,600,390,360,320]){
   await p.setViewportSize({width,height:895});await p.evaluate(()=>paint());await layout();
   if(width===390)await shot('compact');
  }
  await p.setViewportSize({width:1100,height:840});await p.evaluate(()=>{playing=false;hud()});
  await p.evaluate(()=>{$('report').open=true;});
  await p.locator('#numbers button').filter({hasText:'盟军狙击手'}).first().click();await p.waitForFunction(()=>ready);
  test(await p.evaluate(()=>mapMode&&key==='13_ally'&&mapState.walk.edited.includes(mapPose(32,true).at)),'map deep link');
  await p.evaluate(()=>{$('report').open=false;});
  const all=await p.evaluate(async()=>{
   let actions=0,maps=0,profilesCount=0,changed=0,problems=[];
   for(const [k,pr]of Object.entries(profiles)){
    profilesCount++;$('actor').value=k;setScenes('battle');
    if(pr.b){
     setActions();
     for(let i=0;i<pr.actions.length;i++){
      $('action').selectedIndex=i;await openClip();
      if(!ready||!$('alert').hidden)problems.push(k+' action '+i);
      if(action.changed)changed++;if(action.index!==pr.actions[i].index)problems.push(k+" index "+i);
      for(const t of [0,cut||0,total-1])seek(t);
      actions++;
     }
    }
    setScenes('map');
    for(const state of Object.keys(pr.states)){
     $('scene').value='map-'+state;setActions();
     for(let i=0;i<routes.length;i++){
      $('action').selectedIndex=i;await openClip();
      if(!ready||!$('alert').hidden)problems.push(k+' '+state+' '+i);
      for(const t of [0,26,32,total-1])seek(t);
      maps++;
     }
    }
   }
   return {profiles:profilesCount,actions,maps,changed,problems};
  });Object.assign(qa,all);
  test(!all.problems.length && all.actions===1080&&all.maps===420,'library');
  console.log(JSON.stringify(qa));fs.writeFileSync(path.join(out,'checks','browser.json'),JSON.stringify(qa,null,2)+'\n');
  if(qa.errors.length)process.exitCode=1;
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exit(1)})
