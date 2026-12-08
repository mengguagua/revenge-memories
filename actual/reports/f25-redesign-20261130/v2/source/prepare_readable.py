from pathlib import Path
from PIL import Image, ImageDraw
import json, shutil
O=Path(__file__).resolve().parents[1]; R=O.parents[2]; A=R/'assets/f25-gardens-20261130'
records=[]
for row in json.loads((O/'source/readable-generation.json').read_text())['jobs']:
    source=O/'source'/(row['key']+'-source.png')
    if not source.exists(): shutil.copy2(row['generated_path'],source)
    im=Image.open(source).convert('RGBA')
    alpha=im.getchannel('A').point(lambda a:255 if a>=200 else 0); im.putalpha(alpha)
    im=im.crop(alpha.getbbox()); w,h=row['size']
    # Source was authored in broad logical pixel clusters. Sample those clusters
    # to the specified native sprite grid, with no smoothing or invented detail.
    ratio=min(w/im.width,h/im.height)
    im=im.resize((max(1,round(im.width*ratio)),max(1,round(im.height*ratio))),Image.Resampling.NEAREST)
    canvas=Image.new('RGBA',(w,h));canvas.alpha_composite(im,((w-im.width)//2,h-im.height))
    im=canvas.quantize(colors=20 if row['key']!='talk_marker' else 5,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert('RGBA')
    out=A/(row['key']+'.png');im.save(out,optimize=True)
    records.append({'name':row['key'],'path':'res://assets/f25-gardens-20261130/'+out.name,'size':[w,h],'bytes':out.stat().st_size,'tool':'built-in image_gen'})
check=Image.new('RGBA',(825,270),'#11242f')
for i,r in enumerate(records):
    im=Image.open(A/(r['name']+'.png'));x=i*115+8
    ImageDraw.Draw(check).text((x,5),r['name'],fill='white')
    check.alpha_composite(im,(x,25));check.alpha_composite(im.resize((im.width*2,im.height*2),Image.Resampling.NEAREST),(x,75))
    ImageDraw.Draw(check).rectangle((x,155,x+105,265),fill='#c8c8bb')
    check.alpha_composite(im.resize((im.width*2,im.height*2),Image.Resampling.NEAREST),(x,170))
check.save('/private/tmp/f25-readable-assets.png')
(O/'readable-assets.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n')
print(json.dumps(records,ensure_ascii=False,indent=2))
