import { clamp, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "Sea Lantern Island lighthouse",
  desc: "A headland lamp projects a narrow, gently sweeping beam out to sea.",
  tags: ["ambient", "light", "beam"],
  size: [116, 58],
  origin: [104, 41],
  duration: 2.5,
  loop: true,
  fps: 12,
  bg: "dark",
};

// One neutral light mask serves both signal colors. Export the sheet with
// white RGB and the rendered alpha channel for Godot's straight-alpha blend.
export function draw(painter, time) {
  const cycle = time * TAU / meta.duration;
  const heading = -0.20 + 0.077 * Math.sin(cycle);
  const breath = 0.89 + 0.11 * Math.cos(cycle);
  painter.each(-101, -40, 1, 5, (x, y, sx, sy) => {
    const distance = -x;
    if (distance < 0 || distance >= 100) return;

    const offset = y - distance * heading;
    const halfWidth = 2 + distance * 0.116;
    const outside = Math.abs(offset) / halfWidth;
    if (outside >= 1) return;

    const air = outside < 0.72 ? 0.17 : 0.07;
    const inner = outside < 0.42 ? 0.12 : 0;
    const filament = Math.abs(offset + 0.5 + distance * 0.018) <= 1.2 ? 0.15 : 0;
    const falloff = 1 - clamp((distance - 23) / 77);
    const alpha = (air + inner + filament) * falloff * breath;
    painter.blendPx(sx, sy, WHITE, Math.round(alpha * 40) / 40);
  });

  painter.disc(0, 0, 11, WHITE, (r) => r < 0.35 ? 0.26 : r < 0.67 ? 0.13 : 0.045);
}
