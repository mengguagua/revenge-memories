from pathlib import Path
import json, shutil, hashlib
from PIL import Image, ImageDraw

root=Path(__file__).resolve().parents[1]
project=root.parents[2]
assets=project/'actual/assets/phantom-portraits-20261113'
jobs=json.loads((root/'source/generation.json').read_text())['jobs']
records=[]
for row in jobs:
    source=root/'source'/f'class-{row["id"]}-source.png'
    if not source.exists(): shutil.copy2(row['generated_path'],source)
    # Sources were designed with large 48px-grid clusters, not illustration detail.
    # No blur or dithering; deploy the actual 48x48 raster and inspect it at 1x.
    image=Image.open(source).convert('RGB').resize((48,48),Image.Resampling.NEAREST)
    image=image.quantize(colors=24,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    out=assets/f'class-{row["id"]}.png'; image.save(out,optimize=True)
    records.append({**{k:row[k] for k in ['id','key','name','design']},'path':'res://assets/phantom-portraits-20261113/'+out.name,'size':[48,48],'mobile_render':[144,144],'colors':len(image.getcolors()),'bytes':out.stat().st_size,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source':source.name})
assert len(records)==14 and len({r['sha256'] for r in records})==14
(root/'assets.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n')
grid=Image.new('RGB',(7*160,2*220),'#152934'); d=ImageDraw.Draw(grid)
for n,row in enumerate(records):
    x=(n%7)*160;y=(n//7)*220
    im=Image.open(assets/f'class-{row["id"]}.png').convert('RGB')
    grid.paste(im,(x+8,y+4));grid.paste(im.resize((144,144),Image.Resampling.NEAREST),(x+8,y+56))
    d.text((x+8,y+203),str(row['id'])+' '+row['key'],fill='#e7c997')
grid.save('/private/tmp/phantom-portraits-all14.png')
print('14 unique native48px portraits; maximum bytes:',max(r['bytes'] for r in records))
