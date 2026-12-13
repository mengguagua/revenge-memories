(() => {
  "use strict";
  const get = id => document.getElementById(id);
  const panel = get("turntable");
  const viewer = get("viewer");
  const subject = get("subject");
  const slider = get("angle");
  const auto = get("auto");
  const size = get("size");
  const modes = document.querySelectorAll("button[data-mode]");
  const costumes = document.querySelectorAll("button[data-costume]");
  const presets = document.querySelectorAll("button[data-frame]");
  const labels = { body: "全身", bust: "半身", head: "头部" };
  const alternate = { body: "head", bust: "body", head: "body" };
  const first = 69;
  const count = 72;
  const cache = new Map();

  let frame = first;
  let mode = "body";
  let costume = "home";
  let previous = false;
  let timer = 0;
  let request = 0;
  let zoom = 1;
  let pan = 0;
  let drag;

  const pressed = (button, selected) => button.setAttribute("aria-pressed", String(selected));
  const wrap = index => ((index % count) + count) % count;
  function path(type, index) {
    const folder = costume === "base" ? "base-" + type : type;
    const root = previous ? "views/previous/" : "views/";
    return root + folder + "/" + String(wrap(index)).padStart(3, "0") + ".webp";
  }

  function ready(url) {
    if (cache.has(url)) return cache.get(url);
    const image = new Image();
    image.src = url;
    const decoded = image.decode().then(() => image).catch(error => {
      cache.delete(url);
      throw error;
    });
    cache.set(url, decoded);
    if (cache.size > 20) cache.delete(cache.keys().next().value);
    return decoded;
  }

  function pause() {
    window.clearTimeout(timer);
    timer = 0;
    auto.textContent = "自动环视";
    pressed(auto, false);
  }

  function centerProfile() {
    // At high zoom, provide room in front of the nose as the head turns.
    const shift = mode === "head" ? Math.sin(frame * 2 * Math.PI / count) * (zoom - 1) * 13 : 0;
    subject.style.setProperty("--profile", shift.toFixed(3) + "%");
  }

  function scale(value, position = 0) {
    zoom = Math.max(1, Math.min(2, value));
    const maxPan = Math.max(0, (subject.offsetHeight * zoom - viewer.clientHeight) / 2);
    pan = Math.max(-maxPan, Math.min(maxPan, position));
    subject.style.setProperty("--zoom", zoom);
    subject.style.setProperty("--pan", pan + "px");
    centerProfile();
    viewer.classList.toggle("zoomed", zoom > 1);
    size.textContent = Math.round(zoom * 100) + "%";
    get("smaller").disabled = zoom === 1;
    get("larger").disabled = zoom === 2;
    get("hint").textContent = zoom === 1 ? "左右拖动旋转" : "左右旋转 · 上下移动";
  }

  function stepZoom(delta) {
    // Keep the jaw and throat visible together at 200%, retaining any manual vertical drag.
    const next = Math.max(1, Math.min(2, zoom + delta));
    const shift = mode === "head" ? (next - zoom) * subject.offsetHeight * .21 : 0;
    scale(next, pan - shift);
  }

  async function view(index, manual = true) {
    if (manual) pause();
    const ticket = ++request;
    frame = wrap(index);
    slider.value = frame;
    const extra = alternate[mode];
    const large = path(mode, frame);
    const small = path(extra, frame);
    try {
      await Promise.all([ready(large), ready(small)]);
    } catch {
      if (ticket !== request) return;
      pause();
      previous = get("compare").getAttribute("aria-pressed") === "true";
      get("notice").hidden = false;
      return;
    }
    if (ticket !== request) return;
    get("notice").hidden = true;
    panel.dataset.mode = mode;
    panel.dataset.costume = costume;
    centerProfile();
    const compare = get("compare");
    if (previous !== (compare.getAttribute("aria-pressed") === "true")) {
      pressed(compare, previous);
      compare.textContent = previous ? "返回新版" : "查看上版";
      get("view-status").textContent = previous ? "休息室 · 上版" : "休息室";
    }
    const degrees = frame * (360 / count);
    const outfit = costume === "base" ? "无衣素体" : "居家装";
    get("degrees").value = degrees + "°";
    slider.setAttribute("aria-valuetext", degrees + " 度");
    get("hero").src = large;
    get("hero").alt = "蕾娜" + outfit + "，" + labels[mode] + "，" + degrees + " 度";
    get("alternate").src = small;
    get("alternate").alt = outfit + "，同角度" + labels[extra];
    get("detail-label").textContent = extra === "head" ? "头部近景　↗" : "全身造型　↗";
    get("detail").setAttribute("aria-label", "放大查看" + labels[extra]);
    for (const button of modes) pressed(button, button.dataset.mode === mode);
    for (const button of costumes) pressed(button, button.dataset.costume === costume);
    for (const button of presets) pressed(button, Number(button.dataset.frame) === frame);
    for (const delta of [1, -1, 2]) {
      ready(path(mode, frame + delta)).catch(() => {});
      ready(path(extra, frame + delta)).catch(() => {});
    }
  }

  function selectMode(next) {
    mode = next;
    scale(1);
    view(frame);
  }

  function spin() {
    if (timer) {
      pause();
      return;
    }
    auto.textContent = "暂停环视";
    pressed(auto, true);
    async function tick() {
      const scheduled = timer;
      await view(frame + 1, false);
      if (timer === scheduled) timer = window.setTimeout(tick, 70);
    }
    timer = window.setTimeout(tick, 70);
  }

  for (const button of modes) button.addEventListener("click", () => selectMode(button.dataset.mode));
  for (const button of costumes) {
    button.addEventListener("click", () => {
      costume = button.dataset.costume;
      view(frame);
    });
  }
  for (const button of presets) {
    button.addEventListener("click", () => {
      const index = Number(button.dataset.frame);
      if (index === first) scale(1);
      view(index);
    });
  }
  get("detail").addEventListener("click", () => selectMode(alternate[mode]));
  get("compare").addEventListener("click", () => {
    previous = !previous;
    view(frame);
  });
  get("shade").addEventListener("click", event => {
    const dark = panel.dataset.theme === "day";
    panel.dataset.theme = dark ? "night" : "day";
    pressed(event.currentTarget, dark);
    event.currentTarget.textContent = dark ? "浅色底" : "深色底";
  });
  get("previous").addEventListener("click", () => view(frame - 1));
  get("next").addEventListener("click", () => view(frame + 1));
  slider.addEventListener("input", () => view(Number(slider.value)));
  auto.addEventListener("click", spin);
  size.addEventListener("click", () => scale(1));
  get("smaller").addEventListener("click", () => stepZoom(-.25));
  get("larger").addEventListener("click", () => stepZoom(.25));
  window.addEventListener("resize", () => scale(zoom, pan));
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) pause();
  });

  viewer.addEventListener("pointerdown", event => {
    if (event.button !== 0 || drag) return;
    pause();
    viewer.setPointerCapture(event.pointerId);
    drag = {
      id: event.pointerId, x: event.clientX, y: event.clientY,
      zoom, pan, frame, step: Math.max(6, viewer.clientWidth / 54),
    };
  });
  viewer.addEventListener("pointermove", event => {
    if (drag?.id !== event.pointerId) return;
    const delta = Math.round((event.clientX - drag.x) / drag.step);
    const index = wrap(drag.frame + delta);
    if (index !== frame) view(index);
    if (drag.zoom > 1) scale(drag.zoom, drag.pan + event.clientY - drag.y);
  });
  for (const name of ["pointerup", "pointercancel", "lostpointercapture"]) {
    viewer.addEventListener(name, event => {
      if (drag?.id === event.pointerId) drag = null;
    });
  }
  viewer.addEventListener("keydown", event => {
    switch (event.key) {
      case "ArrowLeft": view(frame - 1); break;
      case "ArrowRight": view(frame + 1); break;
      case "Home": scale(1); view(first); break;
      case " ": spin(); break;
      case "=":
      case "+": stepZoom(.25); break;
      case "-": stepZoom(-.25); break;
      default: return;
    }
    event.preventDefault();
  });
  view(first);
})();
