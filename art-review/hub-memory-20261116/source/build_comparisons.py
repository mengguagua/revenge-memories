import html
import json
import math
import re
import shutil
import struct
import wave
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "preview"
SOURCE = Path("/private/tmp/hub-memory-compare-20261116")
MEDIA = OUT / "comparison"
MEDIA.mkdir(exist_ok=True)

checks = [json.loads((SOURCE / p).read_text()) for p in ["checks.json", "book-checks.json"]]
assert all(not c["errors"] for c in checks)
shots = [s for c in checks for s in c["captures"]]
assets = []
for shot in shots:
    name = shot["name"]
    target = MEDIA / f"{name}.webp"
    with Image.open(SOURCE / f"{name}.png") as im:
        im.save(target, lossless=True, method=6)
        row = {"file": target.name, "size": list(im.size), "bytes": target.stat().st_size, "purpose": "前后对比的原始引擎画面", "lossless": True}
        if row["bytes"] >= 200000:
            row["quality_reason"] = "保留原始游戏分辨率与像素文字，以无损 WebP 压缩，不降低清晰度。"
        assets.append(row)

for p in ["capture.gd", "review_ui.gd", "movie.gd"]:
    shutil.copy2(SOURCE / p, ROOT / "source" / f"compare-{p}")
for p in ["checks.json", "book-checks.json"]:
    shutil.copy2(SOURCE / p, MEDIA / p)
shutil.copy2(SOURCE / "memory-clicks.wav", MEDIA / "memory-clicks.wav")
with wave.open(str(MEDIA / "memory-clicks.wav")) as wav:
    raw = wav.readframes(wav.getnframes())
    pcm = struct.unpack(f"<{len(raw) // 2}h", raw)
    peak = max(abs(n) for n in pcm)
    audio = {"seconds": wav.getnframes() / wav.getframerate(), "sample_rate": wav.getframerate(), "channels": wav.getnchannels(), "peak_dbfs": 20 * math.log10(peak / 32768), "events": checks[0]["audio_events"], "source": "Godot AudioEffectRecord，真实回忆操作触发，Dummy 无声驱动录制"}
    assert peak > 0 and len(audio["events"]) >= 5
(MEDIA / "audio.json").write_text(json.dumps(audio, ensure_ascii=False, indent=2) + "\n")

movie_check = json.loads((SOURCE / "movie-checks.json").read_text())
assert not movie_check["errors"] and len(movie_check["captures"]) == 32
frames = [Image.open(SOURCE / f"pc-world-frame-{i:02}.png").convert("RGB") for i in range(32)]
frames[0].save(MEDIA / "pc-world-loop.webp", save_all=True, append_images=frames[1:], duration=250, loop=0, lossless=True, method=6)
for im in frames:
    im.close()
shutil.copy2(OUT / "world-loop.webp", MEDIA / "mobile-world-loop.webp")
shutil.copy2(SOURCE / "movie-checks.json", MEDIA / "movie-checks.json")
for kind in ["pc", "mobile"]:
    p = MEDIA / f"{kind}-world-loop.webp"
    with Image.open(p) as im:
        assets.append({"file": p.name, "size": list(im.size), "frames": im.n_frames, "bytes": p.stat().st_size, "purpose": "8秒大地图环境循环，4fps后台引擎采样", "quality_reason": "动画保留对应游戏布局原始分辨率与完整像素，使用无损 WebP。"})
(MEDIA / "assets.json").write_text(json.dumps(assets, ensure_ascii=False, indent=2) + "\n")

cards = [
    dict(id="sailor", group="hub", title="舵手头像与本人交谈", before="年轻船员头像，交谈对象落在医药车上。", after="改为老年男舵手头像；面对舵手本人交谈，医药车仅作布景。"),
    dict(id="H23", group="hub", title="押送舰战后站姿与洛德位置", before="洛德举着武器，靠近右侧舷边。", after="洛德放下武器安静站立，向左移一格；舵手在医药车旁单独站立。"),
    dict(id="H04", group="hub", title="其它据点：旧塔教堂", before="兰斯在非战斗场景仍使用持枪迎战姿态。", after="改为安静站姿，保留职业与人物身份。"),
    dict(id="H22", group="hub", title="其它据点：停泊处医者", before="医者沿用战术动作素材。", after="改为垂手站姿，避免把战后照护表现为战斗。"),
    dict(id="trait-finished", group="trait", title="补选进阶特性后直接结束", before="确认特性后又进入职业进阶列表。", after="确认并保存成功后，直接返回原据点，不再弹出进阶列表或遮挡底栏的提示。"),
    dict(id="book-D00", group="memory", title="序章回忆：校正事实并分段解锁", before="简短旧文案混淆伤者到港与仪式进展。", after="按现行剧情说明重逢与争执，后续真相在经历前仍被涂抹。", extra="redacted", extraLabel="查看尚未亲历部分的遮挡"),
    dict(id="book-F22", group="memory", title="主线回忆：统一为详细剧情叙述", before="概要下混入零散“亲历对话”，与其它主线不一致。", after="统一按来由、营救、舵手证词与维修册线索叙述；不再拼入逐句对白。"),
    dict(id="continue", group="memory", title="上下页可跨主线连续阅读", before="到押送舰回忆末页就停止，不能继续下一篇。", after="末页继续向后翻，进入下一条已解锁主线“礁岛登岸”；向前也能返回。", extra="last-page", extraLabel="查看末页“下一页”可用状态"),
    dict(id="directory", group="memory", title="返回故事目录保留原分类", before="从第二章主线返回，左侧又重置为全部故事。", after="保留“主线旅程”标签、第二章分类及当前条目位置。"),
    dict(id="reef", group="world", title="大地图礁岛与环境动态", before="宽阔绿地与静止海面，缺少礁岛特征。", after="沙岸与低矮石礁形成岸线，海面有水波，植被与风迹缓慢变化。", animation=True),
    dict(id="F23-deployment", group="world", title="礁岛登岸：清除误放的人类士兵", before="登陆区域混入两名人类重装兵。", after="两人替换为骸卫，与黑昼引来魔物围困渔民的剧情一致；原数值和守点位置保留。", extra="F23-status", extraLabel="查看单位详情前后对比"),
]

template = r'''<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>本轮修改 · 移动端与PC前后对比</title><style>
:root{color-scheme:dark;--bg:#101a24;--panel:#1c2b38;--gold:#e9d5a8;--muted:#a7bdc8;--green:#bdd9bc}*{box-sizing:border-box}body{margin:0;background:var(--bg);color:#e3e8e6;font:16px/1.75 system-ui,sans-serif}main{max-width:1540px;padding:30px 24px 70px;margin:auto}h1{font-size:30px;line-height:1.4;color:var(--gold);margin:14px 0}h2{font-size:22px;line-height:1.5;color:var(--gold);margin:0 0 15px}p{margin:8px 0 18px}.muted,small{color:var(--muted)}nav,.toolbar,.filters{display:flex;gap:10px;align-items:center;flex-wrap:wrap}nav{margin-bottom:14px}a{color:#c6dac6;text-underline-offset:4px}button{font:inherit;line-height:1.5;border:0;border-radius:9px;padding:10px 17px;background:#304653;color:#e8ece7;cursor:pointer}button:hover{background:#455c67}button[aria-pressed=true]{background:#6f6249;color:#fff2cf}button:focus-visible,a:focus-visible,summary:focus-visible{outline:none;box-shadow:0 0 0 4px #d1c19b66}button:disabled{opacity:.4;cursor:default}.toolbar{padding:20px 0 16px}.filters{padding:0 0 20px}.filters button{font-size:14px;padding:8px 13px}.notice{background:#21343b;padding:17px 22px;border-radius:12px;max-width:1120px}.notice p{margin:0}.card{background:var(--panel);border-radius:14px;margin:22px 0;padding:22px}.pair{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:20px}.half{min-width:0}.half h3{font-size:16px;margin:0 0 6px;color:#b9c8d1}.half.after h3{color:var(--green)}.half p{font-size:14px;color:#b7c6cd;min-height:50px;margin:0 0 12px}.screen{padding:0;display:block;width:100%;background:#0c141d;border-radius:8px;overflow:hidden;cursor:zoom-in;line-height:0}.screen img{display:block;width:100%;height:auto;image-rendering:pixelated}.screen:hover{background:#0c141d;box-shadow:0 5px 25px #0005}.zoom-hint{font-size:12px;text-align:center;margin:9px 0 0;color:#91aab6}details{margin-top:18px;background:#14232d;border-radius:9px;padding:13px 17px}summary{cursor:pointer;color:#d2d2bd;padding:4px}.detail-pair{margin-top:18px}.only-after .pair{grid-template-columns:1fr}.only-after .half.before{display:none}.only-after .half p{min-height:0}.audio-card audio{width:min(100%,620px);margin-top:12px}footer{font-size:13px;color:var(--muted);padding:20px 5px;max-width:1150px}.badges{display:flex;gap:9px;flex-wrap:wrap;margin:15px 0}.badge{font-size:13px;border-radius:7px;background:#253a45;padding:6px 10px;color:#c4d7d4}.empty{padding:40px}.hidden{display:none!important}dialog{border:0;border-radius:14px;background:#14212c;color:#e5e8df;width:96vw;max-width:2000px;max-height:96vh;padding:18px;box-shadow:0 30px 90px #000a}dialog::backdrop{background:#050c14db}.dialog-tools{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin-bottom:14px}.dialog-tools strong{flex:1;min-width:180px;color:var(--gold)}.zoom-scroll{overflow:auto;max-height:79vh;background:#0a121b;border-radius:8px}.zoom-scroll img{display:block;margin:auto;max-width:100%;height:auto;image-rendering:pixelated}.zoom-scroll.original img{max-width:none;width:auto;max-height:none}.mode-readout{color:#c4d3dc;font-size:14px}.small-table{border-collapse:collapse;margin:20px 0;width:100%;font-size:14px}.small-table th,.small-table td{text-align:left;padding:10px;border-bottom:1px solid #354b55}.small-table th{color:var(--gold)}@media(max-width:780px){main{padding:20px 14px 50px}h1{font-size:25px}.card{padding:17px 14px}.pair{grid-template-columns:1fr;gap:23px}.half p{min-height:0}h2{font-size:20px}.toolbar button{flex:1;min-width:130px}.filters{gap:7px}.notice{padding:15px 17px}dialog{padding:12px}.dialog-tools button{padding:8px 12px}}
</style></head><body><main>
<nav><a href="index.html">← 前两章剧情全文校阅</a><a href="#sound">点击音效试听</a><a href="#evidence">预览来源</a></nav>
<h1>本轮修改 · 前后对比</h1><p class="muted">切换移动端与PC，查看相同场景的游戏运行画面。点任意截图可放大到原始像素。</p>
<div class="toolbar" aria-label="游戏运行布局"><button data-profile="mobile" aria-pressed="true">移动端 · 2556×1179</button><button data-profile="pc" aria-pressed="false">PC · 1704×960</button><button id="only-after" aria-pressed="false">只看修改后</button></div>
<div class="filters" aria-label="对比内容"><button data-group="all" aria-pressed="true">全部修改</button><button data-group="hub" aria-pressed="false">据点人物</button><button data-group="trait" aria-pressed="false">进阶特性</button><button data-group="memory" aria-pressed="false">剧情回忆</button><button data-group="world" aria-pressed="false">地图与敌人</button></div>
<div class="notice"><p id="readout" aria-live="polite"></p></div><div id="cards"></div>
<section class="card audio-card" id="sound"><h2>剧情回忆 · 点击音效</h2><div class="pair"><div class="half before"><h3>修改前</h3><p>故事目录、分类、选篇、翻页及返回没有统一的点击反馈。</p></div><div class="half after"><h3>修改后</h3><p>这些操作均接入对应的确认／返回音效。下方采样依次操作目录、标签、章节、选篇、翻页与返回。</p><audio controls preload="metadata" src="comparison/memory-clicks.wav"></audio><p class="zoom-hint">真实回忆控制器触发的引擎混音，无额外配音。</p></div></div></section>
<footer id="evidence"><p>画面来自当前 Godot 运行视口：移动端使用手机控制轨道与安全区，PC 使用桌面游戏布局。修改前在独立临时夹具中还原旧配置／旧流程，用于同场景比较；没有把复现画面标作历史安装包截图。战后站姿复用现行素材，未改动玩家记录。</p><p>共54张静态运行画面、PC与移动端各8秒环境动画，以及一段原生点击音效。修改后截图通过文字与控制区检查。</p><p><a href="comparison/checks.json">据点、进阶与翻阅检查</a> · <a href="comparison/book-checks.json">回忆正文检查</a> · <a href="comparison/audio.json">音效事件与电平</a> · <a href="comparison/assets.json">截图尺寸与体积</a></p></footer>
</main><dialog id="zoom"><div class="dialog-tools"><strong id="zoom-title"></strong><button id="fit">适应窗口</button><button id="original">原始像素</button><button id="close">关闭</button></div><div class="zoom-scroll" id="zoom-scroll"><img id="zoom-image" alt=""></div></dialog>
<script id="cards-data" type="application/json">__CARDS__</script><script>
const data=JSON.parse(document.querySelector('#cards-data').textContent),$=s=>document.querySelector(s);let profile=location.hash==='#pc'?'pc':'mobile',group='all';
function screen(file,label){const b=document.createElement('button');b.className='screen';b.setAttribute('aria-label','放大：'+label);const i=document.createElement('img');i.src=file;i.alt=label;i.loading='lazy';b.append(i);b.onclick=()=>{const d=$('#zoom');$('#zoom-title').textContent=label;$('#zoom-image').src=file;$('#zoom-image').alt=label;$('#zoom-scroll').classList.remove('original');d.showModal()};return b}
function pair(card,id=card.id){const box=document.createElement('div');box.className='pair';for(const side of ['before','after']){const h=document.createElement('div');h.className='half '+side;const title=document.createElement('h3');title.textContent=side==='before'?'修改前 · 旧配置复现':'修改后 · 当前游戏';const p=document.createElement('p');p.textContent=card[side];h.append(title,p);const file='comparison/'+profile+'-'+side+'-'+id+'.webp';h.append(screen(file,card.title+' · '+(side==='before'?'修改前':'修改后')));box.append(h)}return box}
function render(){document.querySelectorAll('[data-profile]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.profile===profile)));document.querySelectorAll('[data-group]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.group===group)));const list=data.filter(c=>group==='all'||c.group===group);$('#readout').textContent=(profile==='mobile'?'移动端游戏布局 · 2556×1179':'PC游戏布局 · 1704×960')+' · 当前展示'+list.length+'组前后对比';$('#cards').replaceChildren();for(const c of list){const article=document.createElement('article');article.className='card';article.id=c.id;const h=document.createElement('h2');h.textContent=c.title;article.append(h,pair(c));if(c.extra){const d=document.createElement('details'),s=document.createElement('summary');s.textContent=c.extraLabel;d.append(s);if(c.extra==='redacted'){d.append(screen('comparison/'+profile+'-after-redacted.webp','序章后续真相的涂抹遮挡'))}else{const box=pair(c,c.extra);box.classList.add('detail-pair');d.append(box)}article.append(d)}if(c.animation){const d=document.createElement('details'),s=document.createElement('summary');s.textContent='播放修改后的水波与风动（8秒循环）';d.append(s);const i=document.createElement('img');i.src='comparison/'+profile+'-world-loop.webp';i.alt='对应布局的大地图环境动画';i.style.cssText='display:block;width:100%;image-rendering:pixelated;border-radius:8px;margin-top:16px';i.loading='lazy';d.append(i);article.append(d)}if(c.id==='F23-deployment'){const p=document.createElement('p');p.className='muted';p.textContent='两名守点敌人的数值均保留：等级3、生命26、攻击9、技巧4、速度3、幸运0、物防6、魔防1、移动4。';article.append(p)}const hint=document.createElement('p');hint.className='zoom-hint';hint.textContent='点击截图放大 · 原始游戏像素';article.append(hint);$('#cards').append(article)}}
document.querySelectorAll('[data-profile]').forEach(b=>b.onclick=()=>{profile=b.dataset.profile;history.replaceState(null,'','#'+profile);render()});document.querySelectorAll('[data-group]').forEach(b=>b.onclick=()=>{group=b.dataset.group;render()});$('#only-after').onclick=()=>{const active=document.body.classList.toggle('only-after');$('#only-after').setAttribute('aria-pressed',String(active));$('#only-after').textContent=active?'恢复前后并排':'只看修改后'};$('#fit').onclick=()=>$('#zoom-scroll').classList.remove('original');$('#original').onclick=()=>$('#zoom-scroll').classList.add('original');$('#close').onclick=()=>$('#zoom').close();$('#zoom').addEventListener('click',e=>{if(e.target===$('#zoom'))$('#zoom').close()});render();
</script></body></html>'''

(OUT / "comparisons.html").write_text(template.replace("__CARDS__", json.dumps(cards, ensure_ascii=False).replace("</", "<\\/")))
p = OUT / "index.html"
text = p.read_text()
if 'href="comparisons.html"' not in text:
    text = text.replace('<div class="tabs">', '<div class="tabs"><a href="comparisons.html" style="padding:9px 17px;background:#2b4052;border-radius:8px">本轮修改前后对比 · 移动端／PC</a>', 1)
p.write_text(text)
print(json.dumps({"static_screenshots": len(shots), "groups": len(cards), "audio": audio["seconds"], "page": str(OUT / "comparisons.html")}, ensure_ascii=False))
