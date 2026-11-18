from pathlib import Path
from PIL import Image
import json,re,hashlib
root=Path(__file__).resolve().parents[3];out=Path(__file__).resolve().parents[1]
d=json.loads((out/'content.js').read_text()[18:-2]);stories=d['stories'];errors=[]
expected={p.stem for p in (root/'actual/data/stages').glob('*.json')};covered={s['code'] for s in stories if re.match(r'^[MFSJ]\d\d$',s['code'])}
assert expected==covered,(expected-covered,covered-expected)
assert len(stories)==90 and sum(s['category']=='main' for s in stories)==41 and sum(s['category']=='side' for s in stories)==9
assert sum(c.startswith('S') for c in covered)==9 and len(covered)==40
assert len({s['id'] for s in stories})==90
for s in stories:
 assert (out/s['image']).is_file(),s['title']
 assert s['paragraphs'] and all(p.strip() for p in s['paragraphs']),s['title']
 if 'branches' in s:assert set(s['branches'])=={'repair','destroy'}
long=json.loads((out/'checks/long-story-browser.json').read_text());source=next(s for s in stories if s['title']=='研究院后庭')
assert ''.join(p['text'] for p in long)==''.join(source['paragraphs'])
assert all(p['bodyOverflow']<=1 and p['textBottom']<=p['allowedBottom']+1 for p in long)
br=json.loads((out/'checks/branch-browser.json').read_text());prom=next(s for s in stories if s['title']=='沉没祭所')
for outcome,pages in br.items():assert ''.join(p['text'] for p in pages)==''.join(prom['paragraphs']+prom['branches'][outcome])
assets=[]
for p in sorted((out/'media').iterdir()):
 if p.suffix not in ['.png','.webp']:continue
 im=Image.open(p);size=p.stat().st_size
 assets.append({'file':str(p.relative_to(out)),'purpose':'storybook paper 9-slice' if p.stem=='paper' else 'existing game panel slice' if p.stem.startswith('journal') else 'native pixel scene illustration/background','pixels':list(im.size),'bytes':size,'kept_quality_reason':'Native Godot pixels retained losslessly; whole-map detail remains available at PC/mobile landscape display sizes.' if size>=200000 else ''})
 assert im.width>0 and im.height>0
(out/'checks/assets.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2))
shots=json.loads((out/'checks/scene-capture.json').read_text());assert shots['background_guard'] and not shots['visible_windows'];assert all(j['source_unchanged'] for j in shots['jobs'])
report={'passed':True,'stories':len(stories),'categories':{c:sum(s['category']==c for s in stories) for c in ['main','side','background']},'battle_scenes':40,'main_battles':31,'side_battles':9,'long_story_chars_verified':len(''.join(source['paragraphs'])),'long_story_pages':len(long),'branch_texts_exact':True,'all_images_loadable':True,'images_over_200KB':[a for a in assets if a['bytes']>=200000],'native_capture_source_saves_unchanged':True,'modified_scope':'Only art-review/story-memories-20261113 and temporary tools. Other concurrent workspace changes were left alone.','not_tested':'No runtime feature integration, device installation, game-save migration, or physical iPhone test.'}
(out/'checks/static-verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));print(json.dumps(report,ensure_ascii=False))
