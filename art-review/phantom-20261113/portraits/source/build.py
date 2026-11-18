from pathlib import Path
import json, html
from PIL import Image

root=Path(__file__).resolve().parents[1]; project=root.parents[2]
data=json.loads((root/'assets.json').read_text())
report=json.loads((project/'actual/reports/phantom-20261113/portraits.json').read_text())
assert report['passed'] and report['source_unchanged'] and report['normal_portrait_unchanged']
media=root/'media';media.mkdir(exist_ok=True)
names={r['class_id']:r['profession'] for r in report['records']}
traits={1:'低冠骑兵盔与骑乘披肩',6:'圆顶步兵盔与简洁鼻梁护甲',8:'斜面护颊、皮甲与剑柄',12:'轻盔、围巾与箭袋',3:'轻型羽饰盔与白色颈甲',4:'尖顶脊盔与分层骑甲',2:'平顶重盔与厚重护肩',9:'锐角面甲、短冠与佩剑',13:'单侧羽饰、皮质护肩与箭袋',5:'隼喙面甲、羽翼盔饰与羽形护肩',7:'双束高冠与宽大骑士肩甲',22:'垛口形额甲与层叠重肩甲',10:'月牙冠饰与双剑',20:'箭羽冠饰、骑甲与长弓'}
for row in data:
    row['name']=names[row['id']];row['trait']=traits[row['id']]
    row['image']='../../../actual/assets/phantom-portraits-20261113/class-%d.png'%row['id']
    row['before']='media/class-%d-before.webp'%row['id'];row['after']='media/class-%d-after.webp'%row['id']
    for stage in ['before','after']:
        src=Path('/private/tmp/phantom-portraits-20261113')/f'class-{row["id"]}-{stage}.png'
        out=root/row[stage];Image.open(src).save(out,format='WEBP',lossless=True,method=6)
        row[stage+'_bytes']=out.stat().st_size
(root/'assets.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
buttons=''.join(f'<button type="button" data-id="{r["id"]}" aria-pressed="{str(r["id"]==5).lower()}">{html.escape(r["name"])}</button>' for r in data)
cards=''.join(f'<article class="portrait-card"><h3>{html.escape(r["name"])}</h3><button class="portrait-pick" data-id="{r["id"]}" aria-label="查看{html.escape(r["name"])}实机对照"><img src="{r["image"]}" width="144" height="144" alt="{html.escape(r["name"])}专属幻影肖像"></button><div class="native"><img src="{r["image"]}" width="48" height="48" alt="原生48像素"><span>原生 1×<br>上方为 3×</span></div><p>{html.escape(r["trait"])}</p></article>' for r in data)
page='''<!doctype html>
<html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>幻影肖像 · 14种职业实机对照</title>
<style>
:root{color-scheme:dark;--bg:#101e27;--panel:#223842;--text:#eeeede;--muted:#b7cad0;--gold:#e7c997}*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.7 -apple-system,BlinkMacSystemFont,"PingFang SC",sans-serif}main{max-width:1400px;margin:auto;padding:30px clamp(16px,4vw,46px) 64px}header{padding:28px 32px;border-radius:18px;background:linear-gradient(110deg,#304b57,#1c303b);margin-bottom:24px}.eyebrow{color:var(--gold);font-size:12px;letter-spacing:.1em}h1{font-size:clamp(27px,4vw,42px);line-height:1.3;margin:7px 0 12px}p{margin:0;color:var(--muted)}a{color:var(--gold)}button{border:0;border-radius:9px;color:var(--text);background:var(--panel);font:inherit;cursor:pointer;padding:11px 18px;min-height:44px;text-align:center}button:hover{background:#3a5660}button[aria-pressed=true]{background:var(--gold);color:#1a2c32;font-weight:650}button:focus-visible,a:focus-visible{outline:0;box-shadow:0 0 10px 4px #e7c99780}.chooser{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:25px}.heading{display:flex;align-items:center;gap:18px;margin-bottom:18px;background:#1b303b;border-radius:12px;padding:18px 22px}.heading img{width:96px;height:96px;image-rendering:pixelated}.heading h2{margin:0 0 6px;font-size:26px}.compare{display:grid;grid-template-columns:1fr 1fr;gap:18px}.capture{margin:0;background:var(--panel);border-radius:13px;overflow:hidden}.capture figcaption{padding:13px 19px;color:var(--text);font-weight:600}.capture img{display:block;width:100%;image-rendering:pixelated}.note{font-size:13px;margin-top:13px}.section-title{margin:35px 0 16px;font-size:25px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:14px}.portrait-card{padding:22px;background:var(--panel);border-radius:13px}.portrait-card h3{margin:0 0 15px;color:var(--gold);font-size:18px}.portrait-pick{background:transparent;display:block;min-height:0;padding:0;border-radius:0}.portrait-pick img{display:block;image-rendering:pixelated}.portrait-pick:hover{background:transparent;filter:brightness(1.08)}.native{display:flex;align-items:center;gap:14px;margin:15px 0 12px}.native img{image-rendering:pixelated}.native span{font-size:12px;color:var(--muted)}.portrait-card p{font-size:13px}details{margin-top:28px;padding:18px 22px;border-radius:12px;background:var(--panel);color:var(--muted)}summary{cursor:pointer;color:var(--text);padding:4px}details p{font-size:13px;margin-top:12px}.footer{margin-top:25px;font-size:14px}@media(max-width:750px){main{padding-top:16px}header{padding:23px}.compare{grid-template-columns:1fr}.chooser button{flex:1 1 90px}.heading{padding:16px;gap:14px}.heading h2{font-size:23px}.heading img{width:72px;height:72px}.grid{grid-template-columns:repeat(auto-fit,minmax(215px,1fr))}}
</style><main><header><div class="eyebrow">已接入当前工程 · 2026.11.13</div><h1>14种职业，各有自己的幻影肖像</h1><p>统一戴头盔、遮住人脸，以青灰钢甲、暗色面罩和微弱青色眼光辨识幻影。不同职业使用不同盔形、护肩与装备轮廓，覆盖全部基础、进阶和终阶职业。</p></header>
<nav class="chooser" aria-label="选择幻影职业">__BUTTONS__</nav>
<section class="heading"><img id="selected-face" width="96" height="96" alt="当前幻影肖像"><div><h2 id="selected-name"></h2><p id="selected-trait"></p></div></section>
<div class="compare"><figure class="capture"><figcaption>修改前 · 共用普通部队肖像</figcaption><a id="before-link"><img id="before" alt="更换前的实机状态页"></a></figure><figure class="capture"><figcaption>修改后 · 职业专属幻影肖像</figcaption><a id="after-link"><img id="after" alt="更换后的实机状态页"></a></figure></div>
<p class="note">点击职业切换两侧实机图，点击截图可查看原尺寸。两侧为同一状态页、相同数值与地图；仅肖像查找方式不同。截图由Godot后台渲染，使用1334×750手机布局。</p>
<h2 class="section-title">全部肖像 · 原生1×与手机布局3×</h2><div class="grid">__CARDS__</div>
<details><summary>接入与检查记录</summary><p>14种职业均通过当前游戏状态页打开检查：资源路径与职业一一对应，原生48×48、每张24色，无重复肖像；普通队员肖像保持原样。状态页没有新增控件，画面和内容安全间距检查通过。</p><p>职业展示使用同一真实F32已召唤检查点的受控职业场景，按当前幻影规则生成各职业1级数值，再以正常状态页按键打开。对照前一侧仅使用旧肖像查找规则；没有改写存档、人物动画或战斗规则。</p><p>使用内置image_gen分别生成14张像素设计源图，原图离线保留在source目录；运行版本按原生格整理为48×48、限制24色并无损压缩。<a href="assets.json">运行资源、尺寸与体积记录</a> · <a href="source/generation.json">生成提示词与源图记录</a> · <a href="../../../actual/reports/phantom-20261113/portraits.json">14职业实机检查结果</a></p></details>
<p class="footer"><a href="../index.html">返回幻影规则与两轮试玩预览</a></p></main>
<script>const portraits=__DATA__;function select(id){const r=portraits.find(r=>r.id===id);document.querySelector('#selected-face').src=r.image;document.querySelector('#selected-name').textContent=r.name+' · 幻影';document.querySelector('#selected-trait').textContent=r.trait;for(const stage of ['before','after']){document.querySelector('#'+stage).src=r[stage];document.querySelector('#'+stage+'-link').href=r[stage]}document.querySelectorAll('.chooser button').forEach(b=>b.setAttribute('aria-pressed',String(Number(b.dataset.id)===id)))}document.querySelectorAll('[data-id]').forEach(b=>b.onclick=()=>{select(Number(b.dataset.id));if(b.classList.contains('portrait-pick'))document.querySelector('.heading').scrollIntoView({block:'start',behavior:'smooth'})});select(5);</script></html>
'''
page=page.replace('__BUTTONS__',buttons).replace('__CARDS__',cards).replace('__DATA__',json.dumps(data,ensure_ascii=False))
(root/'index.html').write_text(page)
# The parent rules preview now uses the latest real status screenshot.
parent=root.parent/'index.html';s=parent.read_text()
link='<p class="caption"><a href="portraits/index.html">新增：查看14种职业的幻影肖像与实机前后对照</a></p>'
if link not in s:s=s.replace('<nav class="tabs"',link+'\n<nav class="tabs"',1)
s=s.replace('href="media/rank3-capacity-falcon.webp"','href="portraits/media/class-5-after.webp"').replace('src="media/rank3-capacity-falcon.webp"','src="portraits/media/class-5-after.webp"')
parent.write_text(s)
print('Portrait comparison page,28 Godot screenshots and parent preview updated.')
