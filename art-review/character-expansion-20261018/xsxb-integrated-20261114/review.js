/* Both canvases read the same paired production video, so seeking cannot drift. */
(() => {
  const $ = id => document.getElementById(id);
  const video = $('player'), before = $('before'), after = $('after');
  const contexts = [before.getContext('2d'), after.getContext('2d')];
  let current, poster = new Image(), ready = false, generation = 0, startFromBeginning = true;
  const tabs = [];
  const colorNames = {blue:'蓝色剑光', red:'红色剑光', silver:'银白 · 暗橙',original:'必杀已恢复原特效'};
  function geometry() {
    if ($('view').value === 'phone') return [0, 0, 592, 240];
    return current.kind === 'cinema' ? [116, 0, 406, 174] : [191, 0, 256, 128];
  }
  function paint(source, factor) {
    if (!current || !source || !(source.videoWidth || source.naturalWidth)) return;
    const [x, y, w, h] = geometry(), zoom = $('zoom').value==='fit'?1:Number($('zoom').value);
    document.querySelectorAll('.stage').forEach(stage=>stage.dataset.fit=String($('view').value==='phone'||$('zoom').value==='fit'));
    [before, after].forEach((canvas, i) => {
      if (canvas.width !== w*zoom || canvas.height !== h*zoom) {canvas.width=w*zoom; canvas.height=h*zoom;}
      contexts[i].imageSmoothingEnabled = false;
      contexts[i].drawImage(source, (x+i*592)*factor, y*factor, w*factor, h*factor, 0, 0, canvas.width, canvas.height);
    });
  }
  function render() {
    if (!current) return;
    if (ready && video.readyState >= 2) paint(video, video.videoWidth/1184);
    else paint(poster, 1);
    const time = ready ? video.currentTime : current.posterTime;
    $('seek').value = Math.round(time*60);
    const relative = time-current.contact;
    $('readout').textContent = `${time.toFixed(2)} / ${current.duration.toFixed(2)} s · 命中 ${relative>=0?'+':''}${relative.toFixed(2)} s`;
    $('play').textContent = !video.paused?'暂停':startFromBeginning||time<.05?'播放一次':time>=current.duration-.1?'重新播放':'继续播放';
  }
  function seek(time, pause=true, initial=false) {
    if (pause) video.pause();
    if (!ready) return;
    const frame=Math.max(0,Math.min(current.frames-2,Math.round(time*60)));
    video.currentTime = frame/60+.0001;
    startFromBeginning=initial;
  }
  function select(row, updateHash=true) {
    generation++;
    const token = generation;
    video.pause(); ready=false; current=row;startFromBeginning=true;
    $('caseTitle').textContent = `${row.title} · ${row.subtitle}`;
    $('subtitle').textContent = `同一攻击事件 · ${row.hpStart} → ${row.hpEnd} HP · 接入前／后同步`;
    $('palette').textContent=colorNames[row.palette];$('palette').className='palette '+row.palette;
    $('effectLabel').textContent=row.kind==='cinema'?'原有必杀特效 · 已恢复':row.registered?'XSXB 剑轨校准版':row.tuned?'XSXB 柔光延长版':'XSXB 完整效果';
    $('zoom').value = $('view').value==='phone'?'fit':row.kind==='cinema' ? '1' : (innerWidth<700 ? '1' : '2');
    $('playbackNote').textContent=`整段实录 ${row.duration.toFixed(2)} 秒，包含${row.kind==='cinema'?'必杀演出':'准备、挥剑'}、扣血和收势；一次命中、一次结算。默认不循环。`;
    document.querySelectorAll('[data-moment="firstAt"],[data-moment="secondAt"],[data-moment="tailAt"]').forEach(button=>button.hidden=row.kind==='cinema');
    document.querySelector('[data-moment="firstAt"]').textContent=row.tuned&&row.palette==='blue'?'下斩 · 第一道':'第一段剑光';
    document.querySelector('[data-moment="secondAt"]').textContent=row.tuned&&row.palette==='blue'?'上挑 · 第二道稍弱':'第二段剑光';
    $('seek').max=row.frames-1;
    tabs.forEach((tab, i) => tab.setAttribute('aria-pressed',String(CASES[i]===row)));
    $('status').textContent='正在加载本组实机视频…';
    poster = new Image();poster.onload=()=>{if (token===generation)render();};poster.src=row.poster;
    video.src=row.video;video.poster=row.poster;video.playbackRate=Number($('speed').value);video.loop=$('loop').checked;
    $('movie').href=row.video;
    video.onloadedmetadata=()=>{
      if (token!==generation) return;
      ready=true;seek(row.posterTime,true,true);render();
      $('status').textContent='当前暂停在命中附近。“播放一次”从准备动作开始，播完即停；也可逐帧检查。';
    };
    if (updateHash) history.replaceState(null,'','#'+row.key);
    render();
  }
  CASES.forEach(row=>{
    const button=document.createElement('button');button.type='button';button.dataset.palette=row.palette;
    const title=document.createElement('strong'),sub=document.createElement('small');title.textContent=row.title;sub.textContent=row.subtitle;
    button.append(title,sub);button.setAttribute('aria-pressed','false');button.onclick=()=>select(row);$('cases').append(button);tabs.push(button);
  });
  $('play').onclick=async()=>{if(!ready)return;if(video.paused){if(startFromBeginning||video.currentTime>=current.duration-.1)seek(0,false);await video.play();}else video.pause();render();};
  $('replay').onclick=async()=>{seek(0,false);if(ready)await video.play();};
  $('previous').onclick=()=>seek(video.currentTime-1/60);$('next').onclick=()=>seek(video.currentTime+1/60);
  $('seek').oninput=()=>seek(Number($('seek').value)/60);
  $('speed').onchange=()=>{video.playbackRate=Number($('speed').value);};
  $('zoom').onchange=render;$('view').onchange=()=>{$('zoom').value=$('view').value==='phone'?'fit':(innerWidth<700?'1':'2');$('zoom').disabled=$('view').value==='phone';render();};
  $('loop').onchange=()=>{video.loop=$('loop').checked;};
  document.querySelectorAll('[data-moment]').forEach(button=>button.onclick=()=>seek(current[button.dataset.moment]));
  ['seeked','loadeddata','pause','play','timeupdate','ended'].forEach(name=>video.addEventListener(name,render));
  // Paused seeks can fire before the newly decoded frame reaches the video
  // texture. Paint again on presentation, including a sample's initial seek.
  if (video.requestVideoFrameCallback) {
    const presented=()=>{render();video.requestVideoFrameCallback(presented);};
    video.requestVideoFrameCallback(presented);
  }
  video.addEventListener('error',()=>{$('status').textContent='视频未能加载，请使用本地对照页面服务打开，或打开下方完整视频。';});
  function tick(){if(ready&&!video.paused)render();requestAnimationFrame(tick);}
  requestAnimationFrame(tick);
  select(CASES.find(row=>row.key===location.hash.slice(1))||CASES[0],false);
  window.REVIEW={select,seek,render,get current(){return current;},get ready(){return ready;}};
})();
