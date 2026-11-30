"""Export approved review pixels; no model downloads or game execution."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageOps
import json,shutil,math,hashlib
ROOT=Path(__file__).resolve().parents[2];REVIEW=ROOT/'art-review/bow-knight-map-20261113';BASTION=ROOT/'art-review/bastion-map-20261113';OUT=ROOT/'actual/assets/profession-map-20261118';REPORT=ROOT/'actual/reports/profession-map-20261118';OUT.mkdir(parents=True,exist_ok=True);(REPORT/'source/assets').mkdir(parents=True,exist_ok=True)
for n in ['broken-armour.png','slow.png','accuracy.png']:shutil.copyfile(REVIEW/'assets'/n,OUT/n)
for src,dest in [('fx.png','bastion-fx.png'),('taunt.png','taunt.png')]:shutil.copyfile(BASTION/'assets'/src,OUT/dest)
# Run the reviewed pose construction in an isolated output directory, varying only full-draw aim.
source=(REVIEW/'tools/prepare.py').read_text();chunk=source[source.index('idle=Image.open'):source.index('sheet=Image.new')]
shutil.copyfile(REVIEW/'assets/actor.png',REPORT/'source/assets/actor.png')
angles=list(range(45,91,5));rows=[];muzzles=[]
for angle in angles:
 code=chunk
 if angle!=65:
  ax=math.radians(angle);pull=(57-round(math.cos(ax)*14),21+round(math.sin(ax)*14));loose=(57-round(math.cos(ax)*9),21+round(math.sin(ax)*9))
  code=code.replace('(65,(57,21),(51,34))',f'({angle},(57,21),{pull})').replace('(65,(57,21),(55,30))',f'({angle},(57,21),{loose})')
 scope=dict(Image=Image,ImageDraw=ImageDraw,ImageOps=ImageOps,math=math,OUT=REPORT/'source');exec(compile(code,str(REVIEW/'tools/prepare.py'),'exec'),scope)
 poses=scope['poses'];lower=poses[0].crop((16,74,112,112)).tobytes();assert all(im.crop((16,74,112,112)).tobytes()==lower for im in poses)
 rows.append(poses);a=math.radians(angle);muzzles.append([-8+(73+round(math.cos(a)*18))/4,-8+(37-round(math.sin(a)*18))/4])
sheet=Image.new('RGBA',(768,len(angles)*128))
for row,poses in enumerate(rows):
 for i,im in enumerate(poses):sheet.alpha_composite(im,(i*128,row*128))
sheet.save(OUT/'cross-rain-cast.png',optimize=True)
# Bake the already approved shield/lance rig at 30fps; raw source frame/body never changes.
d=json.loads((BASTION/'source/runtime.json').read_text());raw=Image.open(ROOT/'actual'/d['actor_sprite']['path'].removeprefix('res://')).convert('RGBA').crop((0,0,96,96));rig=json.loads((BASTION/'data.js').read_text().removeprefix('window.BASTION_DATA=').rstrip(';\n'))['cast_rig']
base=raw.copy();parts={}
for k in ['weapon','shield']:
 mask=Image.new('L',(96,96));ImageDraw.Draw(mask).polygon([tuple(p) for p in rig[k+'_mask']],fill=255);part=raw.copy();part.putalpha(Image.composite(raw.getchannel('A'),Image.new('L',(96,96)),mask));parts[k]=part;base.putalpha(Image.composite(Image.new('L',(96,96)),base.getchannel('A'),mask))
def curve(t,points):
 if t<=points[0][0]:return points[0][1]
 for (ta,a),(tb,b) in zip(points,points[1:]):
  if t<=tb:
   q=(t-ta)/(tb-ta);q=q*q*(3-2*q);return a+(b-a)*q
 return points[-1][1]
bastion=Image.new('RGBA',(1024,640));fixed=None
for i in range(40):
 t=i/30;angle=curve(t,[(0,0),(.06,12),(.21,55),(.32,90),(.4,74),(.66,8),(.82,0),(1.3,0)]);shift=curve(t,[(0,0),(.08,1),(.26,2),(.32,2.8),(.46,2),(.78,1),(1.18,.5),(1.3,0)]);sa=curve(t,[(0,0),(.22,-6),(.32,-10),(.58,-6),(1.18,-2),(1.3,0)])
 c=Image.new('RGBA',(128,128));c.alpha_composite(base,(16,16))
 for k,rot in [('weapon',angle),('shield',sa)]:
  layer=Image.new('RGBA',(128,128));layer.alpha_composite(parts[k],(16,16));pivot=rig[k+'_pivot'];layer=layer.rotate(-rot,resample=Image.Resampling.NEAREST,center=(16+pivot[0],16+pivot[1]));c.alpha_composite(layer,(round(shift*4) if k=='shield' else 0,0))
 if d['actor_sprite'].get('idle_flip',False):c=ImageOps.mirror(c)
 lower=c.crop((16,84,112,112)).tobytes()
 if fixed is None:fixed=lower
 assert lower==fixed
 bastion.alpha_composite(c,(i%8*128,i//8*128))
bastion.save(OUT/'bastion-cast.png',optimize=True)
icon=Image.open(OUT/'bastion-fx.png').convert('RGBA').crop((64,64,128,128));icon=icon.crop(icon.getbbox());icon.thumbnail((12,14),Image.Resampling.NEAREST);g=Image.new('RGBA',(16,16));g.alpha_composite(icon,((16-icon.width)//2,(16-icon.height)//2));g.save(OUT/'guard.png',optimize=True)
for src,n in [('draw','draw'),('release','release'),('flight','flight'),('fall','fall'),('impact','impact')]:shutil.copyfile(REVIEW/'assets'/(src+'.wav'),OUT/(n+'.wav'))
shutil.copyfile(ROOT/'art-review/critical-cinema-20261103/audio/v5/stems/shield_rustle.wav',OUT/'shield-rustle.wav')
for n in ['PixelFX-LICENSE','PixelFX-NOTICE.md']:shutil.copyfile(REVIEW/'source'/n,OUT/(n+'.txt' if '.' not in n else n))
actor=lambda name,cols,frames,origin,timeline:dict(map_action_rig=True,path='res://assets/profession-map-20261118/'+name,frame_size=[128,128],columns=cols,frames=frames,native_density=4,tile_origin=origin,anchor=[16,24],timeline=timeline)
cross=actor('cross-rain-cast.png',6,len(angles)*6,[8,8],[[0,0],[.04,1],[.18,2],[.33,3],[.48,4],[.74,5],[2.42,0]])
cross.update(aim_angles=angles,muzzles=muzzles)
b=actor('bastion-cast.png',8,40,[float(d['actor_sprite']['tile_origin'][0])+4,float(d['actor_sprite']['tile_origin'][1])+4],[[i/30,i] for i in range(40)])
data={'schema':1,'approval':'bastion preview and cross-arrow parabola-v2 confirmed by user; integration requested 2026-11-18','cases':{'bastion':{'duration':1.3,'release':.16,'impact':.32,'status':.52,'actor':b,'fx':'res://assets/profession-map-20261118/bastion-fx.png','sounds':[[.06,'shield-rustle.wav',.55],[.32,'res://assets/sfx/20261024/rm_sfx_03.ogg',.5]]},'cross_rain':{'duration':2.6,'release':.48,'impact':1.78,'status':1.9,'actor':cross,'gravity':280,'impact_fx':{'front':'res://assets/profession-map-20261118/cross-impact-front.png','back':'res://assets/profession-map-20261118/cross-impact-back.png','frame_size':[72,80],'columns':8,'frames':43,'fps':60,'pivot':[36,40]},'arrow':'res://assets/profession-map-20261118/arrow.png','stem':'res://assets/profession-map-20261118/arrow-stem.png','sounds':[[.04,'draw.wav',.55],[.48,'release.wav',.55],[.56,'flight.wav',.38],[1.38,'fall.wav',.30],[1.78,'impact.wav',.72]]}}}
(ROOT/'actual/data/profession_map_20261118.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n');print('Approved actors exported:',len(angles),'bow aim rows; 40 shield poses; fixed horse/feet checked')
