from pathlib import Path
from PIL import Image,ImageDraw,ImageChops
import json,hashlib

B=Path(__file__).resolve().parents[1]
S=B/'source/ui-r3/original-ui-atlas.png'
original=Image.open(S).convert('RGBA')
scale=original.width/1280
regions={
 'dialog':(0,0,830,770), 'main-hud':(830,0,1280,415),
 'partner-hud':(830,415,1280,600), 'button':(830,600,1280,770),
 'roster':(0,770,830,1000), 'pair':(830,770,1280,980),
 'toggle-on':(830,980,1280,1100), 'toggle-off':(830,1100,1280,1250),
 'crest':(0,1000,190,1240), 'flourish':(190,1000,705,1240),
 'badge':(705,1000,830,1240)
}
art={};records=[]
for name,region in regions.items():
    region=tuple(round(v*scale) for v in region)
    image=original.crop(region)
    # Select the largest connected component in each cell. Neighboring frame
    # strands in a gutter must never become part of a delivered UI slice.
    mask=image.getchannel('A').point(lambda a:255 if a>24 else 0)
    largest=0;box=None
    for _ in range(100):
        bounds=mask.getbbox()
        if bounds is None:break
        row=mask.crop((bounds[0],bounds[1],bounds[2],bounds[1]+1)).getbbox()
        seed=(bounds[0]+row[0],bounds[1]);before=mask.copy()
        ImageDraw.floodfill(mask,seed,0)
        component=ImageChops.subtract(before,mask)
        count=component.histogram()[255]
        if count>largest:largest=count;box=component.getbbox()
    if box is None:raise ValueError(name)
    box=(max(0,box[0]-2),max(0,box[1]-2),min(image.width,box[2]+2),min(image.height,box[3]+2))
    image=image.crop(box)
    density=original.width/384
    target=(round(image.width/density),round(image.height/density))
    if name=='roster':target=(176,44)
    if name=='toggle-off':target=(round(image.width*28/image.height),28)
    image=image.resize(target,Image.Resampling.NEAREST)
    path=B/'assets/ui-r3'/(name+'.png');image.save(path,optimize=True)
    art[name]={'path':'ui-r3/'+name+'.png','size':list(image.size),'source_crop':[region[0]+box[0],region[1]+box[1],region[0]+box[2],region[1]+box[3]]}
    records.append({'file':'assets/ui-r3/'+name+'.png','purpose':'生命链接新版UI位图：'+name,'pixels':list(image.size),'bytes':path.stat().st_size,'source':'source/ui-r3/original-ui-atlas.png','sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'quality':'按生成时的原生逻辑像素设计切图，保留透明轮廓；角部固定，中部平铺。'})
allrecords=json.loads((B/'assets.json').read_text())
allrecords=[r for r in allrecords if not r['file'].startswith('assets/ui-r3/')]+records
(B/'assets.json').write_text(json.dumps(allrecords,ensure_ascii=False,indent=2)+'\n')
(B/'ui-r3-data.js').write_text('const ART = '+json.dumps(art,separators=(',',':'))+';\n')
(B/'source/ui-r3/crops.json').write_text(json.dumps(art,ensure_ascii=False,indent=2)+'\n')
# Technical edge check against light and dark; no semantic artwork changes.
out=Image.new('RGB',(850,600),'#0c1620');draw=ImageDraw.Draw(out)
for i,name in enumerate(['dialog','main-hud','partner-hud','button','roster','pair','toggle-on','toggle-off','crest','badge']):
    im=Image.open(B/'assets'/art[name]['path']);x=i%4*210+12;y=i//4*196+24
    if im.width>195 or im.height>165:
        im.thumbnail((195,165),Image.Resampling.NEAREST)
    out.paste(im,(x,y),im);draw.text((x,y-16),name,fill='#e8dbbd')
out.save(B/'checks/revision-3/ui-assets-dark.png',optimize=True)
light=Image.new('RGB',out.size,'#d7d6c9');
for i,name in enumerate(['dialog','main-hud','partner-hud','button','roster','pair','toggle-on','toggle-off','crest','badge']):
    im=Image.open(B/'assets'/art[name]['path']);x=i%4*210+12;y=i//4*196+24
    if im.width>195 or im.height>165:im.thumbnail((195,165),Image.Resampling.NEAREST)
    light.paste(im,(x,y),im)
light.save(B/'checks/revision-3/ui-assets-light.png',optimize=True)
print(json.dumps({k:art[k]['size'] for k in art}))
