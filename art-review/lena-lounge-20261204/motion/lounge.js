const poses = [
  { id: 'hair', label: '撩发', source: 'gallery', group: 'full-sexy-standing', clip: 'lift', end: 0,
    line: '头发又挡眼了。等我弄一下。' },
  { id: 'glance', label: '回眸', source: 'gallery', group: 'full-sexy-standing', clip: 'turn', end: 3,
    line: '嗯？刚才在看窗外。你说。' },
  { id: 'stretch', label: '伸展', source: 'gallery', group: 'full-sexy-standing', clip: 'lift', end: 3,
    line: '肩膀绷了一整天。伸一伸舒服多了。' },
  { id: 'stance', label: '扶腰', source: 'gallery', group: 'full-sexy-standing', clip: 'turn', end: 0,
    line: '别急着走。窗边那个位子还空着。' },
];
const costumes = [
  { id: 'navy', label: '深蓝缎面', source: 'gallery', group: 'lingerie' },
  { id: 'ivory', label: '象牙白蕾丝', source: 'gallery', group: 'lingerie' },
];
const clipTiming = { lift: [145, 94, 103, 230], turn: [135, 102, 83, 230] };
const sequence = ['hair', 'stretch', 'stance', 'glance'];
const frameIndices = [0, 1, 2, 3];

const actor = document.querySelector('#actor');
const speech = document.querySelector('#speech');
const stage = document.querySelector('#stage');
const playAll = document.querySelector('#play-all');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
const images = new Map();
const buttons = [];
let recipe = { pose: poses[3], costume: costumes[0] };
let visible = null;
let frameTimer = 0;
let sequenceTimer = 0;

function imageKey(costume, clip, number) {
  return `${costume.id}-${clip}-${number}`;
}

function showFrame(value, number) {
  const { clip } = value.pose;
  actor.src = images.get(imageKey(value.costume, clip, number)).src;
  actor.dataset.clip = clip;
  actor.dataset.frame = String(number);
  visible = { clip, number };
}

function addChoices(container, slot, items) {
  for (const item of items) {
    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = item.label;
    button.dataset.slot = slot;
    button.dataset.value = item.id;
    button.setAttribute('aria-pressed', 'false');
    button.addEventListener('click', () => select({ ...recipe, [slot]: item }));
    container.append(button);
    buttons.push(button);
  }
}

function updateControls() {
  for (const button of buttons) {
    button.setAttribute('aria-pressed', String(recipe[button.dataset.slot].id === button.dataset.value));
  }
  actor.dataset.pose = recipe.pose.id;
  actor.dataset.costume = recipe.costume.id;
  speech.textContent = recipe.pose.line;
}

function framesBetween(start, end) {
  if (start <= end) return frameIndices.slice(start, end + 1);
  return frameIndices.slice(end, start + 1).reverse();
}

function play({ replay = false, cut = false } = {}) {
  clearTimeout(frameTimer);
  const current = recipe;
  const { clip, end } = current.pose;
  if (reducedMotion.matches || !visible || cut) {
    showFrame(current, end);
    actor.dataset.playing = 'false';
    return;
  }

  const start = visible.clip === clip ? visible.number : 3 - end;
  let path = framesBetween(start, end);
  if (replay && start === end) {
    const turnAround = framesBetween(end, 3 - end);
    path = [...turnAround, ...turnAround.slice(0, -1).reverse()];
  }

  function advance(index) {
    const number = path[index];
    showFrame(current, number);
    const playing = index < path.length - 1;
    actor.dataset.playing = String(playing);
    if (playing) frameTimer = setTimeout(() => advance(index + 1), clipTiming[clip][number]);
  }

  advance(0);
}

function stopSequence() {
  clearTimeout(sequenceTimer);
  sequenceTimer = 0;
  playAll.setAttribute('aria-pressed', 'false');
  playAll.textContent = '连播四个';
}

function select(next) {
  stopSequence();
  recipe = next;
  updateControls();
  play();
}

function startSequence() {
  playAll.setAttribute('aria-pressed', 'true');
  playAll.textContent = '停止连播';
  let position = 0;
  function advance() {
    if (position === sequence.length) {
      stopSequence();
      return;
    }
    const poseId = sequence[position++];
    const pose = poses.find(item => item.id === poseId);
    recipe = { ...recipe, pose };
    updateControls();
    play({ cut: pose.end === 0 });
    sequenceTimer = setTimeout(advance, pose.end === 0 ? 570 : 1100);
  }
  advance();
}

async function prepare() {
  addChoices(document.querySelector('#moves'), 'pose', poses);
  addChoices(document.querySelector('#costumes'), 'costume', costumes);

  const keys = costumes.flatMap(costume => Object.keys(clipTiming).flatMap(clip =>
    frameIndices.map(number => imageKey(costume, clip, number))
  ));
  await Promise.all(keys.map(async key => {
    const image = new Image();
    image.src = `frames/${key}.webp`;
    await image.decode();
    images.set(key, image);
  }));

  stage.addEventListener('click', () => { stopSequence(); play({ replay: true }); });
  playAll.addEventListener('click', () => { if (sequenceTimer) stopSequence(); else startSequence(); });
  for (const button of document.querySelectorAll('[data-random]')) {
    button.addEventListener('click', () => {
      const slot = button.dataset.random;
      let next = recipe;
      if (slot === 'pose' || slot === 'both') next = randomSlot(next, 'pose', 'similar', poses) ?? next;
      if (slot === 'costume' || slot === 'both') next = randomSlot(next, 'costume', 'similar', costumes) ?? next;
      select(next);
    });
  }
  for (const control of document.querySelectorAll('fieldset, #stage')) control.disabled = false;
  updateControls();
  play();
}

prepare().catch(() => {
  speech.textContent = '动作素材加载失败，请检查预览文件是否完整。';
});
