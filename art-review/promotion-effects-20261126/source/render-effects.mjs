/** Original promotion FX, drawn at the game's logical 1x scale through PixelFX. */
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { resolve, join } from "node:path";
import { pathToFileURL } from "node:url";

const [library, oldConfig, destination] = process.argv.slice(2);
const { renderFrames } = await import(pathToFileURL(resolve(library, "tools/lib/fxlib.mjs")));
const { encodePNG } = await import(pathToFileURL(resolve(library, "tools/lib/png.mjs")));
const { hex, clamp, lerp, smooth, Rng, sparkle, TAU } = await import(
  pathToFileURL(resolve(library, "src/core/index.js"))
);
const previous = JSON.parse(readFileSync(oldConfig, "utf8"));
const config = { jobs: {} };
const metal = "#9fafc2", silver = "#bad8ef", bronze = "#dfc18e";
const wind = "#d2e2db", violet = "#bca8df", mint = "#9fddbf", sunlight = "#f1d394";
const paper = "#fcf4e3";
const reveal = 1.04;
const duration = 2.9;
const fps = 24;
const seed = 261126;
const size = [160, 112];
const pivot = [80, 96];

// The points are measured from the feet of the actual 110 × 80 portrait slot.
// Moving glints follow a weapon edge in the *revealed* portrait, with no attack target.
const jobs = [
  ["1", "cavalry", "马蹄扬尘，枪尖掠过一束钢光", metal, "hooves", [[-28,-17, -37,-8, 0.18]]],
  ["2", "heavy-infantry", "重踏落地，肩甲与枪刃依次反光", silver, "heavy", [[24,-59, 28,-54, 0.04], [-34,-40, -47,-40, 0.35]]],
  ["4", "knight", "停马踏尘，骑枪斜刃泛起银光", silver, "hooves", [[-24,-24, -41,-11, 0.20]]],
  ["5", "falcon-knight", "翅下气流抬升，几片羽毛随风落下", wind, "wings", []],
  ["6", "soldier", "立稳步伐，钢枪枪头闪亮", metal, "steps", [[-38,-38, -50,-38, 0.20]]],
  ["7", "gold-knight", "钉蹄落地，金盔和盾边先后反光", bronze, "hooves", [[6,-60, 11,-57, 0.17], [23,-40, 25,-31, 0.40]]],
  ["8", "mercenary", "落步扬起薄尘，朴素的剑刃出现短亮边", metal, "steps", [[-12,-29, -28,-12, 0.25]]],
  ["9", "swordsman", "银光从剑格滑向剑尖，盾缘闪光", silver, "steps", [[-6,-35, -28,-12, 0.22], [29,-47, 29,-40, 0.55]]],
  ["10", "swordmaster", "肩上剑锋亮起之后静止收光", "#d3c5ba", "steps", [[5,-62, 15,-76, 0.16]]],
  ["11", "spellblade", "剑刃凝成淡紫锋光，符文在身后消隐", violet, "sword-rune", [[-13,-29, -35,-10, 0.29]]],
  ["12", "archer", "弓臂掠过细亮边，落步收势", "#d6cc9e", "steps", [[-19,-57, -15,-72, 0.17]]],
  ["13", "sniper", "弓的上下两端闪过细光，聚焦于持弓处", "#b0ccbe", "steps", [[18,-31, 20,-48, 0.17], [17,-25, 13,-14, 0.44]]],
  ["15", "mage", "墨紫符环摊开，符文随咏式亮起", violet, "rune", []],
  ["17", "saint", "青白疗愈光带向上舒展，光点如花瓣散去", mint, "healing", []],
  ["19", "sage", "双重术式与杖端同调，由外向内收束", "#cabbeb", "double-rune", [[33,-71, 31,-65, 0.27]]],
  ["20", "bow-knight", "马蹄尘向后退散，骑弓弓臂带出亮边", "#c6d6af", "hooves", [[-15,-45, -21,-63, 0.29]]],
  ["22", "bastion", "铁靴踏实，枪刃与塔盾轮流泛起冷光", silver, "heavy", [[-33,-13, -45,-7, 0.10], [32,-51, 31,-29, 0.29]]],
  ["dawn_warrior", "dawn-warrior", "身后曙光展开，与剑锋的一点暖光呼应", sunlight, "dawn", [[-12,-25, -37,-8, 0.24]]],
  ["light_guide", "light-weaver", "从身后引来一缕柔光，沿剑刃引向前方", "#d1e1fa", "guide", [[-15,-25, -36,-7, 0.19]]],
];

function progress(t, start, length) {
  return (t - start) / length;
}

function riseFall(u) {
  return smooth(0, 0.2, u) * (1 - smooth(0.36, 1, u));
}

function reflection(p, t, axis, color) {
  const [x0, y0, x1, y1, start] = axis;
  const u = progress(t, reveal + start, 0.47);
  if (u <= 0 || u >= 1) return;
  const k = riseFall(u);
  const x = lerp(x0, x1, u), y = lerp(y0, y1, u);
  const tail = Math.max(0, u - 0.26);
  p.line(lerp(x0, x1, tail), lerp(y0, y1, tail), x, y, color, k * 0.92);
  p.glow(x, y, 6, color, k * 0.20);
  sparkle(p, x, y, 3 + k * 3, hex("#faf6eb"), color, k);
}

function ground(puffs, p, t, mode) {
  const color = hex(mode === "heavy" ? "#9fa4a7" : "#b4a488");
  const began = mode === "hooves" ? 1.36 : mode === "heavy" ? 1.08 : 1.14;
  for (const grain of puffs) {
    const u = progress(t, began + grain.delay, 0.65);
    if (u <= 0 || u >= 1) continue;
    const travel = 1 - (1 - u) ** 2;
    const x = grain.x + grain.vx * travel;
    const y = grain.y - Math.sin(Math.PI * travel) * grain.height;
    const k = (1-u)**2;
    p.disc(x, y, grain.radius + u * 2.4, color, k * 0.38);
    if (k > 0.45) p.dot(x, y - 1, color, 0.64 * k);
  }
}

function stroke(p, points, color, alpha) {
  const drawn = new Set();
  for (let i = 1; i < points.length; i++) {
    const [x0, y0] = points[i - 1], [x1, y1] = points[i];
    const steps = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
    for (let n = 0; n <= steps; n++) {
      const x = Math.round(lerp(x0, x1, n / steps));
      const y = Math.round(lerp(y0, y1, n / steps));
      const key = x + y * 256;
      if (drawn.has(key)) continue;
      drawn.add(key);
      p.blend(x, y, color, alpha);
    }
  }
}

function ellipse(p, rx, ry, y, from, to, color, alpha, phase = 0) {
  const points = [];
  for (let i = 0; i <= 48; i++) {
    const a = lerp(from, to, i / 48) + phase;
    points.push([rx * Math.cos(a), y + ry * Math.sin(a)]);
  }
  stroke(p, points, color, alpha);
}

function rune(p, t, color, mode, front) {
  const u = progress(t, 0.46, 2.0);
  if (u <= 0 || u >= 1) return;
  const alpha = riseFall(u);
  const y = mode === "sword-rune" ? -12 : -3;
  const spread = mode === "double-rune" ? 43 : mode === "sword-rune" ? 34 : 40;
  const radius = spread * lerp(0.55, 1, smooth(0, 0.45, u));
  const edge = front ? 0 : Math.PI;
  ellipse(p, radius, 9, y, edge, edge + Math.PI, color, alpha * (front ? 0.54 : 0.74));
  if (mode === "double-rune") {
    ellipse(p, radius * 0.79, 6, y - 1, edge, edge + Math.PI, color, alpha * 0.48);
  }
  for (let i = 0; i < 9; i++) {
    const a = i / 9 * TAU + u * 0.9;
    if ((Math.sin(a) >= 0) !== front) continue;
    const x = radius * Math.cos(a) * 0.91, b = y + 16 * Math.sin(a) - 8;
    const k = alpha * (0.62 + 0.38 * Math.cos(i * 3 + u * TAU));
    p.polyline([[x - 2, b], [x, b - 3], [x + 2, b], [x, b + 2]], color, k);
    if (mode === "double-rune") p.dot(x, b - 4, hex(paper), k);
  }
}

function feathers(seeds, p, t, color) {
  const u = progress(t, 0.82, 1.55);
  if (u <= 0 || u >= 1) return;
  for (let lane = 0; lane < 3; lane++) {
    const drift = clamp(u * 1.35 - lane * 0.16);
    const edge = -25 + 101 * drift;
    const y = -12 - lane * 8 - drift * 14;
    const path = [];
    for (let x = edge - 42; x <= edge && x < 65; x += 2) {
      path.push([x, y + Math.cos(x * 0.075) * (3 + lane)]);
    }
    stroke(p, path, color, riseFall(u) * (0.4 + lane * 0.1));
  }
  for (const feather of seeds) {
    const v = progress(t, 1.04 + feather.delay, 1.18);
    if (v <= 0 || v >= 1) continue;
    const x = feather.x + 17 * v + Math.sin(v * 7 + feather.delay * 8) * 6;
    const y = -38 + feather.y * 3 - 15 * Math.sin(v * Math.PI) + v * 15;
    const a = riseFall(v);
    const s = Math.sin(v * 8 + feather.x) > 0 ? 1 : -1;
    p.poly([[x-3,y+s*2],[x-1,y-s*2],[x+4,y-s*3],[x+2,y+s]], color, a * 0.87);
    p.line(x-3, y+s*2, x+2, y-s, hex(paper), a * 0.6);
  }
}

function light(puffs, p, t, color, mode, front) {
  const u = progress(t, 0.68, 1.95);
  if (u <= 0 || u >= 1) return;
  const k = riseFall(u);
  if (mode === "dawn" && !front) {
    const horizon = -10;
    for (let i = -2; i <= 2; i++) {
      const x = i * 12;
      const spread = 1 + smooth(0, 0.45, u) * 0.7;
      const tip = [x + i * 12 * spread, -74 + i*i*6];
      p.glowLine(x, horizon, tip[0], tip[1], 6, color, k * 0.055);
      stroke(p, [[x,horizon], tip], color, k * (0.36 - 0.045 * Math.abs(i)));
    }
    ellipse(p, 41, 6, horizon, Math.PI * 1.12, Math.PI * 1.88, color, k * 0.79);
    p.glow(1, -19, 23, color, k * 0.19);
  }
  if (mode !== "dawn") {
    const path = [];
    // The luminous band is a backdrop. Break it in front and keep the actor legible.
    for (let i = 0; i <= 36; i++) {
      const f = i / 36;
      const a = f * TAU - u * 4;
      const x = (mode === "guide" ? 45 : 32) * Math.cos(a);
      const y = -6 - 57 * f + Math.sin(a) * 5;
      if ((x >= 17 || x <= -19) === front) path.push([x,y]);
      else if (path.length > 1) {
        stroke(p, path, color, k * (front ? 0.66 : 0.46));
        path.length = 0;
      } else {
        path.length = 0;
      }
    }
    stroke(p, path, color, k * 0.66);
  }
  for (const [i, mote] of puffs.entries()) {
    if ((i % 2 === 0) !== front) continue;
    const v = progress(t, 0.95 + mote.delay, 1.32);
    if (v <= 0 || v >= 1) continue;
    const x = mote.x * 1.75 + Math.sin(v * 4 + i) * 4;
    const y = -9 - v * 55 - mote.height;
    const opacity = riseFall(v) * (mode === "dawn" ? 0.56 : 0.83);
    p.dot(x, y, color, opacity);
    if (i % 3 === 0) sparkle(p, x, y, 3, hex(paper), color, opacity);
  }
}

function effectFor(job, front, number) {
  const [, slug, , tone, mode, axes] = job;
  const rng = new Rng(seed + number * 509);
  const puffs = Array.from({ length: mode === "heavy" ? 18 : 12 }, (_, i) => {
    const dir = i % 2 === 0 ? -1 : 1;
    const x = dir * rng.range(7, mode === "hooves" ? 32 : 24);
    return {
      x, y: rng.range(-4, 2),
      delay: rng.range(0, 0.24), radius: rng.range(1.5, mode === "heavy" ? 3.8 : 2.7),
      vx: dir * rng.range(9, 24) - (mode === "hooves" ? 9 : 0),
      height: rng.range(2.5, 11),
    };
  });
  const color = hex(tone);
  const meta = { name: slug, size, origin: pivot, fps, duration, loop: false, bg: "none", options: {} };
  return {
    id: "promotion/" + slug, meta,
    mod: { meta, draw(p, t) {
      if (t >= duration) return;
      switch (mode) {
        case "heavy": case "hooves": case "steps":
          if (!front) ground(puffs, p, t, mode);
          break;
        case "wings":
          if (!front) feathers(puffs.slice(0, 8), p, t, color);
          break;
        case "rune": case "double-rune": case "sword-rune":
          rune(p, t, color, mode, front);
          break;
        case "dawn": case "guide": case "healing":
          light(puffs, p, t, color, mode, front);
          break;
      }
      if (front) for (const axis of axes) reflection(p, t, axis, color);
    }},
  };
}

function atlas(frames) {
  const { w, h, n } = frames;
  let left = w, right = 0, top = h, bottom = 0;
  let final = -1;
  for (const [i, {clear}] of frames.frames.entries()) {
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      if (clear[(y * w + x) * 4 + 3] === 0) continue;
      left = Math.min(left, x); right = Math.max(right, x + 1);
      top = Math.min(top, y); bottom = Math.max(bottom, y + 1);
      final = i;
    }
  }
  if (final === -1) return null;
  if (left === 0 || right === w || top === 0 || bottom === h || final >= n-1) {
    throw new Error("Effect extends past its canvas or timeline");
  }
  const width = right - left, height = bottom - top;
  const columns = 8, rows = Math.ceil((final + 1) / columns);
  const pixels = new Uint8ClampedArray(width * height * columns * rows * 4);
  for (let i = 0; i <= final; i++) {
    const dx = (i % columns) * width, dy = Math.floor(i / columns) * height;
    const { clear } = frames.frames[i];
    for (let y = 0; y < height; y++) {
      const from = ((top + y) * w + left) * 4;
      pixels.set(clear.subarray(from, from + width * 4), ((dy + y) * width * columns + dx) * 4);
    }
  }
  return {
    png: encodePNG(width * columns, height * rows, pixels),
    data: { size: [width,height], pivot: [pivot[0]-left,pivot[1]-top], fps, columns, frames: final+1 },
  };
}

mkdirSync(destination, { recursive: true });
for (const [n, job] of jobs.entries()) {
  const [key, slug, motif, tone] = job;
  const layers = {};
  for (const layer of ["back","front"]) {
    const fx = effectFor(job, layer === "front", n);
    const packed = atlas(renderFrames(fx, { bg: "none", actor: false }));
    if (packed === null) continue;
    const path = slug + "-" + layer + ".png";
    writeFileSync(join(destination,path), packed.png);
    layers[layer] = { path, ...packed.data };
  }
  config.jobs[key] = { motion: previous.jobs[key].motion, color: tone.slice(1), cue: previous.jobs[key].cue, motif, layers };
}
writeFileSync(join(destination, "ceremony.json"), JSON.stringify(config, null, 2) + "\n");
