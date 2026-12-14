// node tools/build-change-list-20261213.cjs
// Bake a standalone list. Opening it must not load the motion or gallery data.
'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const out = path.resolve(__dirname, '../poses-20261213');
global.window = {};
require('../gallery-data.js');
require('../poses-20261213/review.js');
const {GALLERY_DATA: gallery, motionReview: review} = window;
const movies = JSON.parse(fs.readFileSync(path.join(out, 'critical/frames.js'), 'utf8')
  .replace(/^const cinema\s*=\s*/, '').replace(/;\s*$/, '')).versions;
const actors = {
  '21_ally':'hunapu', '23_ally':'hunapu-promoted',
  eileen:'eileen', eileen_promoted:'eileen-promoted'
};
const kinds = {
  attack:'战斗动作', reaction:'战斗待机与反应', cinema:'弓必杀演出',
  map_walk:'地图行走', map_idle:'地图静止'
};
const lookup = new Map();
for (const a of gallery.actions) {
  const key = a.profile + '/' + a.key;
  assert(!lookup.has(key), key);
  lookup.set(key, a);
}
const groups = new Set(), rows = [], roles = new Map();

// Keep class-wide notes from describing a different ability or direction.
function battleNote(key, p, a, kind) {
  if (key === '12_enemy' && kind === 'reaction') return '待机和反应沿用去帽后的棕色短发，动作保持原样。';
  if (a.j.includes('_javelin')) {
    return (key === '1_ally' ? '对齐投掷与待机时的马蹄位置。' : '') +
      '飞行开始前，手里的投枪不再提前消失。命中后收手回到待机。';
  }
  return p.note;
}

function mapNote(key, dir) {
  if (key==='18_ally') return dir==='up'?'对齐袖口下方错开的半截手杖。':'补齐侧面手杖的轮廓。';
  return review.profiles[key].mapNote;
}

function mapRanges(frames, edited) {
  const ranges = [];
  frames.forEach(({frame}, i) => {
    if (!edited.includes(frame)) return;
    const last = ranges.at(-1);
    if (last && last[1] === i) last[1]++;
    else ranges.push([i + 1, i + 1]);
  });
  return ranges;
}

// Preserve the main page's expanded order so a row number is useful there too.
const main = ['12_enemy','12_ally','21_ally','23_ally','eileen','eileen_promoted','3_ally','5_ally','1_ally','1_enemy','13_ally','13_enemy'];
const order = k => main.includes(k) ? main.indexOf(k) : 100 + parseInt(k, 10);
for (const [key, p] of Object.entries(review.profiles).sort(([a], [b]) => order(a) - order(b) || a.localeCompare(b))) {
  const base = actors[key] || 'professions-class-' + key.replace('_', '-');
  const battle = base + '-battle';
  const role = gallery.profiles.find(pr => pr.id === battle);
  function add(id, kind, name, note, ranges, group, alias = '') {
    assert(kinds[kind] && note && ranges.length && role, id);
    let previous = 0;
    for (const [start, end] of ranges) {
      assert(start > previous && end >= start, id);
      previous = end;
    }
    const frames = ranges.map(([a, b]) => a === b ? String(a) : a + '–' + b).join('、');
    groups.add(group);
    roles.set(key, p.name);
    rows.push({key, actor:p.name, id, kind, name, note, frames,
      alias:[role.actorName, role.className, ...p.members, alias].join(' '),
      url:'../index.html?action=' + encodeURIComponent(id) + '#motion-player'});
  }
  for (const a of p.actions) {
    if (!a.focus.length) continue;
    const orig = lookup.get(battle + '/' + a.j);
    assert(orig, key + ' ' + a.j);
    assert.equal(orig.frames.length + (orig.reviewTailFrames?.length || 0), a.n, orig.id);
    assert.equal(orig.contactTick, a.contact, orig.id);
    assert.equal(a.focus.reduce((n,[x,y]) => n + y - x + 1, 0), a.count);
    assert(a.focus.at(-1)[1] < a.n);
    const group = battle + '/' + a.j.replace(/_vs_heavy$/, '').replace(/_far_(enemy|ally)$/, '');
    add(orig.id, orig.kind, orig.name, battleNote(key, p, a, orig.kind), a.focus.map(([x,y]) => [x+1, y+1]), group, a.label);
  }
  if (key === '21_ally' || key === '23_ally') {
    const advanced = key === '23_ally';
    const m = movies.find(v => v.key === (advanced ? 'hunapu-bow-advanced' : 'hunapu-bow'));
    const range = [m.release + 1, Math.ceil(m.hit * m.fps)];
    assert.deepEqual(range, advanced ? [122, 140] : [113, 132]);
    const id = battle + '--cinema-bow';
    add(id, 'cinema', advanced ? '弓必杀 · 破晓贯心' : '弓必杀 · 满弓贯击',
      advanced ? '松手后恢复箭的飞行近景，衔接落点和命中画面。' : '松手后恢复单箭飞行，衔接命中前的画面。',
      [range], id, advanced ? '进阶 弓箭必杀' : '基础 弓箭必杀');
  }
  const edited = p.states.intact?.walk?.edited;
  if (!edited?.length) continue;
  const seen = new Set();
  for (const dir of ['up','right','down','left']) {
    for (const mode of ['walk','idle']) {
      const a = lookup.get(base + '-maps-tactical-walk/' + mode + '-' + dir);
      const ranges = mapRanges(a.frames, edited);
      if (!ranges.length) continue;
      const idle = mode === 'idle';
      if (!idle) for (const f of a.frames) if (edited.includes(f.frame)) seen.add(f.frame);
      add(a.id, a.kind, a.name, (idle ? '沿用行走首姿。' : '') + mapNote(key, dir), ranges, a.id);
    }
  }
  assert.deepEqual(seen, new Set(edited), key);
}
assert.equal(new Set(rows.map(row => row.id)).size, rows.length);
const counts = Object.keys(kinds).map(k => rows.filter(r => r.kind === k).length);
assert.equal(counts[0]+counts[1], review.summary.changedActions);
assert.equal(counts[2], movies.length);
assert.equal(roles.size, new Set([...review.gallery.map(p=>p.key),'21_ally','23_ally']).size);
const audit = require('./check-rollback-20261213.cjs')({out, review, rows, gallery, actors, groups});
fs.writeFileSync(path.join(out, 'decisions.js'), 'window.poseDecisions=' + JSON.stringify({
  notes:Object.fromEntries(rows.map(r=>[r.id,r.note])), restored:audit.restored,
  summary:audit.summary
}) + ';\n');

const csv = [['序号','角色','类别','动作','具体修改','变化帧段（从1起）','帧号来源','主站动作ID','对比链接（相对本文件）'],
  ...rows.map((r,i) => [i+1,r.actor,kinds[r.kind],r.name,r.note,r.frames,
    r.kind === 'cinema' ? '原演出' : '主站播放器',r.id,r.url])];
const encodeCSV = value => '"' + String(value).replaceAll('"','""') + '"';
fs.writeFileSync(path.join(out,'changes.csv'), '\ufeff' + csv.map(row => row.map(encodeCSV).join(',')).join('\r\n') + '\r\n');

const html = text => String(text).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const options = entries => entries.map(([val, label]) => '<option value="' + html(val) + '">' + html(label) + '</option>').join('');
const table = rows.map((r, i) => `<tr data-role="${r.key}" data-kind="${r.kind}" data-keywords="${html(r.alias)}">
<th scope="row"><small>${String(i+1).padStart(3, '0')}</small>${html(r.actor)}</th>
<td class="action"><small>${kinds[r.kind]}</small>${html(r.name)}</td>
<td class="note">${html(r.note)}</td>
<td class="ranges">${r.kind === 'cinema' ? '<small>原演出</small>' : ''}<span>${r.frames.split('、').join('、</span><span>')}</span></td>
<td class="link"><a href="${html(r.url)}" aria-label="查看${html(r.actor + ' ' + r.name)}前后对比">查看对比</a></td>
</tr>`).join('\n');
const documentText = `<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>逐项修改清单 · 角色重绘</title>
<style>
:root{color-scheme:dark;--bg:#0e151a;--panel:#18232b;--control:#25343e;--muted:#abc0ca;--text:#e9f0f0;--mint:#a8d6c8}
*{box-sizing:border-box}body{background:var(--bg);margin:0;color:var(--text);font:15px/1.65 system-ui,-apple-system,"PingFang SC","Microsoft YaHei",sans-serif;font-variant-numeric:tabular-nums}
main{max-width:1360px;margin:auto;padding:30px clamp(14px,3.5vw,48px) 54px}
header,nav,footer,.summary{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:12px}
h1{font-size:clamp(26px,3.5vw,36px);font-weight:650;line-height:1.35;margin:0}
nav{gap:10px}a,button,input,select{border:0;border-radius:9px;font:inherit;line-height:1.5;background:var(--control);color:var(--text);padding:11px 15px;min-height:44px}
a,button{display:inline-flex;align-items:center;justify-content:center;color:var(--mint);text-decoration:none;text-align:center;cursor:pointer}
a:hover,button:hover,select:hover{background:#334a56;color:#d8f8ee}
:is(a,button,input,select):focus-visible{outline:none;box-shadow:0 0 0 5px #a8d6c82b,0 0 24px #a8d6c838}
.intro{margin:18px 0 0}.intro strong,output{color:var(--mint);font-weight:600}
.guide,footer{color:var(--muted);font-size:14px}.guide{margin:6px 0 0}
form{display:grid;grid-template-columns:minmax(180px,1.55fr) minmax(218px,1fr) minmax(202px,.85fr) auto;align-items:end;gap:14px;margin:24px 0 18px}
label{color:var(--muted);font-size:13px;min-width:0}
select,input{display:block;font-size:15px;margin-top:6px;min-width:0;width:100%}input::placeholder{color:var(--muted)}
select{cursor:pointer;padding-right:22px}.summary{font-size:14px;margin-bottom:12px;color:var(--muted)}
table{width:100%;table-layout:fixed;border-collapse:separate;border-spacing:0;text-align:left;font-size:14px;background:var(--panel);border-radius:12px}
th,td{padding:16px 14px;vertical-align:middle;overflow-wrap:anywhere;font-weight:400}
thead th{position:sticky;top:0;z-index:1;background:#22333d;color:#bccecf;font-size:13px;font-weight:550;padding-block:12px}
thead th:first-child{width:16%;border-top-left-radius:12px}thead th:nth-child(2){width:21%}thead th:nth-child(4){width:18%}thead th:last-child{width:128px;text-align:center;border-top-right-radius:12px}
tbody tr+tr>*{border-top:1px solid #2a3c46}tbody th{font-weight:600}small{display:block;font-size:12px;color:var(--muted);font-weight:400;margin-bottom:3px}
.note{color:#cfdddf}.link{text-align:center}.link a{background:#24423e;color:#bae4d9;font-weight:550;scroll-margin-top:80px}.link a:hover,.link a:focus-visible{background:var(--mint);color:#173b32}
tbody tr:hover,tbody tr:focus-within{background:#21323b}.ranges{color:var(--mint)}.ranges span{display:inline-block;white-space:nowrap}
#empty{text-align:center;padding:36px 14px;background:var(--panel);border-radius:12px}footer{margin-top:20px}
[hidden]{display:none!important}
@media(max-width:890px){
  form{grid-template-columns:minmax(0,1.3fr) minmax(0,1fr) auto}form label:first-child{grid-column:1/-1}
  table,tbody{display:block;background:transparent}
  thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
  tbody tr{display:grid;grid-template-columns:minmax(0,1fr) minmax(108px,1fr);gap:12px 16px;background:var(--panel);padding:17px 18px;border-radius:12px;margin-bottom:10px}
  tbody tr+tr>*{border-top:0}td,th{padding:0;min-width:0}.note{grid-column:1/-1}
  .ranges{align-self:center;grid-column:1;grid-row:3;min-height:44px}
  .ranges:before{display:block;content:'变化帧段';font-size:12px;color:var(--muted)}
  [data-kind=cinema] .ranges:before{display:none}.link{grid-row:3;grid-column:2;justify-self:end;align-self:center}
}
@media(max-width:540px){
  main{padding-top:20px}form{grid-template-columns:minmax(0,1fr) auto;gap:10px;margin-top:17px}
  form label:nth-child(2){grid-column:1/-1}input,select{font-size:16px}
  nav{font-size:14px}nav a{padding-inline:12px}.summary{gap:3px 12px}
}
@media(max-width:359px){
  form,tbody tr{display:flex;flex-direction:column;align-items:stretch}
  .ranges{padding-right:0;align-self:start}.link,.link a{width:100%}
}
</style>
</head>
<body>
<main id="top">
<header><h1>角色动作修改清单</h1>
<nav><a href="../index.html">全动作对照</a><a href="changes.csv" download>下载 CSV</a></nav></header>
<p class="intro"><strong>${roles.size} 组角色形象</strong>，共 <strong>${rows.length} 项</strong>。主站按动作合并后为 ${groups.size} 项，这里分列距离、先手与目标不同的变体。</p>
<p class="guide">帧号从 1 开始，包含首尾帧。弓必杀沿用原演出帧号。地图静止与行走共用首个姿势，分开列出方便核对。</p>
<form id="filters" role="search">
<label>搜索<input id="q" type="search" placeholder="角色、动作或修改内容" autocomplete="off"></label>
<label>角色<select id="role"><option value="">全部角色</option>${options([...roles])}</select></label>
<label>类别<select id="kind"><option value="">全部类别</option>${options(Object.entries(kinds).map(([k,v],i) => [k, v+'（'+counts[i]+'）']))}</select></label>
<button type="reset">重置</button>
</form>
<div class="summary"><output id="count" aria-live="polite">显示 ${rows.length} / ${rows.length} 项</output><span>多个关键词之间用空格分隔</span></div>
<table aria-label="逐项修改与前后对比">
<thead><tr><th scope="col">角色</th><th scope="col">动作</th><th scope="col">具体修改</th><th scope="col">变化帧段</th><th scope="col">前后对比</th></tr></thead>
<tbody>
${table}
</tbody></table>
<p id="empty" hidden>没有符合条件的动作，请调整关键词或重置筛选。</p>
<footer><span>角色重绘 · 全动作对照</span><a href="#top">回到顶部</a></footer>
</main>
<script>
const get = id => document.getElementById(id);
const q=get('q'), kind=get('kind'), role=get('role'), form=get('filters');
function normalize(s){return s.toLowerCase().replaceAll('飞马','天马').replaceAll('敌方','敌军').replace(/[\\s·]/g,'')}
const entries=Array.from(document.querySelectorAll('tbody tr'), row=>({
  row, text:normalize([row.textContent,row.dataset.keywords,row.dataset.role,row.querySelector('a').search].join(' '))
}));
function filter(){
  const words=q.value.trim().split(/\\s+/).map(normalize);
  let n=0;
  for(const {row,text} of entries){
    row.hidden=!!((kind.value&&kind.value!==row.dataset.kind)||(role.value&&role.value!==row.dataset.role)||!words.every(w=>text.includes(w)));
    if(!row.hidden)n++;
  }
  get('count').textContent='显示 '+n+' / '+entries.length+' 项';
  get('empty').hidden=n!==0;
  document.querySelector('table').hidden=n===0;
}
form.oninput=filter;
form.onchange=filter;
form.onreset=()=>queueMicrotask(filter);
form.onsubmit=e=>{e.preventDefault();filter()};
window.addEventListener('pageshow',filter);
</script>
</body></html>
`;
fs.writeFileSync(path.join(out, 'changes.html'), documentText);
require('./build-audit-20261213.cjs');
console.log({roles:roles.size, grouped:groups.size, items:rows.length, counts});
