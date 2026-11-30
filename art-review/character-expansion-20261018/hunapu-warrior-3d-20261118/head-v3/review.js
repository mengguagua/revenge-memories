'use strict';
const media = 'head-v3/media/';
const priorMedia = 'head-v2/media/';
const byId = id => document.getElementById(id);
const all = selector => Array.from(document.querySelectorAll(selector));
let turn = 4;
let scope = 'head';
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
  const oldFile = scope === 'body' ? priorMedia + 'body-' + id + '.webp' : media + scope + '-before-' + id + '.webp';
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
byId('view').onchange = event => {
  const view = event.target.value;
  const name = event.target.selectedOptions[0].textContent;
  for (const [id, image, label] of [
    ['layer-shaded', 'hair', '带发造型'], ['layer-clay', 'clay', '去发灰模'], ['layer-outline', 'outline', '轮廓叠合']
  ]) {
    byId(id).src = media + image + '-' + view + '.webp';
    byId(id).alt = name + '，' + label;
  }
};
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

const proofNotes = {
  collar: '旧领在喉咙前闭合，肤色和象牙包边都画在布面上。新领口有真实的 V 形开口、内衬和包边，下颌网格向下连续接成脖子。穿过前襟中央五个高度的视线都先落在皮肤上。',
  grip: '五根手指分别贴合实际的缠柄表面，腕口与掌背相接。全身 60° 视角下，剑刃的画面下倾角从约 39° 调到约 30°，指定持盾帧的剑刃约为 28°。'
};
for (const button of all('[data-proof]')) button.onclick = () => {
  const mode = button.dataset.proof;
  press('[data-proof]', 'proof', mode);
  const name = mode === 'collar' ? '立领' : '握剑手';
  byId('proof-old').src = media + mode + '-clay-before.webp';
  byId('proof-new').src = media + mode + '-clay-after.webp';
  byId('proof-old').alt = '修改前的' + name + '灰模';
  byId('proof-new').alt = '本次的' + name + '灰模';
  byId('proof-note').textContent = proofNotes[mode];
};

drawTurn();
