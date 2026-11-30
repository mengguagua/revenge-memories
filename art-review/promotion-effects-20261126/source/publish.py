"""Publish the guarded Godot captures, with the ceremony audio used in game."""
from concurrent.futures import ThreadPoolExecutor
from html import escape
from pathlib import Path
from PIL import Image
import csv
import json
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
capture = Path(sys.argv[1])
runtime = Path("actual/assets/promotion-ceremony-20261126")
media = root / "media"
media.mkdir(exist_ok=True)
report = json.loads((capture / "checks.json").read_text())
assert report["errors"] == [], report["errors"]
jobs = report["promotions"]
assert len(jobs) == 19 and len({entry["key"] for entry in jobs}) == 19

badges = {
    "world-map-menu": "大地图打开菜单，部队整备右上角显示红点",
    "world-map-camp": "大地图部队整备中，战术补练剩余两次",
    "world-map": "大地图关闭菜单",
    "world-map-exhausted": "补练用完后打开大地图菜单",
    "small-map-menu": "小地图打开菜单",
    "small-map-camp": "小地图部队整备，剩余次数仍可查看",
}

def webp(src, dest):
    with Image.open(src) as bitmap:
        bitmap.save(dest, lossless=True, method=6)
        if dest.stat().st_size >= 200_000:
            bitmap.save(dest, method=6, quality=95)

def video(job):
    key = job["key"]
    inputs = capture / "movies" / key
    assert len(list(inputs.glob("*.png"))) == 71, key
    out = media / f"promotion-{key}.mp4"
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
         "-framerate", "20", "-i", str(inputs / "%03d.png"),
         "-i", str(runtime / f"rm_promotion_{key}.ogg"),
         "-map", "0:v", "-map", "1:a", "-af", "volume=0.5",
         "-threads", "2", "-c:v", "libx264", "-preset", "fast", "-crf", "15",
         "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k",
         "-movflags", "+faststart", str(out)], check=True,
    )
    frame = "027.png" if key == "2" else "029.png"
    webp(inputs / frame, media / f"promotion-{key}.webp")

# The red centre of the exact badge bitmap is intentionally unique in these captures.
for name in (*badges, "small-map"):
    source = capture / f"{name}.png"
    with Image.open(source) as bitmap:
        count = sum(px == (229, 53, 70) for px in bitmap.convert("RGB").getdata())
    visible = name in ("world-map-menu", "world-map-camp")
    assert (count > 0) == visible, (name, count)
    if name in badges:
        webp(source, media / f"{name}.webp")

with ThreadPoolExecutor(max_workers=3) as pool:
    list(pool.map(video, jobs))

options = "".join(
    f'<option value="{job["key"]}"{" selected" if job["key"]=="2" else ""}>'
    f'{escape(job["source"])} → {escape(job["destination"])} · {escape(job["name"])}</option>'
    for job in jobs
)
pictures = "".join(
    f'<figure><a href="media/{name}.webp"><img loading="lazy" width="1278" height="590" '
    f'src="media/{name}.webp" alt="{escape(title)}"></a><figcaption>{escape(title)}</figcaption></figure>'
    for name, title in badges.items()
)
motifs = json.dumps({job["key"]:job["motif"] for job in jobs}, ensure_ascii=False)

html = """<!doctype html>
<html lang="zh-CN"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>职业进阶特效与菜单红点 · 11 月 26 日</title>
<style>
:root{color-scheme:dark;background:#0d1723;color:#edf2fa;font-family:system-ui,-apple-system,"PingFang SC",sans-serif;line-height:1.6}
body{margin:0}header{background:#17283b;border-bottom:1px solid #3d566e}header div,main{max-width:1080px;margin:auto;padding:22px clamp(12px,4vw,34px)}
h1{font-size:clamp(24px,4vw,36px);margin:0}h2{font-size:21px;margin:0 0 8px;color:#d5e8ff}p{margin:5px 0 15px;color:#b8cce0}
section{margin:0 0 24px;padding:clamp(12px,2.4vw,22px);background:#142334;border:1px solid #30485d;border-radius:10px}
a{color:#bddfff}.captures{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}figure{margin:0}
img,video{display:block;width:100%;height:auto;aspect-ratio:1278/590;background:#0d1723;border-radius:4px}
figcaption{color:#b8cce0;margin-top:5px;font-size:14px}
select{font:inherit;margin-left:8px;max-width:min(390px,100%);padding:5px 8px;background:#263b51;color:#f4f7fb;border:1px solid #7490ac;border-radius:5px}
@media(max-width:650px){.captures{grid-template-columns:1fr}select{margin:6px 0;display:block}}
</style>
</head><body>
<header><div><h1>职业进阶特效与菜单红点</h1><p>11 月 26 日修订。画面为 Godot 后台运行的手机布局。</p></div></header>
<main>
<section id="promotion"><h2>职业进阶动画</h2>
<label for="job">选择进阶路线</label><select id="job">__OPTIONS__</select>
<p id="motif">重踏落地，肩甲与枪刃依次反光</p>
<video controls playsinline preload="metadata" id="video" src="media/promotion-2.mp4" poster="media/promotion-2.webp" aria-label="带配乐的职业进阶实录"></video>
<p><a id="download" href="media/promotion-2.mp4">打开当前 MP4</a></p>
</section>
<section id="training"><h2>战术补练红点</h2>
<div class="captures">__PICTURES__</div>
</section>
</main>
<script>
const description = __MOTIFS__;
const selection = document.getElementById("job");
const video = document.getElementById("video");
const text = document.getElementById("motif");
const download = document.getElementById("download");
selection.addEventListener("change", () => {
  const root = "media/promotion-" + selection.value;
  video.pause();
  video.src = root + ".mp4";
  video.poster = root + ".webp";
  download.href = video.src;
  text.textContent = description[selection.value];
  video.load();
});
</script>
</body></html>
"""
(root / "index.html").write_text(
    html.replace("__OPTIONS__", options).replace("__PICTURES__", pictures).replace("__MOTIFS__", motifs),
    encoding="utf-8",
)
(root / "checks.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

with (root / "asset-sizes.csv").open("w", newline="", encoding="utf-8-sig") as file:
    table = csv.writer(file)
    table.writerow(["用途","文件","宽","高","实际字节","备注"])
    for folder in (runtime / "class-effects", media):
        for image in sorted(p for p in folder.iterdir() if p.suffix in (".png", ".webp")):
            with Image.open(image) as bitmap:
                kind = "原生像素特效图集" if image.suffix == ".png" else "Godot 手机布局截图"
                reason = "保留 24 FPS 淡入淡出和透明度，已无损压缩" if image.stat().st_size > 50_000 and image.suffix == ".png" else ""
                table.writerow([kind,image,bitmap.width,bitmap.height,image.stat().st_size,reason])
print(f"Published {len(jobs)} promotion videos and {len(badges)} badge captures")
