"""Build the offline review page from guarded Godot captures and the shipped music cues."""
import csv
from concurrent.futures import ThreadPoolExecutor
from html import escape
import json
from pathlib import Path
import subprocess
import sys
from PIL import Image

stills, motion = map(Path, sys.argv[1:3])
review = Path(__file__).resolve().parents[1]
media = review / "media"
media.mkdir(exist_ok=True)
game = Path("actual")
music = game / "assets/promotion-ceremony-20261126"

still_report = json.loads((stills / "checks.json").read_text())
motion_report = json.loads((motion / "checks.json").read_text())
assert not still_report["errors"], still_report["errors"]
assert not motion_report["errors"], motion_report["errors"]
jobs = motion_report["promotions"]
assert len(jobs) == 19, jobs

def webp(source, target):
    with Image.open(source) as bitmap:
        bitmap.save(target, lossless=True, method=6)
        if target.stat().st_size >= 200000:
            bitmap.save(target, quality=95, method=6)

def encode(job):
    key = job["key"]
    directory = motion / "movies" / key
    assert len(list(directory.glob("*.png"))) == 71, key
    video = media / f"promotion-{key}.mp4"
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-framerate", "20",
                    "-i", str(directory / "%03d.png"), "-i", str(music / f"rm_promotion_{key}.ogg"),
                    "-map", "0:v", "-map", "1:a", "-threads", "2",
                    "-c:v", "libx264", "-preset", "fast", "-crf", "15", "-pix_fmt", "yuv420p",
                    "-c:a", "aac", "-b:a", "128k", "-af", "volume=0.5",
                    "-movflags", "+faststart", str(video)], check=True)
    webp(directory / "027.png", media / f"promotion-{key}.webp")
    print("Encoded", key, flush=True)

sections = [
    (1, "圣剑回血与装备说明", "圣剑在己方阶段开始时恢复 3 点生命，最多恢复到生命上限。", [
        ("01-holy-sword", "装备说明")]),
    (2, "固守的临时物防", "洛德原地待机后，角色详情在物防数值右侧单独显示绿色 +2。", [
        ("02-hold-defence", "固守生效时的角色详情")]),
    (3, "防卫首领的投枪", "首领举枪、从手边释放，投枪飞向罗恩并只结算一次命中，首领随后收势。", [
        ("03-javelin-windup", "举枪"), ("03-javelin-release", "出手"),
        ("03-javelin-approach", "飞抵目标"), ("03-javelin-hit", "命中结算")]),
    (4, "海灯岛的两座泉水", "沿用第一章的井石色调，蓝泉用于提升抗性，青泉用于救治。", [
        ("04-springs", "救治泉"), ("04-resistance-spring", "抗性泉")]),
    (5, "泉水左侧通行", "从救治泉前向左输入，角色走到训练台下方的石地。", [
        ("05-walk-left", "左移后的位置")]),
    (6, "卡洛的剑士发型", "保留佣兵的深色侧分和鬓发，进阶后使用现有剑士装备。", [
        ("06-swordsman", "佣兵与剑士对照")]),
    (7, "职业进阶演出", "选择职业播放约 3.5 秒的实录。19 条含配乐的预览覆盖全部进阶目标及两位主角的剧情进阶。", []),
    (8, "进阶列表肖像", "当前选中与未选中的列表行均在左侧显示对应同伴的肖像。", [
        ("08-portraits", "职业进阶名单")]),
    (9, "海灯岛留守骑士", "地图上的值守骑士与对话肖像都换为蓝饰钢盔和盔甲造型。", [
        ("09-lighthouse-knight", "地图立绘与对话肖像")]),
    (10, "训练台菜单", "训练台只显示「职业进阶」和「离开」。", [
        ("10-training-platform", "训练台菜单")]),
    (11, "训练次数红点", "有可用补练次数时显示红点，用完后自动消失。", [
        ("11-training-available", "剩余 2 次"), ("11-training-exhausted", "剩余 0 次")]),
]

for _, _, _, figures in sections:
    for key, _ in figures:
        webp(stills / (key + ".png"), media / (key + ".webp"))

with ThreadPoolExecutor(max_workers=3) as pool:
    list(pool.map(encode, jobs))

def video_selector():
    options = "".join(f'<option value="{job["key"]}"{" selected" if job["key"] == "9" else ""}>'
                      f'{escape(job["source"])} → {escape(job["destination"])} · {escape(job["name"])}</option>'
                      for job in jobs)
    return f'''<label for="career">进阶路线</label>
<select id="career">{options}</select>
<video id="clip" controls playsinline preload="metadata" src="media/promotion-9.mp4"
       poster="media/promotion-9.webp" aria-label="职业进阶实录"></video>
<p class="download"><a id="direct" href="media/promotion-9.mp4">打开 MP4</a></p>'''

body = []
for number, title, note, figures in sections:
    captures = "".join(f'<figure><a href="media/{key}.webp"><img loading="lazy" width="1278" height="590" '
                       f'src="media/{key}.webp" alt="{escape(caption)}"></a><figcaption>{escape(caption)}</figcaption></figure>'
                       for key, caption in figures)
    content = video_selector() if number == 7 else f'<div class="captures{" paired" if len(figures)>1 else ""}">{captures}</div>'
    body.append(f'<section id="item-{number}"><h2>{number} · {title}</h2><p>{note}</p>{content}</section>')
navigation = "".join(f'<a href="#item-{number}">{number} {title}</a>' for number, title, *_ in sections)
(review / "index.html").write_text('''<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>11 月 26 日 · 游戏改动预览</title>
<style>
:root{color-scheme:dark;background:#0d1723;color:#edf2fa;font-family:system-ui,-apple-system,"PingFang SC",sans-serif;line-height:1.6}
body{margin:0}header{background:#17283b;border-bottom:1px solid #3d566e}header div,main{max-width:1120px;margin:auto;padding:24px clamp(14px,4vw,36px)}
h1{font-size:clamp(24px,4vw,38px);margin:0}h2{font-size:22px;margin:0 0 6px;color:#d5e8ff}p{margin:0 0 16px;color:#b8cce0}
header p{margin:8px 0 16px}nav{display:flex;flex-wrap:wrap;gap:7px 10px}a{color:#bcdcff}nav a{font-size:14px;text-decoration:none;background:#263b51;border-radius:6px;padding:4px 10px}
a:hover{text-decoration:underline}section{margin:0 0 24px;padding:clamp(12px,2.4vw,22px);background:#142334;border:1px solid #30485d;border-radius:10px;scroll-margin-top:12px}
.captures{display:grid;gap:14px}.paired{grid-template-columns:repeat(2,minmax(0,1fr))}
figure{margin:0}img,video{display:block;width:100%;height:auto;background:#0d1723;border-radius:4px}
img{aspect-ratio:1278/590}figcaption,.download{font-size:14px;color:#b8cce0;margin-top:5px}
select{display:inline-block;margin:0 0 12px 8px;max-width:min(420px,100%);font:inherit;background:#263b51;color:#f4f7fb;padding:5px 8px;border:1px solid #7490ac;border-radius:5px}
@media(max-width:720px){.paired{grid-template-columns:1fr}header div,main{padding-left:12px;padding-right:12px}}
</style>
</head>
<body><header><div><h1>11 月 26 日 · 游戏改动预览</h1>
<p>以下为 Godot 后台渲染的手机布局，使用独立验收存档。点击截图可查看原尺寸。</p>
<nav aria-label="改动目录">''' + navigation + '''</nav></div></header>
<main>''' + "\n".join(body) + '''</main>
<script>
const career = document.getElementById("career")
const clip = document.getElementById("clip")
const direct = document.getElementById("direct")
career.addEventListener("change", () => {
  const source = "media/promotion-" + career.value
  clip.pause()
  clip.poster = source + ".webp"
  clip.src = source + ".mp4"
  direct.href = clip.src
  clip.load()
})
</script></body></html>
''', encoding="utf-8")

with (review / "asset-sizes.csv").open("w", newline="", encoding="utf-8-sig") as file:
    table = csv.writer(file)
    table.writerow(["用途", "文件", "像素宽", "像素高", "实际字节", "备注"])
    for root, use in [(game / "assets/h25-20261126", "游戏位图"),
                      (music, "进阶像素特效图集"), (media, "游戏预览")]:
        for asset in sorted(root.iterdir()):
            if asset.suffix not in (".png", ".webp"):
                continue
            with Image.open(asset) as bitmap:
                detail = ""
                if "swordsman" in asset.name:
                    detail = "完整 25 帧角色图集，保留 4 倍原始格栅和所有战斗帧编号"
                elif asset.name == "rune-circle.png" and asset.stat().st_size >= 200000:
                    detail = "64 帧术法转场图集，保留符文与透明边缘"
                elif asset.stat().st_size >= 200000:
                    detail = "保留实际截图尺寸及像素文字清晰度"
                table.writerow([use, asset, bitmap.width, bitmap.height, asset.stat().st_size, detail])

(review / "checks.json").write_text(json.dumps(
    {"screens": still_report, "ceremonies": motion_report, "source": "guarded Godot mobile viewport"},
    ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
