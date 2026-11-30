'use strict';
const media = 'head-v4/media/';
const priorMedia = 'head-v3/media/';
const byId = id => document.getElementById(id);
const all = selector => Array.from(document.querySelectorAll(selector));
let turn = 3;
let scope = 'hand';
let timer = null;
let dark = false;
let device = 'compact';
let avatar = 'new';
function press(selector, key, value) {
  for (const button of all(selector)) {
    button.setAttribute('aria-pressed', String(button.dataset[key] === String(value)));
  }
}
function drawTurn() {
  const id = String(turn).padStart(2, '0');
  const deg = turn * 15;
  const label = {head: '头部', body: '全身', hand: '握剑手', collar: '领口'}[scope];
  const oldFile = priorMedia + scope + '-after-' + id + '.webp';
  const newFile = media + scope + '-after-' + id + '.webp';
  const old = byId('old-image');
  const current = byId('new-image');
  old.src = oldFile;
  current.src = newFile;
  old.alt = '上一版战士' + label + '，展示角度 ' + deg + ' 度';
  current.alt = '本次修形' + label + '，展示角度 ' + deg + ' 度';
  byId('degrees').value = deg + '°';
  byId('turn').value = turn;
  byId('turn').setAttribute('aria-valuetext', deg + ' 度');
  press('[data-angle]', 'angle', turn);
}
function stop() {
  if (timer !== null) window.clearInterval(timer);
  timer = null;
  byId('spin').textContent = '环视';
  byId('spin').setAttribute('aria-pressed', 'false');
}
function selectTurn(value, pause = true) {
  if (pause) stop();
  turn = ((value % 24) + 24) % 24;
  drawTurn();
}
for (const button of all('[data-scope]')) button.addEventListener('click', () => {
  scope = button.dataset.scope;
  press('[data-scope]', 'scope', scope);
  drawTurn();
});
for (const button of all('[data-angle]')) button.addEventListener('click', () => selectTurn(Number(button.dataset.angle)));
byId('prev').onclick = () => selectTurn(turn - 1);
byId('next').onclick = () => selectTurn(turn + 1);
byId('turn').oninput = event => selectTurn(Number(event.target.value));
byId('spin').onclick = () => {
  if (timer !== null) return stop();
  byId('spin').textContent = '暂停';
  byId('spin').setAttribute('aria-pressed', 'true');
  timer = window.setInterval(() => selectTurn(turn + 1, false), 240);
};
byId('backdrop').onclick = () => {
  dark = !dark;
  byId('stage').classList.toggle('deep', dark);
  byId('backdrop').setAttribute('aria-pressed', String(dark));
};
const stage = byId('stage');
let drag = null;
stage.addEventListener('keydown', event => {
  if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') {
    event.preventDefault();
    selectTurn(turn + (event.key === 'ArrowLeft' ? -1 : 1));
  }
});
stage.addEventListener('pointerdown', event => {
  if (event.button !== 0 || drag) return;
  stop();
  drag = {x: event.clientX, start: turn, id: event.pointerId};
  stage.setPointerCapture(event.pointerId);
  stage.classList.add('dragging');
});
stage.addEventListener('pointermove', event => {
  if (!drag || drag.id !== event.pointerId) return;
  const unit = Math.max(13, stage.clientWidth / 24);
  const value = drag.start + Math.round((event.clientX - drag.x) / unit);
  if (((value % 24) + 24) % 24 !== turn) selectTurn(value);
});
function released() { drag = null; stage.classList.remove('dragging'); }
stage.addEventListener('lostpointercapture', released);
stage.addEventListener('pointercancel', released);
document.addEventListener('visibilitychange', () => { if (document.hidden) stop(); });
for (const button of all('button[data-ground]')) button.onclick = () => {
  byId('pixel-row').dataset.ground = button.dataset.ground;
  press('button[data-ground]', 'ground', button.dataset.ground);
};
function drawScreen() {
  byId('screen').src = avatar === 'new' ? media + 'detail-' + device + '.webp' :
    (avatar === 'game' ? 'media/detail-' + device + '-old.webp' : priorMedia + 'detail-' + device + '.webp');
  const layout = device === 'compact' ? '手机' : '桌面';
  const kind = {game: '原游戏肖像', prior: '上一版模型头像', new: '本次修形头像'}[avatar];
  byId('screen').alt = layout + '布局的' + kind;
}
for (const button of all('[data-device]')) button.onclick = () => {
  device = button.dataset.device;
  press('[data-device]', 'device', device);
  drawScreen();
};
for (const button of all('[data-avatar]')) button.onclick = () => {
  avatar = button.dataset.avatar;
  press('[data-avatar]', 'avatar', avatar);
  drawScreen();
};


const earStudies = {
  ear: {source: media + 'ear-source.webp', previous: media + 'ear-before.webp', current: media + 'ear-after.webp', label: '耳际近景', note: '看耳轮正上方和鬓角背后的两处暗发。两版模型使用同一机位与裁框。'},
  art: {source: priorMedia + 'art-source.webp', previous: priorMedia + 'art-after.webp', current: media + 'art-after.webp', label: '完整头部', note: '用游戏拔剑原画估算头部角度，再以同一台正交相机渲染两版模型。'},
  'under-ear': {source: media + 'ear-source.webp', previous: media + 'under-ear-before.webp', current: media + 'under-ear-after.webp', label: '隐藏外层发束的耳际', note: '两版模型都隐藏外层长发，露出贴颅发根。可以看见新底发如何绕过耳轮，接进鬓角和耳后。'}
};
for (const button of all('[data-ear]')) button.onclick = () => {
  const key = button.dataset.ear;
  const study = earStudies[key];
  press('[data-ear]', 'ear', key);
  for (const [id, src, label] of [
    ['art-source', study.source, '原画'], ['art-old', study.previous, '上一版'], ['art-new', study.current, '本次']
  ]) {
    byId(id).src = src;
    byId(id).alt = label + ' · ' + (id === 'art-source' && key === 'under-ear' ? '游戏原画耳际' : study.label);
  }
  byId('ear-note').textContent = study.note;
};
const gripViews = {
  palm: ['掌面', '暂时隐藏直剑，从反馈图的方向看掌丘、回扣的四指和搭在食指上的拇指。'],
  web: ['虎口外侧', '从角色左侧沿剑柄朝掌内看。拇指和食指围出的开口在前，后面可以看见其余三指。'],
  back: ['手背', '从角色背后查看腕口和掌骨，四个指节沿剑柄的斜度错落排列。']
};
for (const button of all('[data-proof]')) button.onclick = () => {
  const key = button.dataset.proof;
  press('[data-proof]', 'proof', key);
  byId('grip-note').textContent = gripViews[key][1];
  for (const [id, suffix, name] of [['proof-old', 'before', '上一版'], ['proof-new', 'after', '本次']]) {
    byId(id).src = media + 'grip-' + key + '-' + suffix + '.webp';
    byId(id).alt = name + '左手 · ' + gripViews[key][0] + '，已隐藏直剑';
  }
};

drawTurn();
