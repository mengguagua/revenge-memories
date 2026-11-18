"""Build the review page from engine captures and normal-input play reports."""
from pathlib import Path
from PIL import Image
import hashlib
import html
import json
import shutil

root = Path(__file__).resolve().parents[2]
out = Path(__file__).resolve().parent
reports = root / "actual/reports/progression-traits-20261114"
revision = out / "revision-dossier"
media = out / "media"
media.mkdir(exist_ok=True)
data = json.loads((root / "actual/data/progression_traits.json").read_text())
images = []
assets = []

def picture(source, name):
    image = Image.open(source)
    target = media / (name + ".webp")
    image.save(target, format="WEBP", lossless=True, method=6)
    images.append({"name": name, "pixels": list(image.size), "bytes": target.stat().st_size,
                   "source": str(source.relative_to(root)), "format": "WebP lossless"})

for path in sorted(reports.glob("after-*.png")):
    picture(path, path.stem)
for path in sorted((reports / "normal-play").glob("*.png")):
    picture(path, "normal-" + path.stem)
for path in sorted((reports / "battle-ui-review").glob("*.png")):
    picture(path, "map-" + path.stem)
for path in sorted((out / "revision-map-style/before").glob("*.png")):
    picture(path, "map-before-" + path.stem)
for path in sorted((revision / "before").glob("after-*.png")):
    picture(path, "dossier-before-" + path.stem.removeprefix("after-"))
for path in sorted((root / "actual/assets/progression-traits-blue-20261114").rglob("*.png")):
    image = Image.open(path)
    assets.append({"path": str(path.relative_to(root)), "kind": "icon" if "icons" in path.parts else "material",
                   "pixels": list(image.size), "bytes": path.stat().st_size,
                   "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "reused": True})
for node in data.values():
    for choice in node["choices"]:
        choice["preview_icon"] = "icons/" + Path(choice["icon"]).name

sweep = json.loads((reports / "layout-sweep.json").read_text())
rules = json.loads((reports / "rules-checks.json").read_text())
captures = json.loads((reports / "capture-checks.json").read_text())
play = {key: json.loads((reports / "normal-play" / (key + "-result.json")).read_text()) for key in ["pc", "phone"]}
map_review = {key: json.loads((reports / "battle-ui-review" / (key + "-checks.json")).read_text()) for key in ["pc", "phone"]}
reused = json.loads((revision / "reused-assets-before.json").read_text())
unchanged = all(hashlib.sha256((root / item["path"]).read_bytes()).hexdigest() == item["sha256"] for item in reused)
sprite_refs = json.loads((root / "art-review/progression-concepts-20261114/source/reuse-manifest.json").read_text())

css = """
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;background:#0c1529;color:#eaf0ff;font:15px/1.8 system-ui,-apple-system,"PingFang SC",sans-serif}main{max-width:1360px;margin:auto;padding:36px 26px 64px}h1{font-size:32px;line-height:1.4;margin:8px 0}h2{font-size:22px;color:#c7ddff;margin:0 0 12px}h3{font-size:17px;margin:14px 0 6px}p{color:#b4c3dd;margin:10px 0}.eyebrow{font-size:12px;color:#91b8ee;letter-spacing:.12em}.badge{display:inline-block;background:#213a60;color:#d5e6ff;padding:4px 12px;border-radius:16px;margin:8px 8px 8px 0}.panel{background:#132340;padding:24px;margin-top:26px;border-radius:14px;box-shadow:0 12px 30px #0002}.pair,.gameplay{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px;margin-bottom:18px}figure{margin:0;min-width:0}figcaption{font-size:14px;color:#c2d4ef;margin:8px 0}figure a{display:block;background:#091222;border-radius:8px;padding:8px}img{max-width:100%;height:auto;display:block;width:100%;image-rendering:pixelated}button,select{font:inherit;color:#eef4ff;background:#2c4d7c;border:0;border-radius:8px;padding:10px 16px;min-height:44px;cursor:pointer}button:focus-visible,select:focus-visible,a:focus-visible,summary:focus-visible{outline:none;box-shadow:0 0 18px #9dcaff66,0 0 0 4px #9dcaff22}button[aria-pressed=true]{background:#376ec1;box-shadow:inset 0 0 18px #badbff22}.controls{display:flex;gap:10px;flex-wrap:wrap;margin:14px 0}.device[hidden]{display:none}.trait-choices{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px;margin-top:20px}.trait{padding:22px;background:#1a325c;border-radius:10px;text-align:center}.trait h3{color:#d5e4ff;margin:0 0 12px;display:flex;gap:14px;align-items:center;justify-content:center}.trait h3 img{width:48px;height:48px}.trait p{color:#e1ebff}.muted{font-size:13px;color:#9eb2d0}a{color:#a4cdff;text-underline-offset:4px}summary{cursor:pointer;color:#c7ddff;min-height:44px;padding:10px 4px}.table-wrap{overflow:auto}table{width:100%;border-collapse:collapse;font-size:14px}th,td{padding:12px;text-align:left;border-bottom:1px solid #afc9ef22;vertical-align:top}.icon-check{display:flex;gap:14px;flex-wrap:wrap}.icon-check article{display:flex;gap:12px;align-items:center;padding:14px;background:#233b62;border-radius:8px}.icon-check .light{background:#dce5f3}.icon-check img{width:24px;height:24px}.icon-check img.small{width:16px;height:16px}@media(max-width:760px){main{padding:24px 14px 44px}h1{font-size:26px}.panel{padding:16px}.pair,.gameplay,.trait-choices{grid-template-columns:1fr}button,select{max-width:100%}.table-wrap table{min-width:560px}}@media(prefers-reduced-motion:reduce){html{scroll-behavior:auto}}
"""

def pic(name, title):
    label = html.escape(title)
    return f'<figure><figcaption>{label}</figcaption><a href="media/{name}.webp" target="_blank" rel="noopener"><img src="media/{name}.webp" alt="{label}" loading="lazy"></a></figure>'

body = """
<div class="eyebrow">REVENGE & MEMORIES · 2026.11.14 · 方案 1 实装</div>
<h1>角色进阶 · 方案 1 前后对照</h1>
<p>按确认的方案 1 重排界面：共享角色前后展示区、固定属性列、纵向图文特性。角色预览、特性图标与蓝色位图材质直接复用现有素材。</p>
<span class="badge">PC 与手机触控实战通过</span><span class="badge">原角色与图标保留</span><span class="badge">永久选择规则保留</span>
<p class="muted">截图来自实际 Godot 视口，可点击查看原尺寸。手机为本地横屏布局与触控模拟，包含安全区域；本轮未安装或更新手机。</p>
<section class="panel"><h2>修改前 / 方案 1 实装</h2>
<p>预览中恢复兵种名称，属性名称和数值分列对齐。特性选择保留角色与图标；窄屏逐项查看，并显示当前选项序号。</p>
<div class="controls" role="group" aria-label="选择设备">
<button data-device="pc" aria-pressed="true">PC</button><button data-device="narrow" aria-pressed="false">最窄画幅</button><button data-device="compact" aria-pressed="false">手机 1334×750</button><button data-device="wide" aria-pressed="false">手机 2556×1179</button></div>
"""
for key, tag in [("pc", "pc"), ("narrow", "narrow"), ("compact", "phone-1334"), ("wide", "phone-2556")]:
    body += f'<div class="device" id="{key}"' + ("" if key == "pc" else " hidden") + ">"
    for state, label in [("preview", "进阶预览"), ("traits", "特性选择"), ("confirm", "永久选择确认")]:
        body += '<h3>' + label + '</h3><div class="pair">'
        body += pic("dossier-before-" + tag + "-" + state, "修改前 · " + label)
        body += pic("after-" + tag + "-" + state, "方案 1 实装 · " + label)
        body += "</div>"
    body += "</div>"
body += '<p class="muted">针对文字、图标、角色与边框安全区增加运行检查。按钮使用凸起位图，内容区使用深蓝内凹位图；选中与焦点沿用专用选中位图。</p><p><a href="../progression-concepts-20261114/design-1.webp" target="_blank" rel="noopener">查看已确认的方案 1 设计稿</a></p></section>'
body += '<section class="panel"><h2>本次修正 · 战斗地图提示框</h2><p>游斗提示恢复战斗地图原有背景与边框，直接使用“我方回合”提示的同一素材。进阶界面的蓝色材质仅用于进阶与特性说明。</p>'
for key, label in [("pc", "PC"), ("phone", "手机")]:
    body += '<div class="pair">' + pic("map-before-" + key + "-canto-pending", label + " · 修改前") + pic("map-" + key + "-canto-pending", label + " · 恢复战斗原样式") + '</div>'
body += '<details><summary>对照“我方回合”的原有背景</summary><div class="pair">' + pic("map-pc-player-phase", "PC · 我方回合") + pic("map-phone-player-phase", "手机 · 我方回合") + '</div></details></section>'
body += '<section class="panel"><h2>正常操作实战</h2><p>两端均从真实第四章战役记录的隔离副本起步，通过训练台完成卡洛、罗安、兰斯、达恩的进阶和永久特性选择，再进入西、东两场战斗。PC 使用正常键盘事件，手机使用触控按键；未改人物属性、站位、敌人、随机数或胜负。</p><div class="table-wrap"><table><thead><tr><th>验证项</th><th>PC 键盘</th><th>手机触控</th></tr></thead><tbody>'
for key, name, result in [("canto", "游斗", "额外移动后保持已行动，无第二次攻击"), ("crossfire", "协射", "与弓系同伴相邻，在距离 4 正常出手"), ("practice", "临时技巧", "两次命中累计＋2，永久 11 → 有效 13"), ("light", "凝光", "正常选择火球，实际 HP 费用为 0")]:
    body += f'<tr><td>{name}</td><td>{result}</td><td>{result}</td></tr>'
body += '</tbody></table></div>'
body += f'<p class="muted">PC {play["pc"]["inputs"]} 次正常输入，手机 {play["phone"]["inputs"]} 次触控输入。两端西队各推进 6 回合，东队推进至剑士至少累计两次命中；这是针对性实战检查。</p>'
body += '<div class="gameplay">'
for name, title in [("map-pc-canto-pending", "PC · 攻击后进入游斗"), ("map-phone-canto-pending", "手机 · 攻击后进入游斗"), ("normal-pc-crossfire-shot", "PC · 协射额外射程攻击"), ("normal-phone-crossfire-shot", "手机 · 协射额外射程攻击"), ("normal-pc-free-fireball", "PC · 零消耗火球"), ("normal-phone-free-fireball", "手机 · 零消耗火球")]:
    body += pic(name, title)
body += '</div><details><summary>查看真实进阶过程截图</summary>'
for unit, label in [("carlo", "卡洛"), ("roan", "罗安"), ("lance", "兰斯"), ("daan", "达恩")]:
    body += '<div class="pair">' + pic("normal-pc-trait-choice-" + unit, "PC · " + label + "选择特性") + pic("normal-phone-trait-choice-" + unit, "手机 · " + label + "选择特性") + '</div>'
body += '</details><p><a href="../../actual/reports/progression-traits-20261114/normal-play/pc-result.json">PC 输入与结算记录</a> · <a href="../../actual/reports/progression-traits-20261114/normal-play/phone-result.json">手机输入与结算记录</a></p></section>'
body += '<section class="panel"><h2>人物详情 · 保持原布局</h2><p>头像、职业、等级、生命、属性与装备的布局保留；特性名称前继续显示原图标。</p><div class="pair">' + pic("normal-pc-practice-final-status", "PC · 原人物详情") + pic("normal-phone-practice-final-status", "手机 · 同一人物详情") + '</div><h3>已选特性说明页 · 从人物详情内进入</h3><p>这是附加的只读说明页，用于查看特性完整效果。有已选特性的角色：PC 在地图选中角色后按 Tab/A 进入人物详情，再按 Z/Enter/空格确认；手机先点“状态”，再点“确认”。</p><p>在说明页按“返回”回到人物详情，再返回才回到地图。这里无法改选特性。</p><div class="pair">' + pic("normal-pc-practice-final-detail", "PC · 人物详情内确认后打开的特性说明") + pic("normal-phone-practice-final-detail", "手机 · 同一只读特性说明") + '</div></section>'
body += '<section class="panel"><h2>全部特性 · 图文核对</h2><label for="profession">进阶职业：</label><select id="profession">' + "".join(f'<option value="{key}">{html.escape(node["title"])}</option>' for key, node in data.items()) + '</select><div class="trait-choices" id="traits"></div><p class="muted">进阶时永久二选一，选定后不可修改；后续进阶保留之前的特性。此选择器仅用于浏览文案，不操作游戏存档。</p></section>'
body += f'<section class="panel"><h2>间距、资源与规则检查</h2><p>覆盖 6 种原生画幅、{sweep["screens"]} 个特性界面状态，以及 PC 和两种手机尺寸截图。检查文字实际范围、图标、角色、内容安全区和相互重叠；临界宽度单独覆盖。特性规则 {rules["count"]} 项通过。</p><p>首轮发现的窄屏角色与兵种名重叠已修复；只读详情返回行为也已统一。原有角色预览和图标资源哈希保持一致。</p><div class="icon-check">'
for key in ["hold", "guard", "canto", "crossfire", "practice", "light"]:
    for background in ["", "light"]:
        body += f'<article class="{background}"><img src="icons/{key}.png" alt="{key}24像素"><img class="small" src="icons/{key}-small.png" alt="{key}16像素"></article>'
body += '</div><p class="muted">同一原图分别以 24／16 原生像素在深浅底展示，保留透明轮廓。素材未重新生成或重绘。</p><p><a href="verification.json">本轮验证汇总</a> · <a href="assets.json">素材与截图清单</a> · <a href="../../actual/reports/progression-traits-20261114/layout-sweep.json">布局检查</a> · <a href="revision-dossier/design-qa.md">设计还原检查</a></p></section>'
js = """
const data=DATA;
function render(){document.querySelector('#traits').innerHTML=data[document.querySelector('#profession').value].choices.map((c,i)=>`<article class="trait"><h3><img src="${c.preview_icon}" alt="">${i?'B':'A'} · ${c.name}</h3><p>${c.text}</p></article>`).join('')}
document.querySelector('#profession').addEventListener('change',render);render();
document.querySelectorAll('[data-device]').forEach(b=>b.addEventListener('click',()=>{document.querySelectorAll('[data-device]').forEach(x=>x.setAttribute('aria-pressed',String(x===b)));document.querySelectorAll('.device').forEach(x=>x.hidden=x.id!==b.dataset.device)}));
""".replace("DATA", json.dumps(data, ensure_ascii=False))
(out / "index.html").write_text('<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>方案 1 实装 · 角色进阶前后对照</title><style>' + css + '</style></head><body><main>' + body + '</main><script>' + js + '</script></body></html>')
(out / "assets.json").write_text(json.dumps({"runtime": assets, "screenshots": images, "source_sprite_reference": sprite_refs}, ensure_ascii=False, indent=2) + "\n")
summary = {"revision": "selected-dossier", "rules": rules["count"], "rules_passed": rules["passed"],
           "battle_ui_review": {key: {"passed": item["passed"], "inputs": item["inputs"], "checks": item["checks"]} for key, item in map_review.items()},
           "layout_states": sweep["screens"], "layout_errors": sweep["errors"], "input_checks": sweep["inputs"],
           "capture_errors": [item for item in captures if item["errors"]], "reused_assets_unchanged": unchanged,
           "normal_play": {key: {"passed": item["passed"], "inputs": item["inputs"], "observed": item["observed"], "failures": item["failures"], "capture_errors": [shot for shot in item["shots"] if shot["errors"]]} for key, item in play.items()},
           "scope": "PC键盘与手机布局/触控模拟的进阶及四项重点特性定向实战"}
(out / "verification.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n")
assert rules["passed"] and unchanged and not sweep["errors"]
assert all(item["passed"] for item in sweep["inputs"])
assert all(not item["errors"] for item in captures)
assert all(item["passed"] and not item["failures"] and all(not shot["errors"] for shot in item["shots"]) for item in play.values())
assert all(item["passed"] and all(check["passed"] for check in item["checks"]) for item in map_review.values())
print("Updated", out / "index.html", len(assets), "reused assets;", len(images), "captures")
