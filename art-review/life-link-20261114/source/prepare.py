from pathlib import Path
from PIL import Image
import json, shutil, hashlib

BASE=Path(__file__).resolve().parents[1]
ROOT=BASE.parents[1]
ASSETS=BASE/'assets'
records=[]
def output(src,name,purpose,native=None):
    src=ROOT/src
    dest=ASSETS/name
    im=Image.open(src)
    if native:
        im=im.resize(native,Image.Resampling.NEAREST)
        im.save(dest,lossless=True,method=6)
    else:
        shutil.copy2(src,dest)
    records.append({'file':'assets/'+name,'source':str(src.relative_to(ROOT)),'purpose':purpose,'pixels':list(im.size),'bytes':dest.stat().st_size,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'quality':'复用现有素材；保留像素轮廓与透明度。'+('实机3倍截图按整数倍率还原原生尺寸。' if native else ''),'size_note':'原始实机截图保留原尺寸；不为参考体积损坏字形和场景细节。' if dest.stat().st_size>200000 else ''})

runtime='art-review/story-memories-20261113/runtime/'
output(runtime+'pc-settings.webp','reference-settings.webp','当前电脑设置页，原始实机截图')
output(runtime+'wide-settings.webp','reference-wide.webp','宽屏手机实机截图及侧边控制')
output(runtime+'compact-settings.webp','reference-compact.webp','常规手机实机截图及侧边控制')
output('officialWebsite/source/captures/world.png','world.webp','雪原村大地图实机背景',(426,240))
output('officialWebsite/source/captures/snow.png','battle.webp','雪原村战场实机背景',(426,240))
for name in ['journal-border','journal-center']:
    output('actual/assets/story-memories/'+name+'.png',name+'.png','现有界面边框/平铺材质')
output('actual/assets/journey-home/journal-panel.png','journal-panel.png','现有按钮材质')
for icon in ['equipment','quest','world','memories','save','title','return']:
    output('actual/assets/story-memories/settings-icons/'+icon+'.png','icon-'+icon+'.png','现有设置图标')
output('actual/assets/portraits-0.7.2/hunapu_memory.png','hunapu.png','胡纳普现有头像')
for name in ['daan','lance','roan','mireille','otto']:
    output('actual/assets/portraits-0.6.0/'+name+'.png',name+'.png','正式队员现有头像')

characters=sorted(set((BASE/'app.js').read_text()))
font_data={}
for size,source in [(12,'font_zh.json'),(8,'font_small_zh.json')]:
    data=json.loads((ROOT/'actual/data/legacy'/source).read_text())
    original=Image.open(ROOT/'actual'/data['path'].replace('res://','')).convert('RGBA')
    atlas=Image.new('RGBA',(384,((len(characters)+31)//32)*size),(0,0,0,0))
    glyphs={}
    for i,ch in enumerate(characters):
        target=ch
        if size==12 and ord(ch)<128 and ch!=' ':
            target=chr(ord(ch)+0xfee0)
        g=data['glyphs'].get(target)
        x,y=(i%32)*size,(i//32)*size
        if ch==' ':
            glyphs[ch]={'rect':[x,y,size,size],'advance':4 if size==8 else 6,'ink':[0,0,0,0]}
            continue
        if not g:
            continue
        a,b,w,h=g['rect']
        advance=g['advance']
        if size==12 and ord(ch)<128:
            a+=2;w=8;advance=8
        crop=original.crop((a,b,a+w,b+h))
        atlas.paste(crop,(x,y))
        box=crop.getbbox()
        ink=[box[0],box[1],box[2]-box[0],box[3]-box[1]] if box else [0,0,0,0]
        glyphs[ch]={'rect':[x,y,w,h],'advance':advance,'ink':ink}
    dest=ASSETS/('font'+str(size)+'.png')
    atlas.save(dest,optimize=True)
    font_data[size]=glyphs
    records.append({'file':'assets/'+dest.name,'source':data['path'],'purpose':'项目现有像素字体的本预览字形子集','pixels':list(atlas.size),'bytes':dest.stat().st_size,'quality':'原生字形原样复制，无描摹或缩放，保留透明度。'})
(BASE/'font.js').write_text('const FONT = '+json.dumps(font_data,ensure_ascii=False,separators=(',',':'))+';\n')
(BASE/'assets.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({'assets':len(records),'bytes':sum(x['bytes'] for x in records),'font_glyphs':{s:len(g) for s,g in font_data.items()}},ensure_ascii=False))
