"use strict";

const { width, height, parts, expressions, knots, thumb } = window.lenaModel;
const actor = document.getElementById("actor");
const stage = actor.closest(".stage");
const expression = document.getElementById("expression");
const line = document.getElementById("line");
const reset = document.getElementById("reset");
const choices = document.getElementById("choices");
const context = actor.getContext("2d");
const swayCanvas = document.createElement("canvas");
const swayContext = swayCanvas.getContext("2d");
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
const titles = [];
const sprites = [];
let active = 0;
let sway = 0;
let target = 0;

actor.width = swayCanvas.width = width;
actor.height = swayCanvas.height = height;

function compose(index, images) {
  const image = document.createElement("canvas");
  image.width = width;
  image.height = height;
  const ctx = image.getContext("2d");
  parts.forEach((part, slot) => {
    if (part.expression === 0 || part.expression === index) {
      ctx.drawImage(images[slot], part.x, part.y);
    }
  });
  return image;
}

function select(index) {
  active = index;
  expression.textContent = expressions[index][1];
  line.textContent = expressions[index][2];
  reset.setAttribute("aria-pressed", String(index === 0));
  titles.forEach((button, slot) => button.setAttribute("aria-pressed", String(slot + 1 === index)));
}

function drawSway(portrait) {
  swayContext.resetTransform();
  swayContext.clearRect(0, 0, width, height);
  for (let i = 1; i < knots.length; i++) {
    const [top, start] = knots[i - 1];
    const [bottom, end] = knots[i];
    const bandHeight = bottom - top;
    const slope = sway * (end - start) / bandHeight;
    const offset = sway * start - slope * top;
    swayContext.setTransform(1, 0, slope, 1, offset, 0);
    swayContext.drawImage(portrait, 0, top, width, bandHeight, 0, top, width, bandHeight);
  }
  return swayCanvas;
}

function render(time) {
  const motion = !reducedMotion.matches;
  sway += (target - sway) * 0.11;
  const breath = motion ? 1.35 * (1 - Math.cos(time / 760)) : 0;
  const portrait = sprites[active];
  const frame = motion && Math.abs(sway) > 0.005 ? drawSway(portrait) : portrait;
  // Move the assembled portrait as one image so subpixel breathing cannot open horizontal seams.
  context.clearRect(0, 0, width, height);
  context.drawImage(frame, 0, -breath);
  requestAnimationFrame(render);
}

function loadImage({ src }) {
  const image = new Image();
  image.src = src;
  return image.decode().then(() => image);
}

function installChoices() {
  expressions.slice(1).forEach(([, title], slot) => {
    const button = document.createElement("button");
    const tile = document.createElement("canvas");
    const label = document.createElement("span");
    button.type = "button";
    button.className = "choice";
    label.textContent = title;
    tile.width = 332;
    tile.height = Math.round(tile.width * thumb[3] / thumb[2]);
    tile.setAttribute("aria-hidden", "true");
    tile.getContext("2d").drawImage(sprites[slot + 1], ...thumb, 0, 0, tile.width, tile.height);
    button.append(tile, label);
    button.addEventListener("click", () => select(slot + 1));
    choices.append(button);
    titles.push(button);
  });
}

function setTarget(event) {
  if (event.pointerType === "touch" && event.type === "pointermove" && !stage.hasPointerCapture(event.pointerId)) return;
  const bounds = stage.getBoundingClientRect();
  target = Math.max(-1, Math.min(1, (event.clientX - bounds.left) * 2 / bounds.width - 1));
}

stage.addEventListener("pointermove", setTarget);
stage.addEventListener("pointerdown", event => {
  if (event.pointerType === "touch") stage.setPointerCapture(event.pointerId);
  setTarget(event);
});
for (const event of ["pointerleave", "pointerup", "pointercancel", "lostpointercapture"]) {
  stage.addEventListener(event, () => { target = 0; });
}

reset.addEventListener("click", () => select(0));
Promise.all(parts.map(loadImage)).then(images => {
  expressions.forEach((_, index) => sprites.push(compose(index, images)));
  installChoices();
  reset.disabled = false;
  select(0);
  requestAnimationFrame(render);
}).catch(() => {
  line.textContent = "立绘素材加载失败，请保留预览目录的完整文件。";
});
