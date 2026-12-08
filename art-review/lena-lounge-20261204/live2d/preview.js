const stage = document.querySelector('#stage');
const display = document.querySelector('#actor');
const screen = display.getContext('2d');
const speech = document.querySelector('#speech');
const fullButton = document.querySelector('#full');
const closeButton = document.querySelector('#close');
const greetButton = document.querySelector('#greet');
const blinkButton = document.querySelector('#blink');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');

const buffer = document.createElement('canvas');
buffer.width = lenaLayers.width;
buffer.height = lenaLayers.height;
const context = buffer.getContext('2d');
const artwork = new Map();
const preview = { close: false, x: 0, y: 0, targetX: 0, targetY: 0 };
const closeCrop = [100, 6, 305, 255];
const angularUnit = Math.PI / 180;

const lines = [
  { text: '来了？窗边的位子给你留着呢。', syllables: [95, 115, 250, 105, 95, 110, 90, 100, 110, 95, 108, 115] },
  { text: '嗯，我听着。你慢慢说。', syllables: [150, 155, 105, 98, 255, 120, 100, 102, 145] },
];

let lineIndex = 0;
let voice = null;
let blinkStart = -Infinity;
let nextBlink = Infinity;
let lastFrame = 0;

function ease(value) {
  const unit = Math.max(0, Math.min(1, value));
  return unit * unit * (3 - 2 * unit);
}

function eyelid(now) {
  const elapsed = now - blinkStart;
  if (elapsed < 62) return ease(elapsed / 62);
  if (elapsed < 126) return 1;
  return 1 - ease((elapsed - 126) / 100);
}

function talkMotion(now) {
  if (!voice) return { mouth: 0, nod: 0 };
  const elapsed = now - voice.start;
  let mouth = 0;
  let end = 0;
  for (const [index, duration] of voice.syllables.entries()) {
    const start = end;
    end += duration;
    if (elapsed >= start && elapsed < end && duration < 170) {
      const phase = (elapsed - start) / duration;
      mouth = Math.sin(phase * Math.PI) * (index % 3 === 1 ? 0.66 : 1);
    }
  }
  const nod = elapsed >= 0 && elapsed < 490 ? Math.sin(elapsed / 490 * Math.PI) ** 2 : 0;
  if (elapsed >= end) voice = null;
  return { mouth, nod };
}

function drawLayer(name, opacity = 1) {
  if (opacity <= 0) return;
  const { x, y } = lenaLayers.layers[name];
  context.globalAlpha = opacity;
  context.drawImage(artwork.get(name), x, y);
  context.globalAlpha = 1;
}

function render(now) {
  const delta = Math.min(70, lastFrame ? now - lastFrame : 16);
  lastFrame = now;
  const follow = 1 - Math.exp(-delta / 96);
  preview.x += (preview.targetX - preview.x) * follow;
  preview.y += (preview.targetY - preview.y) * follow;
  if (now > nextBlink && !reducedMotion.matches) {
    blinkStart = now;
    nextBlink = now + 4200 + Math.random() * 1400;
  }

  const { mouth, nod } = talkMotion(now);
  const breath = reducedMotion.matches ? 0 : (1 + Math.sin(now / 625)) * 0.5;
  const [bodyX, bodyY] = lenaLayers.body_origin;
  const [headX, headY] = lenaLayers.head_origin;
  context.clearRect(0, 0, buffer.width, buffer.height);

  drawLayer('lower');
  context.save();
  context.translate(bodyX, bodyY);
  context.scale(1 + breath * 0.0025, 1 + breath * 0.008);
  context.translate(-bodyX, -bodyY);
  drawLayer('upper');
  context.restore();

  const lift = (headY - bodyY) * breath * 0.008;
  context.save();
  context.translate(headX + preview.x * 4.2, headY + lift + preview.y * 2.5 + nod * 3.2);
  context.rotate((preview.x * 3.4 + preview.y * 1.7 + nod * 3.1) * angularUnit);
  context.translate(-headX, -headY);
  drawLayer('head');
  drawLayer('lid-left', eyelid(now));
  drawLayer('lid-right', eyelid(now - 8));
  drawLayer('mouth-open', mouth);
  context.restore();

  screen.clearRect(0, 0, display.width, display.height);
  if (preview.close) {
    screen.drawImage(buffer, ...closeCrop, 0, 0, display.width, display.height);
  } else {
    screen.drawImage(buffer, 0, 0);
  }

  requestAnimationFrame(render);
}

function setView(close) {
  preview.close = close;
  stage.dataset.view = close ? 'close' : 'full';
  fullButton.setAttribute('aria-pressed', String(!close));
  closeButton.setAttribute('aria-pressed', String(close));
  display.width = close ? closeCrop[2] * 2 : buffer.width;
  display.height = close ? closeCrop[3] * 2 : buffer.height;
}

function followPointer(event) {
  const bounds = stage.getBoundingClientRect();
  preview.targetX = Math.max(-1, Math.min(1, (event.clientX - bounds.left) / bounds.width * 2 - 1));
  preview.targetY = Math.max(-1, Math.min(1, (event.clientY - bounds.top) / bounds.height * 2 - 1));
}

function returnToCenter() {
  preview.targetX = 0;
  preview.targetY = 0;
}

function blink() {
  const now = performance.now();
  blinkStart = now;
  nextBlink = now + 4100;
}

function greet() {
  const line = lines[lineIndex];
  lineIndex = (lineIndex + 1) % lines.length;
  speech.textContent = line.text;
  voice = { start: performance.now(), syllables: line.syllables };
  if (nextBlink - voice.start < 1100) nextBlink = voice.start + 1350;
}

async function start() {
  await Promise.all(Object.entries(lenaLayers.layers).map(async ([name, layer]) => {
    const image = new Image();
    image.src = layer.file;
    await image.decode();
    artwork.set(name, image);
  }));

  stage.addEventListener('pointermove', followPointer);
  stage.addEventListener('pointerleave', returnToCenter);
  stage.addEventListener('pointercancel', returnToCenter);
  stage.addEventListener('pointerup', event => { if (event.pointerType === 'touch') returnToCenter(); });
  stage.addEventListener('click', greet);
  greetButton.addEventListener('click', greet);
  blinkButton.addEventListener('click', blink);
  fullButton.addEventListener('click', () => setView(false));
  closeButton.addEventListener('click', () => setView(true));

  for (const button of document.querySelectorAll('button')) button.disabled = false;
  speech.textContent = '来坐会儿？茶还热着。';
  nextBlink = performance.now() + 2300;
  requestAnimationFrame(render);
}

start().catch(() => { speech.textContent = '立绘素材加载失败，请检查预览文件。'; });
