from pathlib import Path
import json,shutil
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
TMP=Path('/private/tmp/reef-clasp-20261117')
assets=[]
for name in ['pc-map','pc-status','pc-spent','pc-walk','mobile-map','mobile-status','mobile-spent','mobile-walk']:
 im=Image.open(TMP/(name+'.png'));target=ROOT/'media'/(name+'.webp');im.save(target,'WEBP',lossless=True,method=4)
 assets.append({'path':'media/'+target.name,'pixels':list(im.size),'bytes':target.stat().st_size,'purpose':'Actual Godot viewport screenshot; no crop, resize or image retouching'})
for name in ['logic.json','visual.json']:shutil.copy2(TMP/name,ROOT/name)
(ROOT/'assets.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2)+'\n')
sections=[]
for key,title,desc in [('map','原始站位 · 红紫斑驳配色','F23_e4 位于 (13,10)。画面中央的红紫魔物是特殊剧情单位，其余普通魔物保留原配色。'),('status','属性确认','5级，生命34/34，攻击10、技巧4、速度3、幸运0、物防3、魔防0、移动4，其它属性均保持当前值。'),('walk','移动姿势','同一套地图移动帧，保持原轮廓、透明边缘和落脚位置。'),('spent','行动后配色','行动后整体略暗，保留红紫斑驳特征。')]:
 images=''.join(f'<figure data-device="{device}"><a href="media/{device}-{key}.webp" target="_blank" rel="noopener"><img src="media/{device}-{key}.webp" alt="{title} · {device}" loading="lazy"></a><figcaption>{"移动端横屏" if device=="mobile" else "PC"} · 点击查看原始游戏像素</figcaption></figure>' for device in ['mobile','pc'])
 sections.append(f'<section id="{key}"><h2>{title}</h2><p>{desc}</p>{images}</section>')
page='''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>F23_e4 · 特殊魔物地图截图</title><style>
:root{color-scheme:dark;font-family:system-ui,-apple-system,"PingFang SC",sans-serif;background:#101d27;color:#e2ebe4}*{box-sizing:border-box}body{margin:0}main{max-width:1360px;margin:auto;padding:24px}h1{font-size:clamp(23px,4vw,36px);margin:10px 0 14px}h2{font-size:22px;margin:0 0 12px}p{color:#b9cbd0;line-height:1.8;margin:8px 0 18px}small{color:#9bb4b9}a{color:#e7cc98;text-underline-offset:4px}button,nav a{background:#29434f;padding:12px 20px;border-radius:10px;border:0;color:#e4e9df;text-decoration:none;font:inherit;box-shadow:0 3px 8px #09121a80;cursor:pointer}button.active{background:#596451;box-shadow:0 0 16px #b6a4bb66;color:#fff0d1}button:focus-visible,a:focus-visible{outline:0;box-shadow:0 0 0 5px #bfa4c766}.controls,nav{display:flex;flex-wrap:wrap;gap:12px;margin:20px 0}section{background:#1b2e3b;padding:22px;border-radius:14px;margin:24px 0}figure{margin:0;overflow:hidden;background:#0d1720;border-radius:12px}figure[hidden]{display:none}img{width:100%;height:auto;display:block;image-rendering:pixelated}figcaption{padding:14px 18px;color:#b5c8cb;line-height:1.7}footer{font-size:14px;color:#98b0b5;line-height:1.8;padding:10px 0 28px}@media(max-width:640px){main{padding:14px}section{padding:16px}h2{font-size:20px}button,nav a{padding:10px 14px}}
</style><main><small>F23「礁岛登岸」· 2026-11-17</small><h1>戴铁扣的魔物 · 地图形象确认</h1><p>仅 F23_e4 初始生命从25提升到34；其它属性和初始坐标不变。红紫斑驳配色使用原有地图动作与轮廓。以下均为游戏实际渲染截图，预览状态与玩家存档分开。</p><div class="controls"><button data-choice="mobile">移动端</button><button data-choice="pc">PC</button></div><nav><a href="#map">地图形象</a><a href="#status">属性面板</a><a href="#walk">移动姿势</a><a href="#spent">行动后</a></nav>'''
page+=''.join(sections)
page+='''<footer>44项本次定向检查＋149项 F23 关联检查通过；8张 PC／移动端实际渲染截图未发现布局错误。原始素材与全套动作轮廓未改动，旧记录保留受伤与阵亡状态。<br><a href="logic.json">逻辑检查</a> · <a href="visual.json">截图记录</a> · <a href="assets.json">截图尺寸与体积</a></footer></main><script>
function choose(device){device=device==='pc'?'pc':'mobile';document.querySelectorAll('[data-device]').forEach(x=>x.hidden=x.dataset.device!==device);document.querySelectorAll('[data-choice]').forEach(x=>{x.classList.toggle('active',x.dataset.choice===device);x.setAttribute('aria-pressed',x.dataset.choice===device)});const url=new URL(location.href);url.searchParams.set('device',device);history.replaceState({},'',url)}document.querySelectorAll('[data-choice]').forEach(x=>x.addEventListener('click',()=>choose(x.dataset.choice)));choose(new URL(location.href).searchParams.get('device'));
</script></html>'''
(ROOT/'index.html').write_text(page)
print('Built 8 native screenshots, largest:',max(x['bytes'] for x in assets))
