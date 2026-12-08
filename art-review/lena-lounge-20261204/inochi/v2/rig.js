"use strict";

(() => {
  const model = globalThis.lenaModel;
  const parts = [
    ...model.parts.filter(part => part.expression !== 1).map(part => ({...part, src: `../${part.src}`})),
    globalThis.lenaBlink,
  ];
  const clamp = (v, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, v));
  const soft = (a, b, x) => {
    const v = clamp((x - a) / (b - a));
    return v * v * (3 - 2 * v);
  };
  const oval = (x, y, cx, cy, rx, ry, inner = 0) =>
    1 - soft(inner, 1, Math.hypot((x - cx) / rx, (y - cy) / ry));

  const channels = ["yaw", "pitch", "gazeX", "gazeY", "blink", "smile", "hair", "breath"];
  const eyes = [
    { x: 471, y: 358, close: 367, slope: 0.12, dx: 8, rx: 53, ry: 34 },
    { x: 608, y: 379, close: 385, slope: -0.12, dx: 6, rx: 39, ry: 31 },
  ];

  function movement(x, y, closedLids) {
    const head = 1 - soft(454, 669, y);
    const face = oval(x, y, 495, 383, 218, 202, .18);
    const nose = oval(x, y, 551, 427, 86, 104, .08);
    const temples = oval(x, y, 469, 295, 308, 304, .18);
    const roll = 0.073;
    const yaw = [head * (14 + 27 * face + 12 * nose + (535 - y) * roll),
                 head * ((x - 489) * roll * .78 - 3.8 * nose)];
    const pitch = [head * 1.8 * nose, head * (8 + 11 * face + 6 * nose)];

    let gazeX = 0;
    let gazeY = 0;
    let lid = 0;
    let squint = 0;
    for (const eye of eyes) {
      const gaze = oval(x, y, eye.x, eye.y, eye.rx * .76, eye.ry * .61, .23);
      const blink = oval(x, y, eye.x, eye.y, eye.rx * 1.31, eye.ry * 1.52, .49);
      const line = eye.close + (x - eye.x) * eye.slope;
      gazeX += gaze * eye.dx;
      gazeY += gaze * 3.4;
      lid += (line - y) * blink * .55;
      squint += (line - y) * blink * .11;
    }
    if (closedLids) {
      gazeX = 0;
      gazeY = 0;
      lid = 0;
      squint = 0;
    }

    const nearCorner = oval(x, y, 484, 469, 44, 33, .22);
    const farCorner = oval(x, y, 567, 484, 40, 36, .20);
    const lowerLip = oval(x, y, 530, 492, 53, 25, .11);
    const smile = [-6 * nearCorner + 6 * farCorner,
      -11 * nearCorner - 12 * farCorner - 3 * lowerLip + squint];
    // Fringe and the side locks lag behind the face while the neck remains anchored.
    const fringe = 1 - soft(266, 392, y);
    const sideLocks = soft(112, 234, Math.abs(x - 477)) * soft(201, 343, y) * (1 - soft(485, 587, y));
    const hair = [9 * (temples * fringe + .66 * sideLocks),
                  3.2 * (temples * fringe + sideLocks) * clamp((x - 477) / 205, -1, 1)];
    const chest = oval(x, y, 460, 782, 375, 389, .12);
    const breath = [(x - 459) * .013 * chest, -3.2 * head - 7 * chest];
    return [yaw, pitch, [gazeX, 0], [0, gazeY], [0, lid], smile, hair, breath];
  }

  // Use the same vertex lines for the base and expression layers, including each texture edge.
  function axis(length, fineStart, fineEnd, edges) {
    const knots = new Set([0, length, ...edges]);
    for (let i = 18; i < length; i += 26) knots.add(i);
    for (let i = fineStart; i <= fineEnd; i += 8) knots.add(i);
    return [...knots].sort((a, b) => a - b);
  }

  const xKnots = axis(model.width, 392, 672, parts.flatMap(p => [p.x, p.x + p.width]));
  const yKnots = axis(model.height, 292, 536, parts.flatMap(p => [p.y, p.y + p.height]));

  function makeMesh(part) {
    const {x, y, width, height, kind} = part;
    const columns = xKnots.filter(value => value >= x && value <= x + width);
    const rows = yKnots.filter(value => value >= y && value <= y + height);
    const coordinates = [];
    const uvs = [];
    const weights = channels.map(() => []);
    const indices = [];
    for (const py of rows) {
      for (const px of columns) {
        coordinates.push(px, py);
        uvs.push((px - x) / width, (py - y) / height);
        movement(px, py, kind === "closed").forEach((pair, i) => weights[i].push(...pair));
      }
    }
    for (let row = 1; row < rows.length; row++) {
      for (let col = 1; col < columns.length; col++) {
        const a = (row - 1) * columns.length + col - 1;
        const b = a + columns.length;
        indices.push(a, a + 1, b, a + 1, b + 1, b);
      }
    }
    return {coordinates, uvs, weights, indices};
  }

  globalThis.lenaRig = {parts, channels, makeMesh, clamp, soft, blinkCover: v => soft(.64, .93, v)};
})();
