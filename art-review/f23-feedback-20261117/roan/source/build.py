from pathlib import Path
from PIL import Image
import json,shutil
ROOT=Path(__file__).resolve().parents[1]
TMP=Path('/private/tmp/f23-roan-support-20261117')
assets=[]
for p in sorted(TMP.glob('pc-*.png'))+sorted(TMP.glob('mobile-*.png')):
 out=ROOT/'media'/p.with_suffix('.webp').name
 im=Image.open(p);im.save(out,'WEBP',lossless=True,method=4)
 assets.append({'path':'media/'+out.name,'pixels':list(im.size),'bytes':out.stat().st_size,'purpose':'Native game-engine viewport screenshot; original dimensions, no crop or retouching'})
for n in ['logic.json','visual.json']:shutil.copy2(TMP/n,ROOT/n)
(ROOT/'assets.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2)+'\n')
scenes=[('portrait','罗恩对话肖像','“持弓的人”“持弓的渔民”和“罗恩”统一使用罗恩的肖像，旧存档中暂停的对话也按当前称谓绑定显示。'),('claw','腐化魔物 · 反击：爪击','攻击和反击名称统一为爪击；保留原来的徒手抓击动画、攻击范围与伤害结算。'),('turn1','第1回合 · 留守沙滩','罗恩仍在原始西南沙滩岗位。可按原规则攻击射程内的敌人。'),('turn2','第2回合 · 跟在队伍后方','通过游戏现有自动行动流程执行移动。罗恩从 (6,21) 跟至 (10,21)，仍位于正式队员后方；有安全的弓箭攻击机会时会协助。'),('retreat-before','低于半血 · 行动前','本例设为11/23生命，使用同一组战场站位确认后退。回合与伤情是审阅用受控条件。'),('retreat-after','低于半血 · 后退结果','实际执行AI行动后，罗恩回到 (6,21)，本次不主动攻击。恢复至半血或以上后可重新支援。')]
body=[]
for key,title,desc in scenes:
 cards=''.join(f'<figure data-device="{d}"><a href="media/{d}-{key}.webp" target="_blank" rel="noopener"><img src="media/{d}-{key}.webp" alt="{title} · {d}" loading="lazy"></a><figcaption>{"移动端横屏" if d=="mobile" else "PC"} · 点击查看原始游戏像素</figcaption></figure>' for d in ['mobile','pc'])
 body.append(f'<section id="{key}"><h2>{title}</h2><p>{desc}</p>{cards}</section>')
page='''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>F23 · 罗恩与爪击修正</title><style>
:root{color-scheme:dark;font-family:system-ui,-apple-system,"PingFang SC",sans-serif;background:#101d27;color:#e2ebe4}*{box-sizing:border-box}body{margin:0}main{max-width:1360px;margin:auto;padding:24px}h1{font-size:clamp(23px,4vw,36px);margin:10px 0 14px}h2{font-size:22px;margin:0 0 12px}p{color:#b9cbd0;line-height:1.8;margin:8px 0 18px}small{color:#9bb4b9}a{color:#e7cc98;text-underline-offset:4px}button,nav a{background:#29434f;padding:12px 20px;border-radius:10px;border:0;color:#e4e9df;text-decoration:none;font:inherit;box-shadow:0 3px 8px #09121a80;cursor:pointer}button.active{background:#596451;box-shadow:0 0 16px #b6a4bb66;color:#fff0d1}button:focus-visible,a:focus-visible{outline:0;box-shadow:0 0 0 5px #bfa4c766}.controls,nav{display:flex;flex-wrap:wrap;gap:12px;margin:20px 0}section{background:#1b2e3b;padding:22px;border-radius:14px;margin:24px 0}figure{margin:0;overflow:hidden;background:#0d1720;border-radius:12px}figure[hidden]{display:none}img{width:100%;height:auto;display:block;image-rendering:pixelated}figcaption{padding:14px 18px;color:#b5c8cb;line-height:1.7}footer{font-size:14px;color:#98b0b5;line-height:1.8;padding:10px 0 28px}@media(max-width:640px){main{padding:14px}section{padding:16px}h2{font-size:20px}button,nav a{padding:10px 14px}}
</style><main><small>F23「礁岛登岸」· 2026-11-17</small><h1>罗恩肖像、后方支援与魔物爪击</h1><p>本页是当前游戏引擎实际渲染的 PC／移动端画面。移动和交锋使用正常游戏流程；回合、站位和伤情采用隔离的审阅条件，不读取或修改玩家存档。</p><div class="controls"><button data-choice="mobile">移动端</button><button data-choice="pc">PC</button></div><nav>'''
page+=''.join(f'<a href="#{key}">{title.split(" · ")[0]}</a>' for key,title,desc in scenes)+'</nav>'
page+=''.join(body)
page+='''<footer>37项本次针对性检查、62项志愿护卫检查和149项F23关联检查通过；12张 PC／移动端原生渲染截图未发现布局问题。覆盖后排攻击约束、半血边界、行动次数、存档恢复、重试和回溯；未做整关自然通关平衡验收。<br><a href="logic.json">本次检查</a> · <a href="visual.json">截图记录</a> · <a href="assets.json">截图尺寸与体积</a></footer></main><script>
function choose(device){device=device==='pc'?'pc':'mobile';document.querySelectorAll('[data-device]').forEach(x=>x.hidden=x.dataset.device!==device);document.querySelectorAll('[data-choice]').forEach(x=>{x.classList.toggle('active',x.dataset.choice===device);x.setAttribute('aria-pressed',x.dataset.choice===device)});const url=new URL(location.href);url.searchParams.set('device',device);history.replaceState({},'',url)}document.querySelectorAll('[data-choice]').forEach(x=>x.addEventListener('click',()=>choose(x.dataset.choice)));choose(new URL(location.href).searchParams.get('device'));
</script></html>'''
(ROOT/'index.html').write_text(page)
print('Built',len(assets),'native captures; largest:',max(x['bytes'] for x in assets))
