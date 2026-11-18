from pathlib import Path
from PIL import Image
import json, hashlib, re, shutil

BASE = Path(__file__).resolve().parents[1]
ROOT = BASE.parents[1]
DEST = BASE / 'assets/ui-r4'
DEST.mkdir(parents=True, exist_ok=True)
records = json.loads((BASE / 'assets.json').read_text())
records = [r for r in records if not r['file'].startswith('assets/ui-r4/') and r['file'] not in ['assets/font8.png', 'assets/font12.png']]
assets = {}

def save(im, name, source, purpose):
    path = DEST / name
    im.save(path, **({'lossless': True, 'method': 6} if path.suffix == '.webp' else {'optimize': True}))
    records.append({'file': str(path.relative_to(BASE)), 'source': source, 'purpose': purpose, 'pixels': list(im.size), 'bytes': path.stat().st_size, 'sha256': hashlib.sha256(path.read_bytes()).hexdigest(), 'quality': '复用项目原图/原生像素字形；保留固定尺寸与透明边缘，最近邻还原整数密度。'})
    return 'ui-r4/' + name

def source_image(source, name, purpose, size=None):
    im = Image.open(ROOT / source).convert('RGBA')
    if size:
        im = im.resize(size, Image.Resampling.NEAREST)
    return save(im, name, source, purpose)

source_image('officialWebsite/source/latest-20261113/attack-sword-impact.png', 'runtime-combat.webp', '2026.11.13未改动的真实游戏战斗截图，整数3倍还原', (426, 240))
source_image('art-review/progression-traits-20261114/media/after-pc-technique-status.webp', 'runtime-status.webp', '2026.11.14未改动的真实角色详情截图')
assets['nativeMap'] = source_image('officialWebsite/source/latest-20261113/environment-snow.png', 'map-base.webp', '真实M11地图环境截图；HTML仅叠加可交互的正式角色样例', (426, 240))

for key, source in [('nativeBattleBackground', 'battle-field'), ('health-ally-filled', 'health-ally-filled'), ('health-ally-empty', 'health-ally-empty'), ('health-enemy-filled', 'health-enemy-filled'), ('health-enemy-empty', 'health-enemy-empty')]:
    src = 'actual/assets/campaign-ui/' + source + '.svg'
    # Keep the production SVG untouched; browser decoding preserves its alpha and gradient.
    dest = DEST / (source + '.svg'); shutil.copy2(ROOT / src, dest)
    xml = dest.read_text(); pixels = [int(re.search(k+'="([0-9]+)"', xml).group(1)) for k in ['width', 'height']]
    records.append({'file': str(dest.relative_to(BASE)), 'source': src, 'purpose': '现行游戏原始战斗背景/逐点HP素材，未经重绘或转换', 'pixels': pixels, 'bytes': dest.stat().st_size, 'sha256': hashlib.sha256(dest.read_bytes()).hexdigest(), 'quality': '原始SVG原样复用；由浏览器按游戏原生尺寸渲染。'})
    assets[key] = 'ui-r4/' + dest.name
    failed_png = DEST / (source + '.png')
    if failed_png.exists(): failed_png.unlink()

party = json.loads((ROOT / 'actual/data/party_visuals.json').read_text())
characters = json.loads((ROOT / 'actual/data/campaign.json').read_text())['characters']
armaments = json.loads((ROOT / 'actual/data/story_armaments.json').read_text())['items']
items = json.loads((ROOT / 'actual/data/legacy/rules_full.json').read_text())['items']
units = {}
for name in ['hunapu', 'daan', 'lance', 'roan', 'mireille', 'otto']:
    unit = characters[name]
    cid = str(unit['class_id'])
    spec = party.get('actor_maps', {}).get(name, {}).get(cid, {}).get('map') or party['classes'][cid]['map']
    src = 'actual/' + spec['path'].replace('res://', '')
    original = Image.open(ROOT / src).convert('RGBA')
    w, h = spec['frame_size']
    im = original.crop((0, 0, w, h)).resize((24, 24), Image.Resampling.NEAREST)
    assets['map-' + name] = save(im, 'map-' + name + '.png', src, name + '正式身份地图精灵的原生静止帧')
    held = unit.get('item_id', 0)
    item = armaments.get(str(held), {}) if held else {}
    if not item and held and isinstance(items, list) and held < len(items):
        item = items[held]
    weapon = item.get('name_zh') or ('普通弓' if cid == '12' else '普通枪' if cid in ['1', '6'] else '恢复' if name == 'mireille' else '普通剑')
    units[name] = {k: unit.get(k, 0) for k in ['level', 'exp', 'strength', 'skill', 'speed', 'luck', 'defence', 'resistance', 'move']}
    units[name].update(weapon=weapon, reach='1-3' if cid == '12' else '1')

# Preserve all UI text at original source glyph density. Refresh only font subsets.
chars = sorted(set((BASE / 'app.js').read_text() + (BASE / 'r4.js').read_text() + (BASE / 'r5.js').read_text() + json.dumps(units, ensure_ascii=False)))
font_data = {}
sources = {}
for size, source in [(12, 'font_zh.json'), (8, 'font_small_zh.json')]:
    data = json.loads((ROOT / 'actual/data/legacy' / source).read_text())
    original = Image.open(ROOT / 'actual' / data['path'].replace('res://', '')).convert('RGBA')
    sources[size] = (data, original)
    atlas = Image.new('RGBA', (384, ((len(chars)+31)//32)*size))
    glyphs = {}
    for i, ch in enumerate(chars):
        x, y = i % 32 * size, i // 32 * size
        target = chr(ord(ch)+0xfee0) if size == 12 and ord(ch) < 128 and ch != ' ' else ch
        g = data['glyphs'].get(target)
        if ch == ' ':
            glyphs[ch] = {'rect': [x, y, size, size], 'advance': 4 if size == 8 else 6, 'ink': [0, 0, 0, 0]}
            continue
        if not g:
            continue
        a, b, w, h = g['rect']
        advance = g['advance']
        if size == 12 and ord(ch) < 128:
            a += 2; w = 8; advance = 8
        crop = original.crop((a, b, a+w, b+h)); atlas.paste(crop, (x, y))
        box = crop.getbbox(); ink = [box[0], box[1], box[2]-box[0], box[3]-box[1]] if box else [0, 0, 0, 0]
        glyphs[ch] = {'rect': [x, y, w, h], 'advance': advance, 'ink': ink}
    dest = BASE / 'assets' / ('font' + str(size) + '.png'); atlas.save(dest, optimize=True)
    font_data[size] = glyphs
    records.append({'file': str(dest.relative_to(BASE)), 'source': data['path'], 'purpose': '现有原生像素字体子集，第4版文字', 'pixels': list(atlas.size), 'bytes': dest.stat().st_size})
(BASE / 'font.js').write_text('const FONT = ' + json.dumps(font_data, ensure_ascii=False, separators=(',', ':')) + ';\n')

# Match legacy_main._glyph for ASCII and main._text for Chinese, not fullwidth imitation.
graphics = json.loads((ROOT / 'actual/data/campaign_graphics.json').read_text())
ascii_image = Image.open(ROOT / 'actual' / graphics['font']['path'].replace('res://', '')).convert('RGBA')
native_atlas = Image.new('RGBA', (384, ((len(chars)+31)//32)*12))
native_glyphs = {}
for i, ch in enumerate(chars):
    x, y = i % 32 * 12, i // 32 * 12
    if ch == ' ':
        native_glyphs[ch] = {'rect': [x, y, 8, 8], 'advance': 8, 'ink': [0, 0, 0, 0]}; continue
    data, image = sources[12]
    glyph = data['glyphs'].get(ch)
    if ord(ch) < 128:
        key = chr(ord(ch)+0xfee0)
        glyph = graphics['font']['glyphs'].get(key); image = ascii_image
    if not glyph:
        continue
    a, b, w, h = glyph['rect']; crop = image.crop((a, b, a+w, b+h)); native_atlas.paste(crop, (x, y))
    box = crop.getbbox(); ink = [box[0], box[1], box[2]-box[0], box[3]-box[1]] if box else [0, 0, 0, 0]
    native_glyphs[ch] = {'rect': [x, y, w, h], 'advance': 8 if ord(ch) < 128 else glyph['advance'], 'ink': ink}
assets['nativeFont'] = save(native_atlas, 'native-font.png', 'actual/data/campaign_graphics.json + actual/data/legacy/font_zh.json', '现行实机混合字体：汉字12px、ASCII8px，字形原样复制')
(BASE / 'review-data.js').write_text('const NFONT = ' + json.dumps(native_glyphs, ensure_ascii=False, separators=(',', ':')) + ';\nconst REVIEW = ' + json.dumps({'assets': assets, 'units': units}, ensure_ascii=False, separators=(',', ':')) + ';\n')
(BASE / 'assets.json').write_text(json.dumps(records, ensure_ascii=False, indent=2)+'\n')
print(json.dumps({'new_assets': len(assets)+2, 'all_assets': len(records), 'units': units}, ensure_ascii=False))
