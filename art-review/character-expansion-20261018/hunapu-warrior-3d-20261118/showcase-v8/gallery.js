(() => {
  'use strict';
  const section = document.getElementById('gif-downloads');
  const items = [...section.querySelectorAll('[data-gif-choice]')];
  const image = document.getElementById('gif-view');
  const toggle = document.getElementById('gif-play');
  const current = document.getElementById('gif-selection');
  const info = document.getElementById('gif-info');
  if (location.protocol === 'file:') {
    document.getElementById('gif-folder').hidden = false;
    document.getElementById('gif-local-note').hidden = false;
    for (const item of items) {
      const link = item.parentElement.querySelector('a');
      link.removeAttribute('download');
      link.target = '_blank';
      link.rel = 'noopener';
      link.textContent = '原文件';
      link.setAttribute('aria-label', '打开' + item.dataset.name + '的原始 GIF');
    }
  }
  let selection = items[0];
  let playing = false;

  function render() {
    for (const item of items) item.setAttribute('aria-pressed', String(item === selection));
    const { name, poster, file } = selection.dataset;
    image.src = playing ? file : poster;
    image.alt = '胡纳普 · ' + name + (playing ? '动图' : '静帧');
    current.textContent = name;
    info.textContent = selection.dataset.info;
    toggle.textContent = playing ? '返回静帧' : '播放 GIF';
    toggle.setAttribute('aria-pressed', String(playing));
  }
  items.forEach(item => { item.onclick = () => { if (selection !== item) { selection = item; render(); } }; });
  toggle.onclick = () => { playing = !playing; render(); };
})();
