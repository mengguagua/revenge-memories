import json, shutil, html
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
PROJECT=ROOT.parents[1]
TMP=Path('/private/tmp/f23-feedback-20261117')
rows=[]
for p in sorted(TMP.glob('*.png')):
 out=ROOT/'media'/p.with_suffix('.webp').name
 im=Image.open(p);im.save(out,'WEBP',lossless=True,method=6)
 rows.append({'file':str(out.relative_to(ROOT)),'pixels':list(im.size),'bytes':out.stat().st_size,'purpose':'PC/mobile native Godot capture; full viewport, no crop or resize'})
asset=PROJECT/'actual/assets/monster-portraits-20261117/bonewalker.png'
shutil.copy2(asset,ROOT/'media/bonewalker.png')
old=ROOT/'source/before-class-17-portrait.png'
shutil.copy2(old,ROOT/'media/bonewalker-before.png')
for p,purpose in [(asset,'Gray skeletal guard portrait, approved battle idle atlas frame reused without redrawing'),(old,'Pre-change pink placeholder portrait retained for comparison')]:
 im=Image.open(p);rows.append({'file':str(p),'pixels':list(im.size),'bytes':p.stat().st_size,'purpose':purpose})
(ROOT/'assets.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
for name in ['logic.json','visual.json','combat-visual.json']:
 shutil.copy2(TMP/name,ROOT/name)
source={'source':'res://assets/character-art-sync-20261024/professions-class-17-enemy-battle.png','frame':[0,0,384,256],'native_density':4,'processing':'Extract approved frame at original logical pixels, trim transparent atlas padding and center in 48x48 transparent canvas; no new drawing or color replacement.','runtime':'res://assets/monster-portraits-20261117/bonewalker.png','pixels':[48,48],'bytes':asset.stat().st_size}
(ROOT/'source/portrait-reuse.json').write_text(json.dumps(source,ensure_ascii=False,indent=2)+'\n')
scenes=[('camp','营地单位移除','罗恩仍守西南沙滩；另一个带剑的营地单位已删除，村民躲在小屋内。'),('opening','开场旁白','“矮墙后伏着”改为“西南的沙滩上，守在小屋外”，与地图位置相符。'),('talk','首次对话','改用“村路北边”“滩边”“小屋”，不再指向不存在的草坡站位。'),('F23_e9','骸卫头像与数值','灰白骨架与现有战斗形象一致。等级3→5、攻击9→10、生命26→28。'),('F23_boss','魔物首领','等级5→7、魔防7→8，攻击11→13、生命29→34。'),('F23_e1','普通蚀躯','等级3→5、攻击9→10、生命23→25；飞行魔物同样增加等级2、攻击1和生命2。')]
sections=[]
for key,title,desc in scenes:
 pairs=[]
 for device in ['pc','mobile']:
  cards=[]
  for phase,label in [('before','修改前 · 旧数据复现'),('after','修改后 · 当前游戏')]:
   path=f'media/{device}-{phase}-{key}.webp'
   cards.append(f'<figure><figcaption>{label}</figcaption><a href="{path}" target="_blank" rel="noopener"><img src="{path}" alt="{html.escape(title)} · {device} · {label}" loading="lazy"></a></figure>')
  pairs.append(f'<div class="pair" data-device="{device}">'+''.join(cards)+'</div>')
 sections.append(f'<section id="{key}"><h2>{title}</h2><p>{desc}</p>'+''.join(pairs)+'</section>')
page='''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>F23 · 礁岛登岸修改对照</title><style>
:root{color-scheme:dark;font-family:system-ui,-apple-system,"PingFang SC",sans-serif;background:#0e1b25;color:#e4eadf}*{box-sizing:border-box}body{margin:0}main{max-width:1480px;margin:auto;padding:24px}h1{font-size:clamp(24px,4vw,38px);margin:8px 0 14px}h2{font-size:24px;margin:0 0 12px}p{line-height:1.8;color:#b9c9cc;margin:8px 0 18px}a{color:#e3ca8d;text-underline-offset:4px}nav{display:flex;gap:12px;flex-wrap:wrap;margin:20px 0}nav a,.toggle{background:#29414e;border-radius:9px;padding:12px 18px;text-decoration:none;box-shadow:0 3px 8px #06111c77}.toggle{border:0;color:inherit;font:inherit;cursor:pointer}.toggle.active{background:#52695f;color:#fff2ce;box-shadow:0 0 16px #a1c8ab55}button:focus-visible,a:focus-visible{outline:0;box-shadow:0 0 0 5px #96b8a866}section{background:#192c38;border-radius:14px;padding:24px;margin:24px 0}.pair{display:grid;grid-template-columns:1fr 1fr;gap:16px}.pair[hidden]{display:none}figure{margin:0;background:#0c1720;border-radius:12px;overflow:hidden}figcaption{padding:14px 18px;line-height:1.6;color:#e4d4ac}figure img{display:block;width:100%;height:auto;image-rendering:pixelated}.checks{display:flex;align-items:center;flex-wrap:wrap;gap:16px}.swatch{display:flex;align-items:center;justify-content:center;width:160px;height:160px;border-radius:12px;background:#263346}.swatch.light{background:#f1e8c7}.swatch img{width:144px;height:144px;image-rendering:pixelated}.swatch.native img{width:48px;height:48px}table{width:100%;border-collapse:collapse;line-height:1.7}td,th{text-align:left;padding:12px 10px;border-bottom:1px solid #40535a}footer{padding:12px 0 32px;color:#99afb5;font-size:14px}small{color:#9bb3bb;line-height:1.7;display:block}.toolbar{display:flex;gap:12px;position:sticky;top:0;background:#0e1b25ed;padding:16px 0;z-index:3}@media(max-width:720px){main{padding:16px}.pair{grid-template-columns:1fr}section{padding:18px}h2{font-size:21px}nav{gap:8px}nav a{padding:10px 12px}th,td{padding:10px 4px;font-size:13px}}
</style><main><small>2026-11-17 · F23「礁岛登岸」</small><h1>站位、头像与敌军数值对照</h1><p>PC 与移动端均为游戏引擎实际渲染。点击截图可查看原始像素画面；手机游戏采用横屏布局。修改前使用保存的旧关卡数据、旧台词与旧头像复现；预览不读取或修改玩家存档。</p><div class="toolbar"><button class="toggle" data-choice="mobile">移动端</button><button class="toggle" data-choice="pc">PC</button></div><nav>'''
page+=''.join(f'<a href="#{k}">{t}</a>' for k,t,d in scenes)
page+='</nav><section id="combat"><h2>骸卫 · 当前战斗画面</h2><p>本关骸卫实际进入普通攻击动画的截图。灰白骨架、蓝灰护具和弯刃与头像采用同一套已验收形象。</p><figure><figcaption>追加截图 · 移动端横屏 · 点击查看原始像素</figcaption><a href="media/mobile-bonewalker-combat.webp" target="_blank" rel="noopener"><img src="media/mobile-bonewalker-combat.webp" alt="骸卫在实际战斗动画中与莉莎交锋"></a></figure></section><section><h2>本关数值</h2><table><thead><tr><th>类型／数量</th><th>等级</th><th>攻击</th><th>生命</th></tr></thead><tbody><tr><td>蚀躯 ×5</td><td>3 → 5</td><td>9 → 10</td><td>23 → 25</td></tr><tr><td>石翼兽 ×3</td><td>3 → 5</td><td>8 → 9</td><td>21 → 23</td></tr><tr><td>骸卫 ×2</td><td>3 → 5</td><td>9 → 10</td><td>26 → 28</td></tr><tr><td>魔物首领 ×1</td><td>5 → 7</td><td>11 → 13</td><td>29 → 34</td></tr></tbody></table><p>首领魔防 7 → 8。清除全部魔物后获胜。罗恩的生死仍决定能否邀请同行；营地不再具有独立耐久和失败判定。</p></section>'
page+=''.join(sections)
page+='''<section><h2>骸卫像素与透明边缘检查</h2><p>直接复用已验收的灰白骨架待机帧，保留原生像素结构。左侧为48像素原生尺寸，其余为3倍显示。</p><div class="checks"><div class="swatch native"><img src="media/bonewalker.png" alt="原生48像素"></div><div class="swatch"><img src="media/bonewalker.png" alt="深色背景3倍"></div><div class="swatch light"><img src="media/bonewalker.png" alt="浅色背景3倍"></div></div></section><footer>验证：149项本次针对性检查＋203项第二章剧情检查通过；25张原生画面布局检查无错误。包含旧存档、受伤／阵亡保留、重复加载、重试和回溯。未进行整关自然通关平衡验收。<p><a href="logic.json">本次检查</a> · <a href="visual.json">画面检查</a> · <a href="assets.json">素材尺寸与体积</a> · <a href="source/portrait-reuse.json">头像来源</a></p></footer></main><script>
const choices=[...document.querySelectorAll('[data-choice]')];function choose(device){device=device==='pc'?'pc':'mobile';document.querySelectorAll('[data-device]').forEach(el=>el.hidden=el.dataset.device!==device);choices.forEach(el=>{el.classList.toggle('active',el.dataset.choice===device);el.setAttribute('aria-pressed',el.dataset.choice===device)});const url=new URL(location.href);url.searchParams.set('device',device);history.replaceState({},'',url)}choices.forEach(el=>el.addEventListener('click',()=>choose(el.dataset.choice)));choose(new URL(location.href).searchParams.get('device'));
</script></html>'''
(ROOT/'index.html').write_text(page)
print('Built',len(rows),'assets; largest viewport',max(r['bytes'] for r in rows if 'media/' in r['file']))
