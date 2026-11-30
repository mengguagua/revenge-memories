'use strict';

const media = 'motion-v5/media/';
const mediaFor = key => ({walk:'motion-v7/media/',run:'motion-v6/media/'}[key] || media);
const clips = {
  walk: {name: '走动', frames: 40, loop: true, note: '看盾侧腿从第 40 帧进入第 1、2 帧时的承重变化。展开下方对照可逐帧查看或半速过接缝。'},
  run: {name: '跑动', frames: 28, loop: true, note: '双脚沿各自的方向交替落地。截图中的第 8、13 帧可在下方展开对照。'},
  slash: {name: '斩击', frames: 47, loop: false, note: '左手持剑完成一次普通斩击。用半速或逐帧看挥出、最低点与收势。'},
  jump: {name: '跳跃', frames: 63, loop: false, note: '下蹲、起跳、腾空与落地连成一段。镜头保持高度，可以直接看双脚与地面的距离。'}
};
const views = {hero: '斜前', sword: '持剑侧'};
const byId = id => document.getElementById(id);
const all = selector => Array.from(document.querySelectorAll(selector));
const player = byId('motion-player');
const cover = byId('motion-cover');
const decoded = byId('decoded-frame');
const drawing = decoded.getContext('2d', {alpha: false});
const pixel = byId('pixel-action');
const pixelDrawing = pixel.getContext('2d');
const scrub = byId('motion-frame');
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
let selected = 'walk';
let angle = 'hero';
let currentRate = 1;
let generation = 0;
let ticker = 0;
let dragging = false;
let waiting = false;
let showFirst = true;
let paintId;
let atlas = null;
let lastPixelFrame = -1;
function drawPixelFrame(frame) {
  if (!pixelDrawing || !atlas || !atlas.complete || !atlas.naturalWidth || lastPixelFrame === frame) return;
  const w = pixel.width, h = pixel.height;
  const cols = atlas.naturalWidth / w;
  pixelDrawing.clearRect(0, 0, w, h);
  pixelDrawing.imageSmoothingEnabled = false;
  pixelDrawing.drawImage(atlas, (frame % cols) * w, Math.floor(frame / cols) * h, w, h, 0, 0, w, h);
  lastPixelFrame = frame;
  pixel.dataset.frame = frame + 1;
}
function loadPixelAtlas(key, view, initialFrame) {
  const image = new Image();
  atlas = image;
  lastPixelFrame = -1;
  pixel.dataset.frame = '';
  pixel.setAttribute('aria-label', clips[key].name + '，' + views[view] + '视角的原生像素动作');
  byId('pixel-caption').textContent = [clips[key].name, views[view], '120 × 144'].join(' · ');
  byId('native-download').href = mediaFor(key) + key + '-native.webp';
  image.onload = () => { if (atlas === image) drawPixelFrame(waiting ? initialFrame : indexOfFrame()); };
  image.src = mediaFor(key) + key + '-' + view + '-pixels.webp';
}
function paintDecoded() {
  if (waiting || showFirst || player.seeking || player.readyState < 2 || !player.videoWidth) return;
  if (drawing) {
    drawing.drawImage(player, 0, 0, decoded.width, decoded.height);
    decoded.hidden = false;
  }
  cover.hidden = true;
}
function cancelPaint() {
  if (paintId === undefined) return;
  if (player.cancelVideoFrameCallback) player.cancelVideoFrameCallback(paintId);
  else cancelAnimationFrame(paintId);
  paintId = undefined;
}
function watchVideo() {
  cancelPaint();
  const stamp = generation;
  function update() {
    paintId = undefined;
    if (stamp !== generation || player.paused || player.ended) return;
    paintDecoded();
    schedule();
  }
  function schedule() {
    paintId = player.requestVideoFrameCallback ? player.requestVideoFrameCallback(update) : requestAnimationFrame(update);
  }
  schedule();
}
function pressed(selector, key, value) {
  for (const e of all(selector)) e.setAttribute('aria-pressed', String(e.dataset[key] === value));
}
function indexOfFrame() {
  return Math.min(clips[selected].frames - 1, Math.max(0, Math.floor(player.currentTime * 30 + .005)));
}
function displayTime() {
  const frame = indexOfFrame();
  if (!waiting) drawPixelFrame(frame);
  if (!dragging) scrub.value = frame;
  byId('frame-count').textContent = (frame + 1) + ' / ' + clips[selected].frames;
  scrub.setAttribute('aria-valuetext', (frame + 1) + ' 帧，共 ' + clips[selected].frames + ' 帧');
}
function animateTime() {
  cancelAnimationFrame(ticker);
  const update = () => {
    displayTime();
    if (!player.paused && !player.ended) ticker = requestAnimationFrame(update);
  };
  update();
}
function transport() {
  const active = !player.paused && !player.ended;
  const button = byId('play');
  button.textContent = active ? '暂停' : player.ended ? '重播' : '播放';
  button.setAttribute('aria-pressed', String(active));
  animateTime();
}
function startPlaying() {
  if (player.ended || indexOfFrame() === clips[selected].frames - 1) player.currentTime = 0;
  const promise = player.play();
  if (promise) promise.catch(() => transport());
}
function showClip(key, view, preserveTime, autoplay, requestedFrame = null) {
  const stamp = ++generation;
  const prev = requestedFrame ?? (preserveTime ? indexOfFrame() : 0);
  waiting = true;
  cancelPaint();
  player.pause();
  selected = key;
  angle = view;
  const clip = clips[key];
  showFirst = prev === 0;
  decoded.hidden = true;
  cover.src = mediaFor(key) + key + '-' + view + '-first.webp';
  cover.hidden = false;
  pressed('[data-clip]', 'clip', key);
  pressed('[data-camera]', 'camera', view);
  scrub.max = clip.frames - 1;
  scrub.value = prev;
  byId('frame-count').textContent = (prev + 1) + ' / ' + clip.frames;
  byId('clip-note').textContent = clip.note;
  loadPixelAtlas(key, view, prev);
  player.setAttribute('aria-label', '胡纳普' + clip.name + '，' + views[view] + '视角');
  player.poster = cover.src;
  player.loop = clip.loop;
  player.muted = true;
  player.src = mediaFor(key) + key + '-' + view + '.mp4';
  player.onloadedmetadata = () => {
    if (stamp !== generation) return;
    waiting = false;
    player.playbackRate = currentRate;
    if (prev) player.currentTime = Math.min((prev + .04) / 30, Math.max(0, player.duration - .001));
    displayTime();
    if (autoplay) startPlaying();
  };
  player.load();
}
for (const e of all('[data-clip]')) e.addEventListener('click', () => {
  if (e.dataset.clip === selected && !player.paused && !player.ended) return;
  showClip(e.dataset.clip, angle, false, true);
});
for (const e of all('[data-camera]')) e.addEventListener('click', () => {
  if (e.dataset.camera === angle) return;
  showClip(selected, e.dataset.camera, true, !player.paused && !player.ended);
});
byId('play').onclick = () => {
  if (waiting) return;
  if (player.paused || player.ended) startPlaying();
  else player.pause();
};
function seek(frame) {
  if (waiting || !Number.isFinite(player.duration)) return;
  player.pause();
  showFirst = false;
  const ix = Math.max(0, Math.min(clips[selected].frames - 1, frame));
  player.currentTime = Math.min((ix + .04) / 30, player.duration - .001);
  scrub.value = ix;
  drawPixelFrame(ix);
  byId('frame-count').textContent = (ix + 1) + ' / ' + clips[selected].frames;
}
byId('step-back').onclick = () => seek(indexOfFrame() - 1);
byId('step-forward').onclick = () => seek(indexOfFrame() + 1);
scrub.onpointerdown = () => { dragging = true; player.pause(); };
scrub.oninput = () => seek(Number(scrub.value));
scrub.onchange = () => { dragging = false; displayTime(); };
scrub.onpointerup = () => { dragging = false; };
scrub.onpointercancel = () => { dragging = false; };
byId('rate').onchange = e => { currentRate = Number(e.target.value); player.playbackRate = currentRate; };
player.onplay = transport;
player.onplaying = () => { showFirst = false; paintDecoded(); watchVideo(); };
player.onpause = () => { cancelPaint(); paintDecoded(); transport(); };
player.onended = () => { cancelPaint(); paintDecoded(); transport(); };
player.ontimeupdate = displayTime;
player.onseeked = () => { paintDecoded(); displayTime(); };
player.onerror = () => {
  if (player.error) byId('clip-note').textContent = '视频载入失败。可以从页面顶部下载包含全部动作的 Blender 模型。';
};
document.addEventListener('visibilitychange', () => { if (document.hidden) player.pause(); });
byId('hair-view').onchange = e => {
  const value = e.target.value;
  const label = e.target.selectedOptions[0].textContent;
  for (const [id, version, name] of [['hair-old','old','第四版'],['hair-new','new','当前造型']]) {
    const img = byId(id);img.src = media + 'hair-' + version + '-' + value + '.webp';img.alt = name + '发型 · ' + label;
  }
};
for (const e of all('[data-pixel-bg]')) e.onclick = () => {
  byId('native-row').dataset.bg = e.dataset.pixelBg;
  pressed('[data-pixel-bg]', 'pixelBg', e.dataset.pixelBg);
};
for (const e of all('[data-slot]')) e.onclick = () => {
  const dev = e.dataset.slot;
  byId('slot-img').src = media + 'detail-' + dev + '.webp';
  byId('slot-img').alt = (dev === 'compact' ? '手机' : '桌面') + '角色详情的离线头像试摆';
  pressed('[data-slot]', 'slot', dev);
};
showClip('walk','hero',false,!reducedMotion);
