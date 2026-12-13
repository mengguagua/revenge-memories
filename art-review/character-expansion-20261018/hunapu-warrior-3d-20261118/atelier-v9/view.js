(() => {
  'use strict';
  const byId = id => document.getElementById(id);
  const all = selector => [...document.querySelectorAll(selector)];
  const indexText = n => String(n).padStart(2, '0');
  const cycle = (i, count) => ((i % count) + count) % count;
  const choices = {body:'全身', head:'头部', gear:'衣甲', collar:'领口', hand:'握剑手'};
  const clips = {
    walk:{name:'走动', count:40, loop:true},
    run:{name:'跑动', count:28, loop:true},
    slash:{name:'斩击', count:47, loop:false},
    jump:{name:'跳跃', count:63, loop:false}
  };
  const active = (button, state) => button.setAttribute('aria-pressed', String(state));
  function select(key, value) {
    for (const button of all('button[data-'+ key +']')) active(button, button.dataset[key] === String(value));
  }
  function theme(sectionId, buttonId) {
    const panel = byId(sectionId);
    const button = byId(buttonId);
    button.onclick = () => {
      const dark = panel.dataset.theme === 'day';
      panel.dataset.theme = dark ? 'night' : 'day';
      active(button, dark);
      button.textContent = dark ? '浅色底' : '深色底';
    };
  }
  theme('turntable', 'shade');
  theme('actions', 'motion-shade');
  const orbit = byId('viewer');
  const interval = byId('angle');
  const turntable = byId('turntable');
  let scope = 'body';
  let angle = 0;
  let compare = false;
  let timer = 0;
  let pendingView = 0;
  let drag = null;
  const images = new Map();
  function ready(url) {
    if (images.has(url)) return images.get(url);
    const img = new Image();
    img.src = url;
    const promise = img.decode().then(() => img).catch(error => {
      images.delete(url);
      throw error;
    });
    images.set(url,promise);
    if (images.size > 72) images.delete(images.keys().next().value);
    return promise;
  }
  function viewPath(version, mode, i) {
    return 'atelier-v9/views/'+version+'/'+mode+'/'+indexText(cycle(i,24))+'.webp';
  }
  function assignment(target, url, description) {
    const el = byId(target);
    el.alt = description;
    if (el.getAttribute('src') !== url) el.src = url;
  }
  function stopOrbit() {
    clearInterval(timer);
    timer = 0;
    byId('auto').textContent='自动环视';
    active(byId('auto'),false);
  }
  async function turn(target, manual = true) {
    if (manual) stopOrbit();
    const version = ++pendingView;
    angle = cycle(target,24);
    const extra = scope === 'head' ? 'body' : 'head';
    const a = viewPath('current',scope,angle);
    const b = compare ? viewPath('before',scope,angle) : viewPath('current',extra,angle);
    interval.value = angle;
    try {
      await Promise.all([ready(a),ready(b)]);
    } catch {
      if (version!==pendingView) return;
      stopOrbit();
      byId('view-notice').textContent='这个角度的图像载入失败，点击角度可重新载入。';
      byId('view-notice').hidden=false;
      return;
    }
    if (version!==pendingView) return;
    byId('view-notice').hidden=true;
    byId('degrees').value=angle*15+'°';
    interval.setAttribute('aria-valuetext', angle*15+' 度');
    turntable.dataset.mode=scope;
    const toSmall = scope==='hand';
    const captions = toSmall ? ['掌面','45°','120°','225°','300°'] : ['主视','正面','持剑侧','背面','持盾侧'];
    all('button[data-pos]').forEach((item,index)=>{item.textContent=captions[index];});
    byId('dual').classList.toggle('comparing',compare);
    byId('prior').hidden=!compare;
    byId('current-label').hidden=!compare;
    byId('notes').hidden=compare;
    assignment('hero',a,'第九版 · '+choices[scope]+' · '+angle*15+' 度');
    if (compare) {
      assignment('former',b,'上一版 · '+choices[scope]+' · '+angle*15+' 度');
    } else {
      assignment('detail-img',b,'第九版 · 同角度'+choices[extra]);
      byId('detail-label').textContent=(extra==='head'?'头部近景':'全身造型')+'　↗';
      byId('detail').setAttribute('aria-label','放大查看'+choices[extra]);
    }
    active(byId('compare'),compare);
    select('mode',scope);
    select('pos',angle);
    for (const i of [angle+1, angle-1]) {
      ready(viewPath('current',scope,i)).catch(()=>{});
      ready(viewPath(compare?'before':'current',compare?scope:extra,i)).catch(()=>{});
    }
  }
  for (const el of all('button[data-mode]')) el.onclick = () => {
    scope=el.dataset.mode;
    turn(angle);
  };
  for (const el of all('button[data-pos]')) el.onclick = () => turn(Number(el.dataset.pos));
  byId('left').onclick=()=>turn(angle-1);
  byId('right').onclick=()=>turn(angle+1);
  byId('reset').onclick=()=>turn(0);
  byId('compare').onclick=()=>{ compare=!compare; turn(angle); };
  byId('detail').onclick=()=>{scope=scope==='head'?'body':'head';turn(angle);};
  byId('auto').onclick=()=>{
    if (timer) return stopOrbit();
    active(byId('auto'),true);
    byId('auto').textContent='暂停环视';
    timer=setInterval(()=>turn(angle+1,false),180);
  };
  interval.oninput=()=>turn(Number(interval.value));
  orbit.onpointerdown = e => {
    if (e.button!==0 || drag) return;
    stopOrbit();
    orbit.setPointerCapture(e.pointerId);
    drag={id:e.pointerId, x:e.clientX, base:angle, step:Math.max(12,orbit.clientWidth/23)};
  };
  orbit.onpointermove = e => {
    if (!drag || e.pointerId!==drag.id) return;
    const next=cycle(drag.base+Math.round((e.clientX-drag.x)/drag.step),24);
    if (next!==angle) turn(next);
  };
  orbit.onlostpointercapture=orbit.onpointercancel=()=>{drag=null;};
  orbit.onkeydown=e=>{
    if (!['ArrowLeft','ArrowRight','Home',' '].includes(e.key)) return;
    e.preventDefault();
    if (e.key===' ') byId('auto').click();
    else turn(e.key==='Home'?0:angle+(e.key==='ArrowLeft'?-1:1));
  };
  turn(0);

  const play = byId('play');
  const seek = byId('seek');
  const screen = byId('screen');
  const speed = byId('speed');
  let action='walk';
  let frame=0;
  let frameCache=null;
  let playing=false;
  let tick=0;
  let lastStart=0;
  let origin=0;
  let requestID=0;
  const framePath=(name,i)=>'atelier-v9/motion/'+name+'/'+indexText(i)+'.webp';
  function display(i) {
    const clip=clips[action];
    frame=Math.min(clip.count-1,Math.max(0,i));
    seek.value=frame;
    seek.setAttribute('aria-valuetext','第 '+(frame+1)+' 帧，共 '+clip.count+' 帧');
    byId('counter').value=(frame+1)+' / '+clip.count;
    assignment('frame',framePath(action,frame),clip.name+' · 第 '+(frame+1)+' 帧');
  }
  function pause() {
    requestID++;
    playing=false;
    cancelAnimationFrame(tick);
    active(play,false);
    play.textContent=frame===clips[action].count-1?'重播':'播放';
  }
  function animate(now) {
    if (!playing) return;
    const clip=clips[action];
    const progress=origin+Math.floor((now-lastStart)*Number(speed.value)*.03);
    if (!clip.loop && progress>=clip.count) {
      display(clip.count-1);
      pause();
      return;
    }
    const next=cycle(progress,clip.count);
    if (frame!==next) display(next);
    tick=requestAnimationFrame(animate);
  }
  async function start() {
    const stamp=++requestID;
    const name=action;
    const n=clips[name].count;
    if (frame===n-1) display(0);
    playing=true;
    play.textContent='加载中';
    active(play,true);
    byId('motion-notice').hidden=true;
    try {
      if (!frameCache) {
        const pending=Array.from({length:n},(_,i)=> {
          const img=new Image();
          img.src=framePath(name,i);
          return img.decode().then(()=>img);
        });
        const decoded=await Promise.all(pending);
        if (stamp!==requestID) return;
        frameCache=decoded;
      }
    } catch {
      if (stamp!==requestID) return;
      pause();
      byId('motion-notice').textContent='动作帧载入失败，按播放可重试。';
      byId('motion-notice').hidden=false;
      return;
    }
    play.textContent='暂停';
    origin=frame;
    lastStart=performance.now();
    tick=requestAnimationFrame(animate);
  }
  function setFrame(value) {pause();display(value);play.textContent=frame===clips[action].count-1?'重播':'播放';}
  for (const button of all('[data-clip]')) button.onclick=()=>{
    pause();
    if (action!==button.dataset.clip) frameCache=null;
    action=button.dataset.clip;
    select('clip',action);
    seek.max=clips[action].count-1;
    display(0);
    start();
  };
  play.onclick=screen.onclick=()=>playing?pause():start();
  byId('next').onclick=()=>setFrame(frame+1);
  byId('prev').onclick=()=>setFrame(frame-1);
  seek.oninput=()=>setFrame(Number(seek.value));
  speed.onchange=()=>{origin=frame;lastStart=performance.now();};
  screen.onkeydown=e=>{
    if (!['ArrowLeft','ArrowRight','Home',' '].includes(e.key))return;
    e.preventDefault();
    if (e.key===' ')play.click();
    else setFrame(e.key==='Home'?0:frame+(e.key==='ArrowRight'?1:-1));
  };
  document.addEventListener('visibilitychange',()=>{
    if (document.hidden) {pause();stopOrbit();}
  });
})();


