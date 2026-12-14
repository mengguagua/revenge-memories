(() => {
  "use strict";
  const get=id=>document.getElementById(id);
  const studio=document.querySelector(".studio"),stage=get("stage"),canvas=get("lena"),poster=get("poster");
  const modes=[...document.querySelectorAll("[data-shot]")],views=[...document.querySelectorAll("[data-turn]")];
  const sets=[...document.querySelectorAll("[data-set]")];
  const items=[[13,"引航星面罩"],[8,"绯红围巾"],[9,"星盘肩甲"],[5,"星扣短上衣"],[6,"贴身短裤"],[7,"环扣腰带"],[10,"翻边短靴"]];
  const outfits={all:items.map(([id])=>id),light:[5,6,8,10,13],base:[]};
  const lenses={body:{at:[.046,-.02,.854],h:1.93,w:1.04},bust:{at:[.008,-.021,1.339],h:.912,w:.737},head:{at:[0,-.033,1.546],h:.464,w:.378}};
  const norm=yaw=>((yaw%360)+360)%360;
  const bound=(x,a,b)=>Math.max(a,Math.min(b,x));
  const name={head:"头部",body:"全身",bust:"半身"};
  const thumb=k=>'renders/icons/'+String(k).padStart(2,'0')+'.webp';
  const press=(el,flag)=>el.setAttribute("aria-pressed",String(flag));
  const icon=(el,key)=>el.querySelector('use').setAttribute('href','#'+key);
  const state={shot:'body',yaw:340,pitch:3,zoom:1,shift:[0,0],parts:new Set(outfits.all)};
  let draw=null,spinning=false,raf=0,last=0,available=false,waiting=true;
  const fingers=new Map();
  let move=null;
  const buttons=items.map(([id,label])=>{
    const el=document.createElement('button');el.type="button";
    el.dataset.part=id;
    el.innerHTML='<img src="'+thumb(id)+'" draggable="false" alt=""><span>'+label+'</span><i aria-hidden="true"><svg><use href="#tick"/></svg></i>';
    el.addEventListener("click",()=>{
      if(!available)return;
      if(state.parts.has(id))state.parts.delete(id);else state.parts.add(id);
      syncParts();schedule();
    });
    get("parts").append(el);
    return el;
  });
  function syncParts(){
    get('count').textContent=state.parts.size+' / '+items.length;
    buttons.forEach(b=>{press(b,state.parts.has(+b.dataset.part));b.disabled=!available;});
    sets.forEach(b=>{
      const group=outfits[b.dataset.set];
      press(b,group.length===state.parts.size&&group.every(p=>state.parts.has(p)));
      b.disabled=!available;
    });
    get("help").textContent=available?"点选部件可单独穿脱":waiting?"正在载入分件模型…":"当前为整装环视图。请用支持 WebGL 2 的浏览器或在 Blender 中试装。";
  }
  for(const btn of sets)btn.onclick=()=>{
    if(!available)return;
    state.parts=new Set(outfits[btn.dataset.set]);
    syncParts();schedule();
  };
  function spin(toggle){
    spinning=toggle;last=0;
    press(get('auto'),toggle);icon(get('auto'),toggle?'stop':'play');
    const label=toggle?'暂停环视':'自动环视';
    get('auto').setAttribute('aria-label',label);
    get('auto').querySelector('span').textContent=label;
    schedule();
  }
  function zoom(target){
    const before=Math.max(1,state.zoom);
    state.zoom=bound(target,.75,2.5);
    if(state.shot==='head')state.shift[1]-=.154*(state.zoom-before);
    if(state.zoom<=1)state.shift=[0,0];
    schedule();
  }
  function home(){
    spin(false);
    state.shift=[0,0];state.zoom=1;state.yaw=340;state.pitch=3;
    schedule();
  }
  function shot(value){
    spin(false);state.shot=value;state.shift=[0,0];state.pitch=3;state.zoom=1;
    studio.dataset.shot=value;
    modes.forEach(el=>press(el,el.dataset.shot===value));
    schedule();
  }
  function turn(value){spin(false);state.yaw=norm(value);state.pitch=3;schedule();}
  function showFallback(){
    available=false;waiting=false;draw=null;
    get('engine').textContent='环视图';
    studio.classList.remove('live');state.parts=new Set(outfits.all);
    syncParts();schedule();
  }
  const schedule=()=>{if(!raf)raf=requestAnimationFrame(refresh)};
  function refresh(now){
    raf=0;
    if(spinning){
      if(last)state.yaw=norm(state.yaw+Math.min(now-last,110)*.021);
      last=now;schedule();
    }
    const {shot:mode,zoom:z,pitch}=state;
    const yaw=available?norm(state.yaw):norm(Math.round(state.yaw/10)*10);
    const v=Math.round(yaw)%360;
    get('angle').value=v;get('angle').setAttribute('aria-valuetext',v+' 度');get('degrees').value=v+'°';
    views.forEach(btn=>press(btn,+btn.dataset.turn===v));
    get('scale').textContent=Math.round(z*100)+'%';
    get('in').disabled=z>=2.5;get('out').disabled=z<=.75;
    get('gesture').textContent=z>1?'左右旋转 · 上下移动':available?'拖动环视 · 滚轮缩放':'左右拖动旋转';
    const xMax=Math.max(0,(z-1)*.56),yMax=Math.max(0,(z-1)*.50);
    state.shift=[bound(state.shift[0],-xMax,xMax),bound(state.shift[1],-yMax,yMax)];
    const aspect=stage.clientWidth/Math.max(stage.clientHeight,1);
    const preset=lenses[mode];
    const span=Math.max(preset.h,preset.w/aspect)/z;
    const pan=[...state.shift];
    if(mode==='head')pan[0]+=.116*Math.max(0,z-1)*Math.sin(yaw*Math.PI/180);
    if(available && mode!=='body' && span>preset.h)pan[1]+=.5*(1-preset.h/span);
    if(!available && mode!=='body')pan[1]+=Math.max(0,1-aspect)*.5*(1-z);
    const center=preset.at.slice();
    if(mode==='body'){
      const height=state.parts.has(10)?-.024:.0;
      const foot=available ? 50+100*(center[2]-height)*Math.cos(pitch*Math.PI/180)/span+100*pan[1]
                           : 50+45.8*z*Math.min(1,aspect*1152/816)+100*pan[1];
      studio.style.setProperty('--ground',foot+'%');
      studio.style.setProperty('--base',(50+pan[0]*100)+'%');
    }
    if(available){
      draw({yaw,pitch,span,pan,center,parts:state.parts});
    }else{
      const url='renders/'+mode+'/'+String(v/10).padStart(2,'0')+'.webp';
      if(poster.getAttribute('src')!==url)poster.src=url;
      poster.alt='蕾娜 · '+name[mode]+' · '+v+' 度';
      poster.style.transform='translate('+pan[0]*100+'%,'+pan[1]*100+'%) scale('+z+')';
    }
  }
  modes.forEach(btn=>btn.onclick=()=>shot(btn.dataset.shot));
  views.forEach(btn=>btn.onclick=()=>turn(+btn.dataset.turn));
  get('auto').onclick=()=>spin(!spinning);
  get('reset').onclick=home;
  get('angle').oninput=e=>turn(+e.target.value);
  get('out').onclick=()=>zoom(state.zoom-.25);
  get('in').onclick=()=>zoom(state.zoom+.25);
  get('scale').onclick=()=>zoom(1);
  get('night').onclick=()=>{
    const on=studio.classList.toggle('dark');
    press(get('night'),on);icon(get('night'),on?'sun':'moon');
    const title=on?'浅色背景':'深色背景';
    get('night').title=title;get('night').setAttribute('aria-label',title);
  };
  get('compare').onclick=()=>{
    const on=studio.classList.toggle('compare');
    press(get('compare'),on);
    get('compare').querySelector('span').textContent=on?'收起原画':'原画对照';
    if(on){shot('body');home();}
    schedule();
  };
  function baseline(){
    if(!fingers.size){move=null;return;}
    const [p,q]=[...fingers.values()];
    move={p,yaw:state.yaw,pitch:state.pitch,pan:[...state.shift],zoom:state.zoom,distance:q?Math.hypot(p.x-q.x,p.y-q.y):0};
  }
  stage.addEventListener('pointerdown',event=>{
    if(event.button!==0)return;
    stage.setPointerCapture(event.pointerId);
    fingers.set(event.pointerId,{x:event.clientX,y:event.clientY});
    spin(false);baseline();
  });
  for(const key of ['pointerup','pointercancel','lostpointercapture']){
    stage.addEventListener(key,event=>{fingers.delete(event.pointerId);baseline();});
  }
  stage.addEventListener('pointermove',event=>{
    if(!move||!fingers.has(event.pointerId))return;
    const {clientX:x,clientY:y}=event;
    fingers.set(event.pointerId,{x,y});
    if(fingers.size>1&&move.distance>1){
      const [a,b]=[...fingers.values()];
      zoom(Math.round(100*move.zoom*Math.hypot(a.x-b.x,a.y-b.y)/move.distance)/100);
      return;
    }
    const dx=x-move.p.x,dy=y-move.p.y;
    if(event.shiftKey&&state.zoom>1)state.shift[0]=move.pan[0]+dx/stage.clientWidth;
    else state.yaw=norm(move.yaw+dx*235/stage.clientWidth);
    if(state.zoom>1)state.shift[1]=move.pan[1]+dy/stage.clientHeight;
    else if(available)state.pitch=bound(move.pitch+dy*73/stage.clientHeight,-28,34);
    schedule();
  });
  stage.addEventListener('wheel',event=>{
    event.preventDefault();
    const delta=event.deltaY*(event.deltaMode===1?16:1);
    zoom(Math.round(state.zoom*Math.exp(-delta*.00185)*100)/100);
  },{passive:false});
  stage.onkeydown=ev=>{
    switch(ev.key){
    case 'ArrowLeft':turn(state.yaw-(available?5:10));break;
    case 'ArrowRight':turn(state.yaw+(available?5:10));break;
    case 'ArrowUp':case 'ArrowDown':{
      const dir=ev.key==='ArrowUp'?1:-1;
      if(state.zoom>1)state.shift[1]+=.08*dir;else state.pitch=bound(state.pitch+dir*4,-28,34);
      schedule();break;
    }
    case ' ':spin(!spinning);break;
    case 'Home':home();break;
    case '+':case '=':zoom(state.zoom+.25);break;
    case '-':zoom(state.zoom-.25);break;
    default:return;
    }
    ev.preventDefault();
  };
  document.addEventListener('visibilitychange',()=>{if(document.hidden)spin(false);});
  new ResizeObserver(schedule).observe(stage);
  canvas.addEventListener('webglcontextlost',event=>{event.preventDefault();showFallback();});
  canvas.addEventListener('webglcontextrestored',()=>location.reload());
  const boot=async()=>{
    try{
      const mesh=window.lenaGeometry;
      if(!mesh)throw Error('模型文件未就绪');
      draw=await window.loadLena(canvas,mesh);
      waiting=false;available=true;
      if(raf)cancelAnimationFrame(raf);
      last=0;refresh(performance.now());
      studio.classList.add('live');get('engine').textContent='实时 3D';
      window.lenaGeometry=null;
      syncParts();
    }catch(err){console.warn(err);showFallback();}
  };
  syncParts();schedule();
  const pack=document.createElement('script');
  pack.src='lena-mesh.js?v=veil';pack.onload=boot;pack.onerror=showFallback;
  document.body.append(pack);
})();
