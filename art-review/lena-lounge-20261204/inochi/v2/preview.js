"use strict";

const {width, height, thumb, expressions} = window.lenaModel;
const {parts, channels, makeMesh, clamp, soft, blinkCover} = window.lenaRig;
const actor = document.querySelector("#actor");
const stage = actor.closest(".stage");
const expression = document.querySelector("#expression");
const line = document.querySelector("#line");
const reset = document.querySelector("#reset");
const choices = document.querySelector("#choices");
const turnButton = document.querySelector("#turn");
const blinkButton = document.querySelector("#blink");
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
const buttons = [];
const pose = Object.fromEntries(channels.map(channel => [channel, 0]));
const margin = 48;
let active = 0;
let aimX = 0;
let aimY = 0;
let drag = null;
let laggingHead = 0;
let frameTime = 0;
let expressionStart = 0;
let smileFrom = 0;
let blinkStart = -Infinity;
let nextBlink = Infinity;
let turnStart = -Infinity;
let painter;

actor.width = width + margin * 2;
actor.height = height + margin;

function createPainter(images) {
  const gl = actor.getContext("webgl2", {alpha: true, antialias: true, premultipliedAlpha: true});
  if (!gl) throw new Error("WebGL 2 unavailable");
  const program = gl.createProgram();
  function attach(type, source) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
    gl.attachShader(program, shader);
    gl.deleteShader(shader);
  }
  attach(gl.VERTEX_SHADER, `#version 300 es
    layout(location=0) in vec2 pixel;
    layout(location=1) in vec2 uv;
    uniform vec2 size;
    out vec2 texcoord;
    void main() {
      texcoord = uv;
      gl_Position = vec4(pixel / size * vec2(2., -2.) + vec2(-1., 1.), 0., 1.);
    }
  `);
  attach(gl.FRAGMENT_SHADER, `#version 300 es
    precision mediump float;
    uniform sampler2D artwork;
    uniform float opacity;
    in vec2 texcoord;
    out vec4 color;
    void main() { color = opacity * texture(artwork, texcoord); }
  `);
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
  gl.useProgram(program);
  gl.uniform2f(gl.getUniformLocation(program, "size"), actor.width, actor.height);
  const opacity = gl.getUniformLocation(program, "opacity");
  gl.enable(gl.BLEND);
  gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);

  const layers = parts.map((part, i) => {
    const {coordinates, indices, uvs, weights} = makeMesh(part);
    const vertices = new Float32Array(coordinates.length);
    const positions = new Float32Array(coordinates.map(value => value + margin));
    const vertexArray = gl.createVertexArray();
    gl.bindVertexArray(vertexArray);
    const vertexBuffer = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, vertexBuffer);
    gl.bufferData(gl.ARRAY_BUFFER, vertices.byteLength, gl.DYNAMIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(uvs), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(1);
    gl.vertexAttribPointer(1, 2, gl.FLOAT, false, 0, 0);
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(indices), gl.STATIC_DRAW);
    const texture = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, texture);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, images[i]);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    return {part, positions, weights, indices, vertices, vertexArray, vertexBuffer, texture};
  });

  return (current, selected) => {
    gl.clear(gl.COLOR_BUFFER_BIT);
    const values = channels.map(name => current[name]);
    for (const layer of layers) {
      const {part, positions, weights, indices, vertices, vertexArray, vertexBuffer, texture} = layer;
      const alpha = part.kind === "closed" ? blinkCover(current.blink) : 1;
      if (alpha < .002 || (part.expression && part.expression !== selected)) continue;
      vertices.set(positions);
      for (let channel = 0; channel < channels.length; channel++) {
        const amount = values[channel];
        if (Math.abs(amount) < .0001) continue;
        const offsets = weights[channel];
        for (let i = 0; i < vertices.length; i++) vertices[i] += amount * offsets[i];
      }
      gl.bindVertexArray(vertexArray);
      gl.bindBuffer(gl.ARRAY_BUFFER, vertexBuffer);
      gl.bufferSubData(gl.ARRAY_BUFFER, 0, vertices);
      gl.bindTexture(gl.TEXTURE_2D, texture);
      gl.uniform1f(opacity, alpha);
      gl.drawElements(gl.TRIANGLES, indices.length, gl.UNSIGNED_SHORT, 0);
    }
  };
}

function smileAt(now) {
  return smileFrom + ((active === 1 ? 1 : 0) - smileFrom) * soft(0, 570, now - expressionStart);
}

function select(index, now = performance.now()) {
  smileFrom = smileAt(now);
  expressionStart = now;
  active = index;
  expression.textContent = expressions[index][1];
  line.textContent = expressions[index][2];
  reset.setAttribute("aria-pressed", String(index === 0));
  buttons.forEach((button, slot) => button.setAttribute("aria-pressed", String(slot + 1 === index)));
}

function blinkAt(elapsed) {
  return soft(0, 93, elapsed) * (1 - soft(121, 255, elapsed));
}

function turnAt(elapsed) {
  const left = -0.94 * soft(80, 690, elapsed);
  const right = 1.88 * soft(1070, 1910, elapsed);
  return (left + right) * (1 - soft(2210, 2900, elapsed));
}

function render(now) {
  const dt = clamp((now - (frameTime || now)) / 1000, 0, .07);
  frameTime = now;
  const ease = (value, target, seconds) => target + (value - target) * Math.exp(-dt / seconds);
  const turn = now - turnStart;
  const x = turn < 3400 ? turnAt(turn) : aimX;
  const y = turn < 3400 ? .06 * Math.abs(x) : aimY;
  pose.gazeX = ease(pose.gazeX, x - .59 * pose.yaw, .049);
  pose.gazeY = ease(pose.gazeY, y - .53 * pose.pitch, .054);
  pose.yaw = ease(pose.yaw, x, .165);
  pose.pitch = ease(pose.pitch, y, .18);
  laggingHead = ease(laggingHead, pose.yaw, .29);
  pose.hair = clamp(2 * (laggingHead - pose.yaw), -1, 1);
  if (now >= nextBlink && !reducedMotion.matches) startBlink(now);
  pose.blink = blinkAt(now - blinkStart);
  pose.smile = smileAt(now);
  pose.breath = reducedMotion.matches ? 0 : .5 - .5 * Math.cos(now / 820);
  painter(pose, active);
  requestAnimationFrame(render);
}

function startBlink(now = performance.now()) {
  blinkStart = now;
  nextBlink = now + 3000 + 1600 * Math.random();
}

function drawChoices() {
  expressions.slice(1).forEach(([, title], slot) => {
    const tile = document.createElement("canvas");
    const button = document.createElement("button");
    const label = document.createElement("span");
    tile.width = 332;
    tile.height = Math.round(tile.width * thumb[3] / thumb[2]);
    tile.setAttribute("aria-hidden", "true");
    painter({...pose, smile: slot === 0 ? 1 : 0}, slot + 1);
    const [x, y, w, h] = thumb;
    tile.getContext("2d").drawImage(actor, x + margin, y + margin, w, h, 0, 0, tile.width, tile.height);
    label.textContent = title;
    button.type = "button";
    button.className = "choice";
    button.addEventListener("click", () => select(slot + 1));
    button.append(tile, label);
    choices.append(button);
    buttons.push(button);
  });
}

stage.addEventListener("pointerdown", event => {
  if (!painter || drag !== null || event.button !== 0) return;
  drag = {id: event.pointerId, x: event.clientX, y: event.clientY};
  turnStart = -Infinity;
  stage.setPointerCapture(event.pointerId);
});
stage.addEventListener("pointermove", event => {
  if (drag?.id !== event.pointerId) return;
  const bounds = stage.getBoundingClientRect();
  aimX = clamp((event.clientX - drag.x) / (bounds.width * .28), -1, 1);
  aimY = clamp((event.clientY - drag.y) / (bounds.height * .43), -.8, .8);
});
for (const name of ["pointerup", "pointercancel", "lostpointercapture"]) {
  stage.addEventListener(name, event => {
    if (drag?.id !== event.pointerId) return;
    drag = null;
    aimX = aimY = 0;
  });
}

reset.addEventListener("click", () => select(0));
blinkButton.addEventListener("click", () => startBlink());
turnButton.addEventListener("click", () => { turnStart = performance.now(); });

function loadArtwork() {
  if (location.protocol !== "file:") return Promise.resolve(null);
  return new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = "texture-data.js";
    script.onload = () => resolve(window.lenaTextures);
    script.onerror = reject;
    document.head.append(script);
  });
}

loadArtwork().then(textures => Promise.all(parts.map(({src}) => {
  const image = new Image();
  image.src = textures?.[src] ?? src;
  return image.decode().then(() => image);
}))).then(images => {
  painter = createPainter(images);
  drawChoices();
  select(0);
  reset.disabled = turnButton.disabled = blinkButton.disabled = false;
  nextBlink = performance.now() + 2800;
  requestAnimationFrame(render);
}).catch(error => {
  console.error(error);
  line.textContent = "新版需要支持 WebGL 2 的浏览器。可以从上方打开上一版。";
});
