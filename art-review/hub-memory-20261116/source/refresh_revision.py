import concurrent.futures
import json
import re
import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "preview"
SRC = Path("/private/tmp/hub-memory-refine-20261116")
MEDIA = OUT / "comparison"
reader = json.loads((SRC / "reader.json").read_text())
extras = json.loads((SRC / "extras-checks.json").read_text())
assert not extras["errors"]


def convert(job):
    source, target = job
    with Image.open(source) as im:
        im.save(target, lossless=True, method=4)


jobs = []
for profile in ["mobile", "pc"]:
    for state in ["before", "after"]:
        for name in ["H23", "H04", "H22", "sailor", "reef"]:
            file = f"{profile}-{state}-{name}"
            jobs.append((SRC / f"{file}.png", MEDIA / f"{file}.webp"))
    for name in ["trait-finished", "last-page", "continue", "directory"]:
        file = f"{profile}-after-{name}"
        jobs.append((SRC / f"{file}.png", MEDIA / f"{file}.webp"))
    for code in ["D00", "F22"]:
        e = next(e for e in reader["entries"] if e["code"] == code)
        pages = reader["profiles"][profile]["stories"][e["id"]]["chapter2"]
        shutil.copy2(OUT / "reader-media" / pages[0]["file"], MEDIA / f"{profile}-after-book-{code}.webp")
        if code == "D00":
            shutil.copy2(OUT / "reader-media" / pages[-1]["file"], MEDIA / f"{profile}-after-redacted.webp")
for profile, root_profile in [("mobile", "wide"), ("compact", "compact")]:
    for source, target in [("H23", "hub"), ("sailor", "sailor"), ("reef", "reef-water-a"), ("reef", "reef-water-b")]:
        jobs.append((SRC / f"{profile}-after-{source}.png", OUT / f"{root_profile}-{target}.webp"))
    if profile == "mobile":
        for code in ["D00", "H01", "F22"]:
            e = next(e for e in reader["entries"] if e["code"] == code)
            pages = reader["profiles"][profile]["stories"][e["id"]]["chapter2"]
            shutil.copy2(OUT / "reader-media" / pages[0]["file"], OUT / f"wide-book-{code}.webp")
            if code == "D00":shutil.copy2(OUT / "reader-media" / pages[-1]["file"], OUT / "wide-book-redacted.webp")
        jobs.append((SRC / "mobile-after-directory.png", OUT / "wide-catalog.webp"))
    else:
        for code in ["D00", "H01", "F22"]:jobs.append((SRC / f"compact-after-book-{code}.png", OUT / f"compact-book-{code}.webp"))
        jobs.extend([(SRC / "compact-after-redacted.png", OUT / "compact-book-redacted.webp"), (SRC / "compact-after-directory.png", OUT / "compact-catalog.webp")])
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(convert, jobs))
for profile in ["mobile", "pc"]:
    frames = [Image.open(SRC / f"{profile}-world-frame-{i:02}.png").convert("RGB") for i in range(32)]
    frames[0].save(MEDIA / f"{profile}-world-loop.webp", save_all=True, append_images=frames[1:], duration=250, loop=0, lossless=True, method=4)
    for frame in frames:frame.close()
shutil.copy2(MEDIA / "mobile-world-loop.webp", OUT / "world-loop.webp")
shutil.copy2(SRC / "extras-checks.json", OUT / "revision-extras.json")
shutil.copy2(SRC / "turns.log", OUT / "turns-checks.log")

page = OUT / "comparisons.html"
text = page.read_text()
match = re.search(r'(<script id="cards-data" type="application/json">)(.*?)(</script>)', text, re.S)
cards = json.loads(match[2])
updates = {
    "sailor": ("上一版船员体型明显大于主角。", "普通船员缩小到16像素逻辑框，足点仍落在原格子；老年男舵手头像及本人交互保留。"),
    "H23": ("上一版替换了职业角色的形象，普通船员也偏大。", "洛德恢复原重装兵待机，保留向左的位置调整；普通船员与主角体型协调。"),
    "H04": ("上一版将兰斯的职业待机替换成新站姿。", "按本次反馈恢复已确认的职业待机，职业轮廓与武器保持原样。"),
    "H22": ("上一版将医者的职业形象替换成新站姿。", "恢复原疗愈师待机素材，保留已确认的职业形象。"),
    "reef": ("上一版整岛偏沙，铺了容易误解的紫色岩石地块。", "紫色不代表任何规则，已移除；岛内保留绿地，沿岸用低矮自然灰岩和少量沙地表现礁岛。"),
}
for card in cards:
    if card["id"] in updates:
        card["before"], card["after"] = updates[card["id"]]
        card["beforeLabel"] = "修改前 · 上一版预览"
text = text[:match.start(2)] + json.dumps(cards, ensure_ascii=False).replace("</", "<\\/") + text[match.end(2):]
text = text.replace("title.textContent=side==='before'?'修改前 · 旧配置复现':'修改后 · 当前游戏'", "title.textContent=side==='before'?(card.beforeLabel||'修改前 · 旧配置复现'):'修改后 · 当前游戏'")
text = text.replace('<nav><a href="index.html">', '<nav><a href="reader.html">游戏内剧情预览（可翻阅）</a><a href="index.html">', 1)
text = text.replace('修改前在独立临时夹具中还原旧配置／旧流程，用于同场景比较；没有把复现画面标作历史安装包截图。战后站姿复用现行素材，未改动玩家记录。', '人物与礁岛的修改前画面取自上一版配置；其余旧流程在临时夹具中复现。修改后为当前运行结果，未改动玩家记录。')
text = text.replace("profile+'-'+side+'-'+id+'.webp'", "profile+'-'+side+'-'+id+'.webp?v=2'")
page.write_text(text)
index = OUT / "index.html"
text = index.read_text()
text = text.replace('<div class="tabs">', '<div class="tabs"><a href="reader.html" style="padding:9px 17px;background:#6e6146;border-radius:8px">游戏内剧情预览 · 移动端／PC逐页看</a>', 1)
text = text.replace('舵手本人负责交谈，医药车只作布景；洛德放下武器，并向左留出舷边空间。其它战后同伴也改用安静站姿。', '舵手本人负责交谈，医药车只作布景。普通船员体型缩小；洛德等有职业的角色恢复原待机素材，洛德向左的位置调整保留。')
text = text.replace('船上站姿与调整后的位置', '普通船员体型与原职业待机')
text = text.replace('大地图改用沙岸、低矮石礁和正确的岸线过渡，并增加水波和风动。', '大地图保留岛内绿地，以自然灰岩和少量沙地表现礁岸，去掉紫色地块，水波和风动保留。')
text = text.replace('248项逻辑检查', '251项相关逻辑检查')
index.write_text(text)
for folder in [OUT, MEDIA]:
    records = []
    for path in sorted(folder.glob('*.webp')):
        with Image.open(path) as im:
            records.append({"file": path.name, "size": list(im.size), "frames": getattr(im, 'n_frames', 1), "bytes": path.stat().st_size, "quality": "原始显示分辨率，无损WebP"})
    (folder / 'assets.json').write_text(json.dumps(records, ensure_ascii=False, indent=2) + '\n')
print('Updated bodies, profession idle, green reef, root previews and reader entry links')
