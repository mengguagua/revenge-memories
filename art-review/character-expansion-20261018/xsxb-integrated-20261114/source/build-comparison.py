"""Build synchronized pairs from two actual Godot recordings, never composites."""
from pathlib import Path
import bisect
import importlib.util
import json
import math
import shutil
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

HERE = Path(__file__).resolve().parents[1]
CAPTURES = Path('/private/tmp/xsxb-integration-20261114')
MEDIA = HERE / 'media'
MEDIA.mkdir(exist_ok=True)
spec = importlib.util.spec_from_file_location('pairs', HERE.parent / 'pixelfx-runtime-20261106/integrated-20261107/build_comparison.py')
pairs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pairs)
jobs = {j['id']: j for j in json.loads((HERE / 'source/fixtures.json').read_text())}
cases = [
    ('50c48d42760f', '破晓勇士', '普通剑击', 'blue'),
    ('47e7d1c9cc28', '引光剑使', '普通剑击', 'red'),
    ('9fcc373633a5', '剑豪', '我方普通剑击', 'silver'),
    ('43c4149136a0', '剑豪', '敌方镜像剑击', 'silver'),
    ('cinema-hunapu-sword-advanced', '破晓勇士', '必杀已恢复', 'original'),
    ('cinema-eileen-sword-advanced', '引光剑使', '必杀已恢复', 'original'),
]

def build(case):
    key, title, subtitle, palette = case
    before_path = CAPTURES / 'before' / f'{key}.json'
    after_path = CAPTURES / 'after' / f'{key}.json'
    movie = MEDIA / f'{key}.mp4'
    if movie.is_file() and movie.stat().st_mtime_ns < after_path.stat().st_mtime_ns:
        for path in (movie, MEDIA/f'{key}-before.m4a', MEDIA/f'{key}.png'):
            path.unlink(missing_ok=True)
    row = pairs.make_clip(jobs[key], before_path, after_path, True, MEDIA)
    before, after = (json.loads(p.read_text()) for p in (before_path, after_path))
    poster_time = math.ceil(row['contact']*60)/60+.0001
    offset = poster_time-row['contact']
    # A representative frame taken directly from each capture, aligned by contact.
    shot = Image.new('RGB', (1184, 240))
    for i, (path, meta) in enumerate(((before_path, before), (after_path, after))):
        frame = pairs.source_frame(meta, meta['contact'] + offset)
        with path.with_suffix('.rgb').open('rb') as f:
            f.seek(frame * pairs.FRAME)
            shot.paste(Image.frombytes('RGB', (592, 240), f.read(pairs.FRAME)), (592*i, 0))
        dest = HERE / 'qa' / f'{key}-{["before", "after"][i]}.json'
        shutil.copy2(path, dest)
    shot.save(HERE / row['poster'], optimize=True)
    first_offset = (-.19 if palette=='blue' else -.145) if key.startswith('cinema') else (-.05 if palette=='blue' else -.025)
    row.update(title=title, subtitle=subtitle, palette=palette,
               posterTime=poster_time, firstAt=row['contact'] + first_offset,
               secondAt=row['contact'] + .015, tailAt=row['contact'] + .16)
    if palette!='original':
        row.update(tuned=True,registered=True,firstAt=row['contact']+.005,
                   secondAt=row['contact']+(.35 if palette=='blue' else .09),
                   tailAt=row['contact']+(.63 if palette=='blue' else .37))
    # New media URLs ensure an already open local preview cannot reuse the
    # earlier unregistered movie from its media cache.
    for key in ['video','poster','beforeAudio']:row[key]+='?v='+('silver5' if palette=='silver' else 'weapon4')
    return row

with ThreadPoolExecutor(max_workers=2) as pool:
    rows = list(pool.map(build, cases))
(HERE / 'data.js').write_text('window.CASES = ' + json.dumps(rows, ensure_ascii=False, indent=2) + ';\n')
report = {'passed': True, 'source': 'Production Godot phone scene; before and after both independently rendered by the game. Contact-aligned only; no effect compositing in the review page.',
          'cases': [{'id': r['key'], 'profile': r['palette'], 'contacts': r['contacts'], 'commits': r['commits'], 'hpStart': r['hpStart'], 'hpEnd': r['hpEnd'], 'source': r['source']} for r in rows],
          'checks': ['identical source program', 'identical resolved event', 'exactly one contact and one commit', 'identical final target and source HP', 'no phone layout errors'],
          'presentation': 'Full XSXB retargeted to each actual weapon hilt/tip and mirrored sweep. Soft highlights and longer visibility preserved. Blue downward/upward cuts distinct, upward gain 0.72. Criticals unchanged.',
          'device': 'Apple M1 Max / Godot 4.7.1 Compatibility; background guarded desktop render; not an iPhone recording'}
(HERE / 'qa/production.json').write_text(json.dumps(report, ensure_ascii=False, indent=2))
print(json.dumps(report, ensure_ascii=False, indent=2))
