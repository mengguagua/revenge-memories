from pathlib import Path
from PIL import Image, ImageDraw
import json
BASE=Path(__file__).resolve().parents[1]
C=BASE/'checks'
for m in C.glob('*-metrics.json'):
    name=m.stem.replace('-metrics','')
    p=C/(name+'-page.png')
    if not p.exists():continue
    box=json.loads(m.read_text());im=Image.open(p)
    q=im.crop((round(box['x']),round(box['y']),round(box['x']+box['width']),round(box['y']+box['height'])))
    profile=name.split('-')[0]
    if profile=='responsive':profile='compact'
    target={'pc':(426,240),'wide':(639,295),'compact':(444,250)}[profile]
    q=q.resize(target,Image.Resampling.NEAREST)
    q.save(C/(name+'.webp'),lossless=True,method=6)
for profile,ref in [('pc','reference-settings.webp'),('wide','reference-wide.webp'),('compact','reference-compact.webp')]:
    q=Image.open(C/(profile+'-settings.webp'))
    a=Image.open(BASE/'assets'/ref).resize(q.size,Image.Resampling.NEAREST)
    sheet=Image.new('RGB',(q.width*2+18,q.height+30),'#0d161f')
    sheet.paste(a,(0,30));sheet.paste(q,(q.width+18,30))
    d=ImageDraw.Draw(sheet);d.text((8,8),'CURRENT GAME',fill='#a8b6c6');d.text((q.width+26,8),'LIFE LINK PROPOSAL',fill='#d6ba80')
    sheet.save(C/(profile+'-settings-comparison.webp'),lossless=True,method=6)
frames=[]
for profile in ['pc','wide','compact']:
    im=Image.open(C/(profile+'-choose.webp'))
    if profile=='pc':im=im.resize((852,480),Image.Resampling.NEAREST)
    frames.append(im)
out=Image.new('RGB',(900,sum(x.height+40 for x in frames)),'#0d161f');y=0;d=ImageDraw.Draw(out)
for label,im in zip(['PC 2X','WIDE PHONE','COMPACT PHONE'],frames):
    d.text((10,y+10),label,fill='#d6ba80');out.paste(im,((900-im.width)//2,y+30));y+=im.height+40
out.save(C/'choose-sizes-final.webp',lossless=True,method=6)
before=Image.open(C/'choose-sizes.webp').crop((0,0,900,520))
after=Image.open(C/'choose-sizes-final.webp').crop((0,0,900,520))
pair=Image.new('RGB',(1818,550),'#0d161f');pair.paste(before,(0,30));pair.paste(after,(918,30));d=ImageDraw.Draw(pair);d.text((10,8),'ROUND 1: BOTTOM TEXT TOO CLOSE TO BORDER',fill='#eebbaa');d.text((928,8),'ROUND 2: GLYPH BOUNDS INSIDE CARD SAFE AREA',fill='#9ed8bd');pair.save(C/'card-clearance-fix.webp',lossless=True,method=6)
print('checks:',len(list(C.glob('*.webp'))))
