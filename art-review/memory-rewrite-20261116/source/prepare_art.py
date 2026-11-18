# -*- coding: utf-8 -*-
import json,shutil
from pathlib import Path
from PIL import Image,ImageDraw
root=Path(__file__).resolve().parents[1];repo=root.parents[1];src=root/'source/art-source';src.mkdir(exist_ok=True)
out=repo/'actual/assets/story-memories/background-20261116';entries=json.load(open(root/'source/prologue-generation.json'))['entries'];assets=[]
for e in entries:
 name=e['id']+'-v'+str(e['revision'])+'.png';shutil.copy2(e['path'],src/name)
 im=Image.open(e['path']).convert('RGB').resize((192,128),Image.Resampling.NEAREST);fn=out/(e['id']+'.png');im.save(fn,optimize=True)
 assets.append({'id':e['id'],'purpose':'背景故事插图','size':[192,128],'bytes':fn.stat().st_size,'source':str(src/name),'revision':e['revision'],'quality':'按原生逻辑像素与手机小尺寸检查；运行稿保留色阶，无额外锐化、噪点或像素滤镜'})
for start in [0,20]:
 sheet=Image.new('RGB',(1536,1400),'#a9b6bb');d=ImageDraw.Draw(sheet)
 for i,e in enumerate(entries[start:start+20]):
  im=Image.open(out/(e['id']+'.png'));x=i%4*384;y=i//4*280;sheet.paste(im.resize((384,256),Image.Resampling.NEAREST),(x,y));d.text((x+8,y+260),e['id'],fill='black')
 sheet.save('/private/tmp/memory-rewrite-20261116/final-native-'+str(start)+'.png')
(root/'source/assets.json').write_text(json.dumps(assets,ensure_ascii=False,indent=2)+'\n');print('Final assets',len(assets),'max bytes',max(x['bytes'] for x in assets))
