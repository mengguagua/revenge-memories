from pathlib import Path
import json,subprocess
from PIL import Image
BASE=Path(__file__).resolve().parents[1]
source=BASE/'source/settings-icons-original.png'
width,height=Image.open(source).size
names=['equipment','quest','world','memories','save','title','return']
manifest=[]
for i,name in enumerate(names):
 col,row=i%4,i//4
 x0,x1=round(col*width/4),round((col+1)*width/4)
 y0,y1=round(row*height/2),round((row+1)*height/2)
 dest=BASE/f'media/settings-icons/{name}.png'
 subprocess.run(['/opt/homebrew/bin/magick',str(source),'-crop',f'{x1-x0}x{y1-y0}+{x0}+{y0}','+repage','-channel','A','-threshold','50%','+channel','-trim','+repage','-filter','point','-resize','14x14','-gravity','center','-background','none','-extent','16x16','-channel','A','-threshold','50%','+channel','-dither','None','-colors','24',str(dest)],check=True)
 subprocess.run(['/opt/homebrew/bin/oxipng','-o','4','--strip','safe',str(dest)],check=True,capture_output=True)
 im=Image.open(dest).convert('RGBA')
 assert im.size==(16,16) and im.getbbox() is not None
 assert all(im.getpixel((x,0))[3]==0 and im.getpixel((x,15))[3]==0 for x in range(16))
 manifest.append({'name':name,'file':str(dest.relative_to(BASE)),'native_pixels':[16,16],'display_pixels':[32,32],'bytes':dest.stat().st_size,'source_cell':[col,row],'alpha_bounds':list(im.getbbox()),'colors':len(im.getcolors(512) or []),'role':'map settings semantic icon'})
(BASE/'checks/settings-icons.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
# Inspection only: original native pixels and integer 2x pixels on deep/light surfaces.
board=Image.new('RGB',(7*80,176),'#152238')
for row,bg in enumerate(['#152238','#eee0be']):
 for i,name in enumerate(names):
  tile=Image.new('RGB',(80,88),bg);icon=Image.open(BASE/f'media/settings-icons/{name}.png').convert('RGBA')
  tile.paste(icon,(8,34),icon);big=icon.resize((32,32),Image.Resampling.NEAREST);tile.paste(big,(38,26),big);board.paste(tile,(i*80,row*88))
board.save(BASE/'checks/settings-icons-native-2x.png',optimize=True)
print(json.dumps(manifest,ensure_ascii=False))
