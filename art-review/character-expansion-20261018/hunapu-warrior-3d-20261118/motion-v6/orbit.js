(() => {
  const stage = byId('orbit-stage');
  const labels = {head:'头部', body:'全身', hand:'握剑手', collar:'领口'};
  let scope = 'head';
  let step = 0;
  let comparing = false;
  let spinning = null;
  let drag = null;
  const retained = new Map();
  function prefetch(file) {
    if (retained.has(file)) return;
    const image = new Image();
    image.src = file;
    retained.set(file, image);
    if (retained.size > 20) retained.delete(retained.keys().next().value);
  }
  function path(which, frame) {
    const number = String((frame + 24) % 24).padStart(2, '0');
    return which === 'new' ? 'motion-v6/orbit/' + scope + '-' + number + '.webp' :
      'head-v4/media/' + scope + '-after-' + number + '.webp';
  }
  function stop() {
    if (spinning !== null) clearInterval(spinning);
    spinning = null;
    byId('orbit-spin').textContent = '自动环视';
    byId('orbit-spin').setAttribute('aria-pressed','false');
  }
  function render(value, fromTimer = false) {
    if (!fromTimer) stop();
    step = (value % 24 + 24) % 24;
    const angle = step * 15;
    for (const [side, id, label] of [['new','orbit-new','当前模型'],['old','orbit-old','第四版']]) {
      if (side === 'old' && !comparing) continue;
      const img = byId(id);
      img.src = path(side, step);
      img.alt = label + labels[scope] + '，展示角度 ' + angle + ' 度';
      prefetch(path(side, step + 1));
      prefetch(path(side, step - 1));
    }
    byId('orbit-degrees').value = angle + '°';
    byId('orbit-range').value = step;
    byId('orbit-range').setAttribute('aria-valuetext', angle + ' 度');
    pressed('[data-orbit-angle]', 'orbitAngle', String(step));
    pressed('[data-orbit-scope]', 'orbitScope', scope);
  }
  function compare(value) {
    comparing = value;
    byId('orbit-prior').hidden = !value;
    stage.classList.toggle('compare', value);
    byId('orbit-compare').setAttribute('aria-pressed', String(value));
    render(step);
  }
  for (const button of all('[data-orbit-scope]')) button.onclick = () => {
    scope = button.dataset.orbitScope;
    render(step);
  };
  for (const button of all('[data-orbit-angle]')) button.onclick = () => render(Number(button.dataset.orbitAngle));
  byId('orbit-prev').onclick = () => render(step - 1);
  byId('orbit-next').onclick = () => render(step + 1);
  byId('orbit-range').oninput = e => render(Number(e.target.value));
  byId('orbit-shade').onclick = e => e.currentTarget.setAttribute('aria-pressed', String(stage.classList.toggle('deep')));
  byId('orbit-compare').onclick = () => compare(!comparing);
  byId('orbit-spin').onclick = () => {
    if (spinning !== null) { stop(); return; }
    byId('orbit-spin').textContent = '暂停环视';
    byId('orbit-spin').setAttribute('aria-pressed','true');
    spinning = setInterval(() => render(step + 1, true), 230);
  };
  stage.onkeydown = e => {
    if (e.key !== 'ArrowLeft' && e.key !== 'ArrowRight') return;
    e.preventDefault();render(step + (e.key === 'ArrowLeft' ? -1 : 1));
  };
  stage.onpointerdown = e => {
    if (e.button !== 0 || drag) return;
    stop();drag = {x:e.clientX, step, id:e.pointerId};
    stage.setPointerCapture(e.pointerId);stage.classList.add('dragging');
  };
  stage.onpointermove = e => {
    if (!drag || drag.id !== e.pointerId) return;
    const value = drag.step + Math.round((e.clientX - drag.x) / Math.max(12, stage.clientWidth / 24));
    if (((value % 24 + 24) % 24) !== step) render(value);
  };
  stage.onlostpointercapture = stage.onpointercancel = () => { drag = null;stage.classList.remove('dragging'); };
  document.addEventListener('visibilitychange', () => { if (document.hidden) stop(); });
  compare(window.matchMedia('(min-width: 761px)').matches);
})();

(() => {
  let reference = 8;
  function selectReference(frame) {
    reference = frame;
    const number = String(frame).padStart(2, '0');
    for (const [side, name] of [['old','第五版'],['new','修正后']]) {
      const img = byId('run-' + side);
      img.src = 'motion-v6/media/run-' + side + '-' + number + '.webp';
      img.alt = name + '跑动第 ' + frame + ' 帧的双腿';
    }
    pressed('[data-run-proof]', 'runProof', String(frame));
    if (selected === 'run' && angle === 'hero' && !waiting) seek(frame - 1);
    else showClip('run','hero',false,false,frame - 1);
  }
  for (const button of all('[data-run-proof]')) button.onclick = () => selectReference(Number(button.dataset.runProof));
  byId('run-proof').addEventListener('toggle', e => { if (e.currentTarget.open) selectReference(reference); });
})();
