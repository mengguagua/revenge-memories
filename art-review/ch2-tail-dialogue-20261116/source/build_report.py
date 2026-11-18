from pathlib import Path
import difflib
import html
import json
import shutil
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
REVIEW = ROOT / 'art-review/ch2-tail-dialogue-20261116'
REPORT = ROOT / 'actual/reports/ch2-tail-dialogue-20261116'
SHOTS = [
    ('pc-f23-opening', 'PC · 先看见岸边持弓的人'),
    ('pc-f23-talk-menu', 'PC · 靠近后选择“对话”'),
    ('pc-f23-first-talk', 'PC · 初谈使用“持弓的渔民”称谓'),
    ('pc-f23-grief', 'PC · 战后艾琳的低落'),
    ('compact-shia-talk', '手机横屏 · 希雅自报姓名'),
    ('compact-pesa-confession', '手机横屏 · 裴萨承认下令'),
    ('compact-mothers-map', '手机横屏 · 母亲的航图'),
    ('wide-shia-talk', '宽屏手机 · 初次结识希雅'),
    ('wide-pesa-confession', '宽屏手机 · 必经临终段'),
    ('wide-mothers-map', '宽屏手机 · 航图与下一程'),
]
(REVIEW / 'media').mkdir(exist_ok=True)
assets = []
for name, caption in SHOTS:
    target = REVIEW / 'media' / (name + '.png')
    shutil.copy2(REPORT / target.name, target)
    with Image.open(target) as im:
        size = list(im.size)
    assets.append({'path': str(target.relative_to(ROOT)), 'purpose': '原生引擎实机截图；' + caption,
                   'pixels': size, 'bytes': target.stat().st_size, 'optimization': 'oxipng无损压缩；未缩放或修改画面'})
(REPORT / 'assets.json').write_text(json.dumps(assets, ensure_ascii=False, indent=2) + '\n')

patch = []
for name in ['main.gd', 'story_hub.gd', 'game_state.gd', 'chapter2_rules.gd', 'late_battle_dialogue.gd',
             'portrait_library.gd', 'campaign_save_validation.gd', '完整台词汇总.md']:
    before = REVIEW / 'source/before' / name
    after = ROOT / ('docs2/' + name if name.endswith('.md') else 'actual/core/' + name)
    patch.extend(difflib.unified_diff(before.read_text().splitlines(True), after.read_text().splitlines(True),
                                    fromfile='before/' + name, tofile=str(after.relative_to(ROOT))))
(REVIEW / 'source/integration.patch').write_text(''.join(patch))

body = '''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>第二章后半段 · 实机台词接入</title><style>
*{box-sizing:border-box}body{margin:0;background:#111c25;color:#e8e3d2;font:16px/1.8 system-ui,-apple-system,"PingFang SC",sans-serif}main{max-width:1300px;margin:auto;padding:36px 24px}h1{font-size:30px;line-height:1.4}h2{font-size:21px;margin-top:32px}p,li{color:#bdcbd2}a{color:#e9d397;text-underline-offset:4px}a:focus-visible{outline:none;box-shadow:0 0 18px #ecd59a66;border-radius:3px}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:22px}.card{background:#21313e;border-radius:10px;overflow:hidden;margin:0}.card img{display:block;width:100%;height:auto;image-rendering:pixelated}.card figcaption{padding:14px 18px}.note{padding:18px 22px;background:#20313c;border-radius:10px}.small{font-size:13px;color:#9cb0bc}summary{cursor:pointer}details{margin-top:24px}@media(max-width:760px){main{padding:24px 14px}.grid{grid-template-columns:1fr}h1{font-size:25px}}
</style><main><p class="small">2026-11-16 · Godot 4.7.1 · 当前工程原生渲染</p><h1>第二章后半段 · 台词已接入</h1>
<p>覆盖H23出航衔接、F23至第二章结束、S22与沿途据点。以下是当前游戏代码的实机截图，供对照画面；剧情试玩请运行游戏工程。</p>
<div class="note"><strong>推荐从H23离开救护栈桥前的存档测起。</strong><ol>
<li>先听出航目的，再进F23。罗恩开场不说话；正式成员走到他相邻格，行动菜单出现“对话”。</li>
<li>分别测试先谈话与跳过初谈。初谈只结识，不招募、不消耗行动；漏谈由战后补介绍。</li>
<li>继续到海灯岛、军港、取回航图和西渡。观察艾琳的情绪逐渐变化；米蕾、莉莎或卡洛不在场时，使用对应分支。</li>
<li>第二章支线仍由玩家决定是否完成；确认西渡后才关闭。已播放的旧存档片段不会强制重播。</li></ol></div>
<h2>已接入的交互</h2><p>罗恩、希雅、旧船员与军港引航者各有首次靠近后的主动交谈。H25首次到访自动连播安置与灯屋居民经历；H26取图后自动交代伤者上船。遗物实际交接后，R05才使用完成承诺的版本。对话读档、战术回溯与重试保留各自的相识状态。</p>
<h2>实机画面</h2><div class="grid">'''
for name, caption in SHOTS:
    body += f'<figure class="card"><a href="media/{name}.png"><img loading="lazy" src="media/{name}.png" alt="{html.escape(caption)}"></a><figcaption>{html.escape(caption)}</figcaption></figure>'
body += '''</div><h2>验证记录</h2><p>203项新流程专项检查、原装备交付13项检查通过。所有分支的1129个原生分页片段已核对，覆盖PC最窄逻辑宽度256、PC横版426，以及手机横屏444、550。两种手机布局均通过实际触屏确认按钮推进。</p>
<p>本轮未进行iPhone安装更新或整章自然战斗通关。D26与第三至第五章台词保持原版；素材没有新增。</p>
<p><a href="../../actual/reports/ch2-tail-dialogue-20261116/checks.json">剧情与状态检查</a> · <a href="../../actual/reports/ch2-tail-dialogue-20261116/capture-checks.json">截图与分页检查</a> · <a href="../../actual/reports/chapter2/equipment-claim-check.json">原装备交付检查</a> · <a href="../../docs2/完整台词汇总.md">完整台词文档</a></p>
<details><summary>旧F22回归用例的存档前提不符</summary><p>该用例预期洛德在[3,17]尚未行动、普通俘虏撤离3人；引用的原存档中，洛德实际已在[3,19]撤离、已行动，撤离记录为4人。原存档自身即不满足断言，因此该用例未通过，未计入本轮通过项。保留原存档与旧测试，未为通过断言改变游戏规则。</p><a href="../../actual/reports/ch2-tail-dialogue-20261116/legacy-fixture-note.json">存档前提记录</a></details>
<p class="small">全部图片经oxipng无损压缩。截图过程使用工程已有的不激活窗口保护；尺寸与字节数见<a href="../../actual/reports/ch2-tail-dialogue-20261116/assets.json">截图清单</a>。</p></main></html>'''
(REVIEW / 'index.html').write_text(body)
print(REVIEW / 'index.html')
print('image bytes:', [a['bytes'] for a in assets])
