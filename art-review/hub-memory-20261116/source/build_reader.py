import concurrent.futures
import json
import re
import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "preview"
SRC = Path("/private/tmp/hub-memory-refine-20261116")
MEDIA = OUT / "reader-media"
MEDIA.mkdir(exist_ok=True)
reader = json.loads((SRC / "reader.json").read_text())
check = json.loads((SRC / "checks.json").read_text())
assert not check["errors"]
filenames = {p["file"] for v in reader["profiles"].values() for states in v["stories"].values() for pages in states.values() for p in pages}


def convert(name):
    path = MEDIA / name
    with Image.open(SRC / (name.removesuffix(".webp") + ".png")) as im:
        im.save(path, lossless=True, method=4)
        return {"file": name, "size": list(im.size), "bytes": path.stat().st_size, "purpose": "当前游戏剧情回忆逐页渲染", "quality": "保留原始分辨率与像素文字，无损WebP"}


with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    assets = list(pool.map(convert, sorted(filenames)))
(MEDIA / "reader.json").write_text(json.dumps(reader, ensure_ascii=False, indent=2) + "\n")
(MEDIA / "assets.json").write_text(json.dumps(assets, ensure_ascii=False, indent=2) + "\n")
shutil.copy2(SRC / "checks.json", OUT / "revision-checks.json")
shutil.copy2(SRC / "logic.log", OUT / "revision-logic.log")
for name in ["capture.gd", "before_main.gd", "before_ambient.gd", "current_ui.gd", "prior_ui.gd", "extras.gd"]:
    shutil.copy2(SRC / name, ROOT / "source" / f"refine-{name}")

# Preserve the game's actual confirm/cancel clips for the preview's controls.
audio = json.loads((ROOT.parents[1] / "actual/data/sound_effects.json").read_text())
for key in ["menu_confirm", "menu_cancel"]:
    cue = audio["named_aliases"][key]
    effect = audio["effects"][cue]
    source = ROOT.parents[1] / "actual" / effect["path"].removeprefix("res://")
    shutil.copy2(source, MEDIA / (key + source.suffix))

template = r'''<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>游戏内剧情预览 · 移动端／PC</title><style>
:root{color-scheme:dark;--bg:#101a24;--panel:#213440;--gold:#e8d5a8;--muted:#a6bdc9}*{box-sizing:border-box}body{margin:0;background:var(--bg);color:#e0e7e7;font:16px/1.7 system-ui,sans-serif}main{max-width:1500px;margin:auto;padding:22px 24px 40px}a{color:#c4dac8;text-underline-offset:4px}h1{color:var(--gold);font-size:27px;line-height:1.4;margin:16px 0 8px}p{margin:8px 0 18px;color:var(--muted)}button,select{font:inherit;border:0;border-radius:8px;padding:10px 16px;background:#304954;color:#e6e9e1}button{cursor:pointer}button:hover{background:#455f68}button[aria-pressed=true]{background:#76674a;color:#fff1d1}button:disabled{opacity:.35;cursor:default}button:focus-visible,select:focus-visible,a:focus-visible{outline:none;box-shadow:0 0 0 4px #d4c79d66}.toolbar{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin:20px 0 16px}.story-choice{flex:1;min-width:240px;max-width:450px}label{color:#c6d3d6;font-size:14px}label select{margin-left:8px}.frame-shell{background:#07121c;border-radius:12px;overflow:auto}.frame{position:relative;margin:auto;width:100%;line-height:0;touch-action:pan-y}.frame img{display:block;width:100%;height:auto;image-rendering:pixelated}.frame .hotspot{position:absolute;opacity:0;padding:0;border-radius:7px;background:transparent}.frame .hotspot:focus-visible{opacity:1;box-shadow:inset 0 0 16px #f4deb855;background:#d8c39115}.original .frame{width:var(--original-width)}.original .frame img{width:100%}.original{max-height:75vh}.navigation{display:flex;gap:14px;align-items:center;justify-content:center;flex-wrap:wrap;margin:18px 0}.navigation span{color:#decfa9;min-width:120px;text-align:center}.status{font-size:14px;color:#b1c6ca;min-height:25px}.note{font-size:13px}.tools-secondary{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin:12px 0}.tools-secondary button{font-size:14px;padding:8px 13px}dialog{background:#192d38;color:#e3e8e2;border:0;border-radius:14px;padding:22px;width:min(94vw,900px);max-height:88vh;box-shadow:0 20px 80px #0009}dialog::backdrop{background:#060e17cc}.directory-head{display:flex;align-items:center;justify-content:space-between;gap:18px}.directory-head h2{font-size:22px;color:var(--gold);margin:0}.story-list{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-top:20px}.story-list h3{grid-column:1/-1;font-size:16px;color:#c8d3cf;margin:12px 0 0}.story-list button{text-align:left;padding:12px 16px;line-height:1.5}.story-list small{display:block;color:#acc1c8;font-size:12px;margin-bottom:4px}details{margin-top:18px;color:#a9bdc7;font-size:13px}summary{cursor:pointer}nav{display:flex;gap:18px;flex-wrap:wrap;font-size:14px}@media(max-width:720px){main{padding:17px 12px 30px}h1{font-size:23px}.story-choice{min-width:100%;max-width:none}.toolbar{gap:8px}.toolbar>button[data-profile]{flex:1 1 calc(50% - 8px)}#open-directory{flex:1 1 100%}label{width:100%}label select{width:calc(100% - 82px)}.story-list{grid-template-columns:1fr}.navigation{gap:10px}.navigation button{padding:10px 13px}.status{font-size:13px}}
</style></head><body><main><nav><a href="comparisons.html">← 修改前后对比</a><a href="index.html">剧情全文校阅</a></nav><h1>游戏内剧情预览</h1><p>中间书页由当前游戏引擎逐页渲染。选择移动端或PC后，可选篇、点上下页、用左右键或左右滑动阅读。</p>
<div class="toolbar"><button data-profile="mobile" aria-pressed="true">移动端游戏布局</button><button data-profile="pc" aria-pressed="false">PC游戏布局</button><button id="open-directory">故事目录</button><select class="story-choice" id="story" aria-label="选择故事"></select><label>解锁进度<select id="progress"><option value="chapter2">到第二章结束</option><option value="full">完整解锁审阅</option></select></label></div>
<div class="status" id="status" aria-live="polite"></div><div class="frame-shell" id="shell"><div class="frame" id="frame"><img id="page" alt="游戏剧情书页" draggable="false"><button class="hotspot" id="image-previous" aria-label="游戏书页：上一页"></button><button class="hotspot" id="image-next" aria-label="游戏书页：下一页"></button><button class="hotspot" id="image-directory" aria-label="游戏书页：故事目录"></button></div></div>
<div class="navigation" aria-label="剧情翻页"><button id="previous">上一页</button><span id="counter"></span><button id="next">下一页</button></div><div class="tools-secondary"><button id="original" aria-pressed="false">原始像素放大</button><button id="sound" aria-pressed="true">点击音效：开</button><span class="note">主线末页继续翻阅可进入下一篇；触屏建议横屏查看。</span></div>
<details><summary>预览说明与验证</summary><p>前两章20则故事，分别按移动端2556×1179与PC1704×960输出，保留游戏原有字号、分页、图片及内容边距。外层目录用于快速选篇，游戏书页不是用HTML重新排版的文字。未亲历内容与游戏规则一致显示涂抹。</p><p><a href="reader-media/reader.json">逐页索引</a> · <a href="revision-checks.json">运行画面检查</a> · <a href="reader-media/assets.json">图片尺寸与体积</a></p></details>
</main><dialog id="directory"><div class="directory-head"><h2>故事目录 · 前两章</h2><button id="close-directory">返回书页</button></div><div class="story-list" id="story-list"></div></dialog>
<script type="application/json" id="reader-data">__READER__</script><script>
const R=JSON.parse(document.querySelector('#reader-data').textContent),$=s=>document.querySelector(s),params=new URLSearchParams(location.search);let profile=params.get('device')==='pc'?'pc':'mobile',progress=params.get('progress')==='full'?'full':'chapter2',entry=R.entries.find(e=>e.code===params.get('story'))||R.entries[0],page=0,sound=true,pointer=null;const sounds={yes:new Audio('reader-media/menu_confirm.ogg'),no:new Audio('reader-media/menu_cancel.ogg')};
function play(ok=true){if(!sound)return;const a=sounds[ok?'yes':'no'];a.currentTime=0;a.play().catch(()=>{})}
function pages(){return R.profiles[profile].stories[entry.id][progress]}
function adjacent(direction){if(entry.category!=='main')return null;const list=R.entries.filter(e=>e.category==='main'),i=list.findIndex(e=>e.id===entry.id);return list[i+direction]||null}
function position(id,rect){const size=R.profiles[profile].size,b=$(id);b.style.left=(rect[0]/size[0]*100)+'%';b.style.top=(rect[1]/size[1]*100)+'%';b.style.width=(rect[2]/size[0]*100)+'%';b.style.height=(rect[3]/size[1]*100)+'%'}
function render(){const list=pages();page=Math.max(0,Math.min(page,list.length-1));const item=list[page];$('#page').src='reader-media/'+item.file;$('#page').alt=entry.title+' · '+(profile==='pc'?'PC':'移动端')+' · 第'+(page+1)+'页';$('#frame').style.setProperty('--original-width',R.profiles[profile].size[0]+'px');$('#story').value=entry.id;$('#progress').value=progress;$('#counter').textContent=(page+1)+' / '+list.length+' 页';$('#status').textContent=entry.code+' · '+entry.title+' ｜ '+(profile==='pc'?'PC游戏布局':'移动端游戏布局');for(const [name,id] of [['previous','#image-previous'],['next','#image-next'],['directory','#image-directory']])position(id,item.buttons[name]);$('#previous').disabled=!item.previous;$('#next').disabled=!item.next;$('#image-previous').disabled=!item.previous;$('#image-next').disabled=!item.next;document.querySelectorAll('[data-profile]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.profile===profile)));const q=new URLSearchParams({device:profile,story:entry.code,progress});history.replaceState(null,'','?'+q);const target=list[page+1]||null;if(target){const preload=new Image();preload.src='reader-media/'+target.file}}
function step(d){const n=page+d;if(n>=0&&n<pages().length)page=n;else{const next=adjacent(d);if(!next){play(false);return}entry=next;page=d>0?0:R.profiles[profile].stories[next.id][progress].length-1}play();render()}
function choose(e){entry=e;page=0;play();render();if($('#directory').open)$('#directory').close()}
for(const e of R.entries){const o=document.createElement('option');o.value=e.id;o.textContent=e.code+' · '+e.title;$('#story').append(o)}for(const ch of [0,1,2]){const h=document.createElement('h3');h.textContent=['序章','第一章','第二章'][ch];$('#story-list').append(h);for(const e of R.entries.filter(e=>e.chapter===ch)){const b=document.createElement('button'),small=document.createElement('small');small.textContent=e.code+' · '+(e.category==='main'?'主线旅程':'支线见闻');b.append(small,document.createTextNode(e.title));b.onclick=()=>choose(e);$('#story-list').append(b)}}
document.querySelectorAll('[data-profile]').forEach(b=>b.onclick=()=>{profile=b.dataset.profile;play();render()});$('#story').onchange=()=>choose(R.entries.find(e=>e.id===$('#story').value));$('#progress').onchange=()=>{progress=$('#progress').value;page=0;play();render()};$('#previous').onclick=()=>step(-1);$('#next').onclick=()=>step(1);$('#image-previous').onclick=e=>{e.stopPropagation();step(-1)};$('#image-next').onclick=e=>{e.stopPropagation();step(1)};function directory(){play();$('#directory').showModal()}$('#open-directory').onclick=directory;$('#image-directory').onclick=e=>{e.stopPropagation();directory()};$('#close-directory').onclick=()=>{play(false);$('#directory').close()};$('#original').onclick=()=>{const on=$('#shell').classList.toggle('original');$('#original').setAttribute('aria-pressed',String(on));$('#original').textContent=on?'适应页面宽度':'原始像素放大'};$('#sound').onclick=()=>{sound=!sound;$('#sound').setAttribute('aria-pressed',String(sound));$('#sound').textContent='点击音效：'+(sound?'开':'关');play()};document.addEventListener('keydown',e=>{if(e.target.matches('select,input')||$('#directory').open)return;if(e.key==='ArrowRight'){e.preventDefault();step(1)}if(e.key==='ArrowLeft'){e.preventDefault();step(-1)}});$('#frame').addEventListener('pointerdown',e=>{if(e.target.closest('button')||$('#shell').classList.contains('original'))return;pointer=[e.clientX,e.clientY]});$('#frame').addEventListener('pointerup',e=>{if(!pointer||e.target.closest('button')){pointer=null;return}const dx=e.clientX-pointer[0],dy=e.clientY-pointer[1];pointer=null;if(Math.abs(dx)>32&&Math.abs(dx)>Math.abs(dy))step(dx>0?-1:1)});render();
</script></body></html>'''
(OUT / "reader.html").write_text(template.replace("__READER__", json.dumps(reader, ensure_ascii=False).replace("</", "<\\/")))
print(json.dumps({"stories": len(reader["entries"]), "unique_runtime_pages": len(filenames), "profiles": list(reader["profiles"]), "page": str(OUT / "reader.html")}, ensure_ascii=False))
