"""Preserve complete bakes; remove only the two isolated stock blade arcs."""
from pathlib import Path
from PIL import Image,ImageFilter
import json,hashlib
ROOT=Path(__file__).resolve().parents[4]
HERE=Path(__file__).resolve().parents[1]
path=ROOT/'actual/data/xsxb_slash.json'
data=json.loads(path.read_text())
data['presentation']=json.loads((HERE/'source/presentation.json').read_text())
data['source_sword']=json.loads((HERE/'source/source-sword.json').read_text())
data['registration']=json.loads((HERE/'source/weapon-anchors.json').read_text())
# A tiny low-frequency copy continues only the wide bloom fringe. Sampling
# the original edge directly would stretch individual sparks into long lines.
for name,bank in data['profiles'].items():
    paths=[]
    for start in range(0,100,8):
        atlas=Image.new('RGB',(128,32))
        for cell in range(min(8,100-start)):
            glow=Image.open(HERE/f'source/mattes/{name}/{start+cell:03d}-additive.png').convert('RGB')
            low=glow.filter(ImageFilter.GaussianBlur(18)).resize((32,16),Image.Resampling.LANCZOS)
            atlas.paste(low,(cell%4*32,cell//4*16))
        out=ROOT/f'actual/assets/xsxb-slash-20261114/{name}-fringe-{start//8:02d}.png'
        atlas.save(out,optimize=True);paths.append('res://'+str(out.relative_to(ROOT/'actual')))
    bank['fringe']=paths
g=json.loads((ROOT/'actual/data/animation_runtime/reviewed.json').read_text())['metadata']['battle']['23_ally']
source=ROOT/'actual'/g['path'].removeprefix('res://')
sheet=Image.open(source).convert('RGBA');w,h=g['frame_size'];columns=g['columns'];rows=[]
for frame,boxes,expected in [(39,[(47,175,106,208),(105,208,107,209)],664),(6,[(67,103,67,103),(58,107,136,215),(137,216,139,216),(145,216,146,216)],1114)]:
    body=sheet.crop((frame%columns*w,frame//columns*h,frame%columns*w+w,frame//columns*h+h))
    pixels=body.load();seen=set();removed=0
    for y in range(h):
        for x in range(w):
            if (x,y) in seen or pixels[x,y][3]==0:continue
            todo=[(x,y)];seen.add((x,y));points=[]
            while todo:
                u,v=todo.pop();points.append((u,v))
                for nx,ny in [(u-1,v),(u+1,v),(u,v-1),(u,v+1)]:
                    if 0<=nx<w and 0<=ny<h and (nx,ny) not in seen and pixels[nx,ny][3]>0:seen.add((nx,ny));todo.append((nx,ny))
            box=(min(p[0] for p in points),min(p[1] for p in points),max(p[0] for p in points),max(p[1] for p in points))
            if box in boxes:
                for p in points:pixels[p[0],p[1]]=(0,0,0,0)
                removed+=len(points)
    assert removed==expected,(frame,removed)
    out=ROOT/f'actual/assets/xsxb-slash-20261114/dawn-pose{frame}-no-arc.png';body.save(out,optimize=True)
    data['clean_frames'][g['path']+'#'+str(frame)]={'path':'res://'+str(out.relative_to(ROOT/'actual'))}
    rows.append({'frame':frame,'arc_pixels_removed':removed,'body_and_weapon_pixels_changed':0,'output':str(out.relative_to(ROOT)),'size':list(body.size),'bytes':out.stat().st_size})
path.write_text(json.dumps(data,ensure_ascii=False,indent=2))
(HERE/'qa/second-arc-cleanup.json').write_text(json.dumps({'source':str(source.relative_to(ROOT)),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'isolated_arc_components':rows},ensure_ascii=False,indent=2))
print('soft settings installed; complete stock arcs removed:',[r['arc_pixels_removed'] for r in rows])
