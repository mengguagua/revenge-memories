import { burst, fit, smooth, TAU } from "../../core/index.js";

export const meta = {
  name: "Cave stone sigil",
  desc: "A compact violet floor seal charges and scatters stone sparks.",
  tags: ["spawn", "sigil", "map"],
  size: [40, 40],
  origin: [20, 30],
  duration: 1.125,
  loop: false,
  fps: 16,
  bg: "ground",
  options: { seed: 22, palette: ["#293144", "#45405e", "#75618d", "#a18ab2", "#d6bfd5", "#f3e4cf"] },
};

export function draw(p, time, options) {
  const color = fit(options.palette, 6);
  const trace = smooth(0, 0.34, time);
  const fade = 1 - smooth(0.69, 1.1, time);
  const pulse = smooth(0.37, 0.5, time) * (1 - smooth(0.54, 0.79, time));
  for (let index = 0; index < Math.floor(32 * trace); index++) {
    const a = index * TAU / 32, b = (index + 1) * TAU / 32;
    p.line(14 * Math.cos(a), 6 * Math.sin(a), 14 * Math.cos(b), 6 * Math.sin(b), color[pulse > 0.4 ? 5 : 3], fade);
    p.px(11 * Math.cos(a), 4 * Math.sin(a), color[2], fade);
  }

  const sealAlpha = smooth(0.18, 0.36, time) * fade;
  for (const side of [-1, 1]) {
    p.line(0, 1, side * 4, -3, color[4], sealAlpha);
    p.line(side * 4, -3, side * 9, -1, color[4], sealAlpha);
    p.line(side * 9, -1, side * 6, 2, color[3], sealAlpha);
    p.px(side * 16, 0, color[5], sealAlpha);
    p.px(side * 12, 5, color[4], sealAlpha);
  }
  p.line(0, 1, 0, -4, color[5], sealAlpha);
  p.glow(0, -2, 16, color[2], fade * (0.18 * trace + 0.45 * pulse));
  if (pulse > 0.05) {
    p.line(0, -4 - pulse * 18, 0, 1, color[4], pulse * 0.8);
    p.line(-2, -pulse * 12, -2, 0, color[2], pulse * 0.5);
    p.px(0, -6 - pulse * 18, color[5], pulse);
  }
  burst(10, options.seed, (rng) => {
    const age = time - rng.range(0.36, 0.59);
    const lifespan = rng.range(0.25, 0.5);
    if (age <= 0 || age >= lifespan) return;
    const angle = rng.range(0, TAU);
    const x = Math.cos(angle) * (5 + age * 17);
    const y = Math.sin(angle) * 4 - age * rng.range(16, 44);
    const alpha = 1 - age / lifespan;
    p.px(x, y, color[4], alpha);
    if (age < 0.15) p.px(x, y + 1, color[2], alpha);
  });
}
