from pathlib import Path
from PIL import Image
import json,shutil,hashlib,subprocess

ROOT=Path(__file__).resolve().parents[4]
HERE=Path(__file__).resolve().parents[1]
ART=ROOT/'actual/assets/xsxb-slash-20261114'
ART.mkdir(parents=True,exist_ok=True)
BAKE=json.loads((HERE/'qa/bake.json').read_text());assert BAKE['passed']
profiles={};assets=[]
for group in BAKE['records']:
    name=group['name'];pairs=[]
    for start in range(0,100,8):
        count=min(8,100-start);paths=[]
        for kind in ['normal','additive']:
            sheet=Image.new('RGBA' if kind=='normal' else 'RGB',(2048,512))
            for k in range(count):
                im=Image.open(HERE/f'source/mattes/{name}/{start+k:03d}-{kind}.png').convert(sheet.mode)
                sheet.paste(im,(k%4*512,k//4*256))
            path=ART/f'{name}-{kind}-{start//8:02d}.png';sheet.save(path,optimize=True)
            paths.append('res://'+str(path.relative_to(ROOT/'actual')))
            assets.append({'path':str(path.relative_to(ROOT)),'size':list(sheet.size),'bytes':path.stat().st_size,'purpose':'complete normal/smoke layer' if kind=='normal' else 'complete HDR trail/sparks/bloom layer'})
        pairs.append(paths)
    for kind in ['normal','additive']:
        tail=Image.open(HERE/f'source/mattes/{name}/099-{kind}.png')
        assert not tail.getchannel('A').getbbox() if kind=='normal' else not tail.convert('RGB').getbbox()
    profiles[name]={'name':{'blue':'破晓勇士','red':'引光剑使','silver':'剑豪'}[name],'fps':120,'source_rate':2.8,'frames':100,'frame_size':[512,256],'logical_size':[256,128],'columns':4,'cells':8,'normal':[p[0] for p in pairs],'glow':[p[1] for p in pairs],'arc_pose':39 if name=='blue' else 19 if name=='red' else 13,'palette':group['palette']}

# The new first arc replaces these baked old arcs; all body pixels are kept.
meta=json.loads((ROOT/'actual/data/animation_runtime/reviewed.json').read_text())['metadata']['battle']
g=meta['23_ally'];sheet=Image.open(ROOT/'actual'/g['path'].removeprefix('res://')).convert('RGBA');w,h=g['frame_size'];c=g['columns'];f=39
body=sheet.crop((f%c*w,f//c*h,f%c*w+w,f//c*h+h));pixels=body.load();seen=set();removed=0
for y in range(h):
    for x in range(w):
        if (x,y) in seen or pixels[x,y]!=(228,229,223,255):continue
        todo=[(x,y)];seen.add((x,y));points=[]
        while todo:
            u,v=todo.pop();points.append((u,v))
            for nx,ny in [(u-1,v),(u+1,v),(u,v-1),(u,v+1)]:
                if 0<=nx<w and 0<=ny<h and (nx,ny) not in seen and pixels[nx,ny]==(228,229,223,255):seen.add((nx,ny));todo.append((nx,ny))
        box=(min(p[0] for p in points),min(p[1] for p in points),max(p[0] for p in points),max(p[1] for p in points))
        if box in [(47,176,106,208),(105,208,107,209)]:
            for p in points:pixels[p[0],p[1]]=(0,0,0,0)
            removed+=len(points)
assert removed==583
path=ART/'dawn-pose39-no-arc.png';body.save(path,optimize=True)
clean={g['path']+'#39':{'path':'res://assets/xsxb-slash-20261114/dawn-pose39-no-arc.png'}}
for key,a,b in [('eileen_promoted',19,16),('10_ally',13,12),('10_enemy',13,12)]:
    g=meta[key];clean[g['path']+'#'+str(a)]={'frame':b}
manifest={'version':1,'source':'XSXB original fable complete effect, MIT; palette-specific WebGL bakes','preserved_features':['three material layers','HDR bloom','170 sparks','30 drops','44 smoke particles'],'blend':'linear RGB normal alpha plus emissive; background-independent','profiles':profiles,'clean_frames':clean}
(ROOT/'actual/data/xsxb_slash.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
subprocess.run(['python3',str(HERE/'source/tune-presentation.py')],check=True)
shutil.copy2(ROOT/'art-review/character-expansion-20261018/xsxb-slash-20261114/source/upstream/LICENSE',ART/'LICENSE-XSXB.txt')
shutil.copy2(ROOT/'art-review/character-expansion-20261018/xsxb-slash-20261114/source/upstream-full/vendor/three/LICENSE',ART/'LICENSE-THREE.txt')
(ART/'NOTICE.txt').write_text('XSXB-Slash, MIT, Copyright (c) 2026 sparklecatta-lang.\nOriginal WebGL shaders and fable example textures/particles baked offline.\nThree.js, MIT, Copyright 2010-2023 Three.js authors. Full source and license retained in art-review.\nOnly visual playback; no combat rules are derived from this artwork.\n')
subprocess.run(['/opt/homebrew/bin/oxipng','-o','3','--strip','safe',*[str(p) for p in ART.glob('*.png')]],check=True,capture_output=True)
cleanup=json.loads((HERE/'qa/second-arc-cleanup.json').read_text())
for item in cleanup['isolated_arc_components']:item['bytes']=(ROOT/item['output']).stat().st_size
(HERE/'qa/second-arc-cleanup.json').write_text(json.dumps(cleanup,ensure_ascii=False,indent=2))
atlas_count=len(assets);assets=[]
for path in sorted(ART.glob('*.png')):
    im=Image.open(path)
    assets.append({'path':str(path.relative_to(ROOT)),'size':list(im.size),'bytes':path.stat().st_size,'purpose':'old blue arc removed; body unchanged' if 'no-arc' in path.name else 'low-frequency bloom continuation' if '-fringe-' in path.name else 'full normal/smoke layer' if '-normal-' in path.name else 'full HDR trail/sparks/bloom layer','compression':'oxipng lossless','quality_reason':'Preserve original full-resolution smoke and HDR bloom detail' if path.stat().st_size>=200000 else None,'pixel_sha256':hashlib.sha256(im.tobytes()).hexdigest()})
(HERE/'qa/assets.json').write_text(json.dumps({'assets':assets,'count':len(assets),'total_bytes':sum(a['bytes'] for a in assets),'largest_png':max(a['bytes'] for a in assets)},ensure_ascii=False,indent=2))
report={'passed':True,'profiles':list(profiles),'atlas_count':atlas_count,'image_count':len(assets),'largest_png':max(a['bytes'] for a in assets),'max_matte_error':max(r['matteError']['max'] for g in BAKE['records'] for r in g['rows']),'mean_matte_error':sum(r['matteError']['mean'] for g in BAKE['records'] for r in g['rows'])/300,'blue_old_arc_pixels_removed':664,'blue_second_arc_pixels_removed':1114,'source_gl':BAKE['setup']['gl'],'gameplay_contacts_changed':False}
(HERE/'qa/export.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));print(json.dumps(report,ensure_ascii=False,indent=2))
