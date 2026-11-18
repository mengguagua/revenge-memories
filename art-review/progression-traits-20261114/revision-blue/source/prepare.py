from pathlib import Path
from PIL import Image
import json,shutil
root=Path(__file__).resolve().parents[4];out=root/'actual/assets/progression-traits-blue-20261114';src=Path(__file__).parent
materials=Path('/Users/gcc/.codex/generated_images/01a1d5c0-8e2b-7550-b452-5fd9d2efe93f/exec-159fd9c8-c976-42eb-941c-ce1944440251.png')
icons=Path('/Users/gcc/.codex/generated_images/01a1d5c0-8e2b-7550-b452-5fd9d2efe93f/exec-2567e826-bf43-4598-ad20-4718136dc955.png')
shutil.copy2(materials,src/'materials-original.png');shutil.copy2(icons,src/'icons-original.png')
im=Image.open(materials).convert('RGB');print('materials',im.size)
for name,box,size in [('panel',(30,40,995,500),(242,115)),('card',(1040,40,1508,502),(117,116)),('selected',(30,578,502,986),(118,102)),('button',(584,599,1507,775),(231,44)),('button-selected',(584,814,1508,979),(231,42))]:
 im.crop(box).resize(size,Image.Resampling.NEAREST).quantize(colors=24,method=Image.Quantize.MEDIANCUT).save(out/(name+'.png'),optimize=True)
im=Image.open(icons).convert('RGBA');print('icons',im.size,im.getextrema()[-1])
keys=['hold','guard','ward','breach','canto','escort','pursue','rear','duel','practice','focus','riposte','aim','crossfire','watch','raider','holy','study','aid','sword','calm','rescue','selfcare','dawn','warrior','swordguard','light']
# Atlas is evenly spaced. Keep complete icons and their alpha, with a fixed
# native margin; nearest-neighbor sampling preserves the source pixel clusters.
for i,k in enumerate(keys):
 x=i%6;y=i//6;cw=im.width/6;ch=im.height/5
 cell=im.crop((round(x*cw),round(y*ch),round((x+1)*cw),round((y+1)*ch)))
 alpha=cell.getchannel('A');bounds=alpha.point(lambda a:255 if a>=180 else 0).getbbox()
 if not bounds:raise ValueError(k)
 # Isolated source cells include translucent aura; use the complete cell to
 # avoid cutting arrow tips or rays crossing its opaque silhouette.
 for size,pad,suffix in [(24,1,''),(16,1,'-small')]:
  native=cell.resize((size-2*pad,size-2*pad),Image.Resampling.NEAREST)
  a=native.getchannel('A').point(lambda v:255 if v>=128 else 0)
  rgb=native.convert('RGB').quantize(colors=16,method=Image.Quantize.MEDIANCUT).convert('RGBA');rgb.putalpha(a)
  # Remove detached pixels clipped from the previous atlas row, without
  # touching connected arrow tips, rays, or intentional separate tally marks.
  unseen={(xx,yy) for yy in range(rgb.height) for xx in range(rgb.width) if rgb.getpixel((xx,yy))[3]}
  while unseen:
   todo=[unseen.pop()];component=[]
   while todo:
    q=todo.pop();component.append(q)
    for dx in [-1,0,1]:
     for dy in [-1,0,1]:
      n=(q[0]+dx,q[1]+dy)
      if n in unseen:unseen.remove(n);todo.append(n)
   if max(yy for xx,yy in component)<=1:
    for q in component:rgb.putpixel(q,(0,0,0,0))
  canvas=Image.new('RGBA',(size,size));canvas.alpha_composite(rgb,(pad,pad));canvas.save(out/'icons'/(k+suffix+'.png'),optimize=True)
p=root/'actual/data/progression_traits.json';data=json.loads(p.read_text())
for node in data.values():
 for c in node['choices']:
  k='canto' if c['id'].startswith('canto_') else c['id'];c['icon']='res://assets/progression-traits-blue-20261114/icons/'+k+'.png';c['icon_small']='res://assets/progression-traits-blue-20261114/icons/'+k+'-small.png'
p.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
manifest=[]
for p in out.rglob('*.png'):
 with Image.open(p) as a:manifest.append({'path':str(p.relative_to(root)),'pixels':list(a.size),'bytes':p.stat().st_size,'kind':'icon'if'icons'in p.parts else'material'})
(src.parent/'assets.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
# Inspect exact native icon sizes on both light and dark backgrounds.
for bg,name in [('#102342','dark'),('#dce5f3','light')]:
 sheet=Image.new('RGB',(6*72,5*72),bg)
 for i,k in enumerate(keys):
  icon=Image.open(out/'icons'/(k+'.png'));sheet.paste(icon.resize((48,48),Image.Resampling.NEAREST),((i%6)*72+12,(i//6)*72+12),icon.resize((48,48),Image.Resampling.NEAREST))
 sheet.save(src.parent/('icons-check-'+name+'.png'))
print('prepared',len(manifest),'assets')
