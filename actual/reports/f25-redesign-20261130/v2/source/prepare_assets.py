from pathlib import Path
import json,shutil
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parents[1];R=ROOT.parents[2];ASSETS=R/'assets/f25-gardens-20261130'
jobs=json.loads((ROOT/'source/generation.json').read_text())['jobs'];records=[]
for row in jobs:
    source=ROOT/'source'/(row['key']+'-source.png')
    if not source.exists():shutil.copy2(row['generated_path'],source)
    image=Image.open(source).convert('RGBA')
    # Production sprite cutting: discard generator canvas padding; preserve alpha.
    alpha=image.getchannel('A').point(lambda a:255 if a>=180 else 0);image.putalpha(alpha)
    image=image.crop(alpha.getbbox())
    w,h=row['size']
    if row['key']=='iron_cage':image=image.resize((w,h),Image.Resampling.NEAREST)
    else:
        ratio=min((w-2)/image.width,(h-2)/image.height)
        image=image.resize((max(1,round(image.width*ratio)),max(1,round(image.height*ratio))),Image.Resampling.NEAREST)
        canvas=Image.new('RGBA',(w,h));canvas.alpha_composite(image,((w-image.width)//2,h-image.height-1));image=canvas
    image=image.quantize(colors=20,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
    out=ASSETS/(row['key']+'.png');image.save(out,optimize=True)
    records.append({'name':row['key'],'path':'res://assets/f25-gardens-20261130/'+out.name,'size':[w,h],'bytes':out.stat().st_size,'tool':'built-in image_gen','native_tiles':[w/16,h/16]})
    if row['key']=='iron_cage':
        image.crop((32,48,48,64)).save(ASSETS/'iron_gate.png',optimize=True)
        Image.new('RGBA',(16,16)).save(ASSETS/'open_gate.png')
(ROOT/'assets.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n')
check=Image.new('RGBA',(720,310),'#162a35')
for n,row in enumerate(records):
    im=Image.open(ASSETS/(row['name']+'.png'));x=n*112+8
    # Dark and light backdrops, 1x and mobile 3x.
    check.paste('#d1d4cf',(x,0,x+(248 if n==4 else 100),110));check.alpha_composite(im,(x+4,4));check.alpha_composite(im.resize((im.width*3,im.height*3),Image.Resampling.NEAREST),(x+4,90))
check.save('/private/tmp/f25-garden-assets.png')
print('5 new native sprites prepared; maximum bytes',max(r['bytes']for r in records))
