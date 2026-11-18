from pathlib import Path
from PIL import Image,ImageDraw,ImageOps
import json, shutil, hashlib, math
ROOT=Path(__file__).resolve().parents[3]; OUT=Path(__file__).resolve().parents[1]
manifest=[]
def record(path,use,source):
 im=Image.open(path);manifest.append(dict(path=str(path.relative_to(OUT)),use=use,size=list(im.size),bytes=path.stat().st_size,sha256=hashlib.sha256(path.read_bytes()).hexdigest(),source=source))
def copy(src,name,use):
 p=OUT/'assets'/name;shutil.copyfile(ROOT/src,p);record(p,use,src);return p
for k,c in [('actor',20),('soldier',6),('rider',1)]:
 side='ally' if k=='actor' else 'enemy'
 copy(f'actual/assets/character-art-sync-20261024/professions-class-{c}-{side}-maps-tactical-idle.png',k+'.png','Unchanged accepted map sprite atlas')
terrain=Image.open(ROOT/'art-review/bastion-map-20261113/source/terrain.png').convert('RGBA').crop((449,167,961,455)).resize((256,144),Image.Resampling.NEAREST)
p=OUT/'assets/terrain.png';terrain.save(p,optimize=True);record(p,'Native map background, nearest-neighbour recovery from existing integer 2x Godot capture','art-review/bastion-map-20261113/source/terrain.png; crop [449,167,512,288]')
font=json.loads((ROOT/'actual/data/legacy/font_small_zh.json').read_text());copy('actual/'+font['path'].removeprefix('res://'),'font.png','Existing bitmap combat damage font');font['path']='assets/font.png'
# Retain only the glyphs used by damage labels, keeping browser data compact.
font['glyphs']={k:v for k,v in font['glyphs'].items() if k in '0123456789−-'}
(OUT/'font.json').write_text(json.dumps(font,ensure_ascii=False))
idle=Image.open(OUT/'assets/actor.png').convert('RGBA').crop((0,0,96,96));pad=16
bowmask=Image.new('L',(96,96));ImageDraw.Draw(bowmask).polygon([(61,4),(73,4),(77,31),(73,57),(62,57),(62,41),(58,39),(58,30),(62,28)],fill=255)
bow=idle.copy();bow.putalpha(Image.composite(idle.getchannel('A'),Image.new('L',(96,96)),bowmask))
base=idle.copy();base.putalpha(Image.composite(Image.new('L',(96,96)),idle.getchannel('A'),bowmask))
poses=[]
configs=[None,(20,(62,30),(54,35)),(48,(59,24),(53,36)),(65,(57,21),(51,34)),(65,(57,21),(55,30)),(28,(62,30),(54,35))]
outline='#142333';steel='#a8b9ba';ivory='#e0dece';skin='#dab487';blue='#255a7a'
for i,config in enumerate(configs):
 canvas=Image.new('RGBA',(128,128))
 if config is None:canvas.alpha_composite(idle,(pad,pad))
 else:
  angle,hand,pull=config;canvas.alpha_composite(base,(pad,pad));d=ImageDraw.Draw(canvas)
  # All lower-body pixels and the horse remain exact; only the right arm/weapon layer moves.
  d.line([(50+pad,35+pad),(55+pad,34+pad),(hand[0]+pad,hand[1]+pad)],fill=outline,width=6)
  d.line([(50+pad,34+pad),(55+pad,33+pad),(hand[0]+pad,hand[1]+pad)],fill=blue,width=3)
  b=Image.new('RGBA',(192,192));b.alpha_composite(bow,(96-64,96-36));b=b.rotate(angle,resample=Image.Resampling.NEAREST,center=(96,96))
  canvas.alpha_composite(b,(pad+hand[0]-96,pad+hand[1]-96))
  def rot(x,y):
   a=math.radians(angle);return (pad+hand[0]+round((x-64)*math.cos(a)+(y-36)*math.sin(a)),pad+hand[1]+round(-(x-64)*math.sin(a)+(y-36)*math.cos(a)))
  top=rot(63,7);bottom=rot(65,55);h=(pull[0]+pad,pull[1]+pad)
  d=ImageDraw.Draw(canvas);d.line([top,h,bottom],fill=outline,width=3);d.line([top,h,bottom],fill=ivory,width=1)
  d.line([(49+pad,36+pad),h],fill=outline,width=6);d.line([(49+pad,35+pad),h],fill=steel,width=3)
  d.rectangle((h[0]-2,h[1]-2,h[0]+2,h[1]+1),fill=skin)
  d.rectangle((pad+hand[0]-2,pad+hand[1]-2,pad+hand[0]+2,pad+hand[1]+1),fill=skin)
  if i<=3:
   axis=math.radians(angle);tip=(pad+hand[0]+round(math.cos(axis)*18),pad+hand[1]-round(math.sin(axis)*18));tail=(h[0]-2,h[1]+2)
   d.line([tail,tip],fill=outline,width=3);d.line([tail,tip],fill='#b9955e',width=1)
   v=(math.cos(axis),-math.sin(axis));n=(-v[1],v[0]);back=(tip[0]-v[0]*5,tip[1]-v[1]*5);d.polygon([tip,(round(back[0]+n[0]*2),round(back[1]+n[1]*2)),(round(back[0]-n[0]*2),round(back[1]-n[1]*2))],fill=ivory)
 poses.append(canvas)
sheet=Image.new('RGBA',(128*6,128))
for i,im in enumerate(poses):sheet.alpha_composite(im,(i*128,0))
p=OUT/'assets/cast.png';sheet.save(p,optimize=True);record(p,'Six MAP key poses; existing accepted horse/body; isolated arm, bow and string rig','tools/prepare.py; actor atlas frame 0')
# Fixed horse/lower-body proof, not a cosmetic animation claim.
lo=poses[0].crop((16,74,112,112)).tobytes();assert all(im.crop((16,74,112,112)).tobytes()==lo for im in poses)
board=Image.new('RGB',(768,128),'#172731')
for i,im in enumerate(poses):board.paste(im,(i*128,0),im)
# Clear labels are rendered by the HTML; this source board is only for pixel inspection.
board=board.crop((0,0,768,128)).resize((1536,256),Image.Resampling.NEAREST);board.save(OUT/'source/cast-check.png')
# Tiny native state symbols reuse the accepted armour image; other glyphs are hand-pixelled at 16px.
copy('actual/assets/healer-map-20261104/strong-body.png','armour.png','Accepted armour status symbol')
im=Image.open(OUT/'assets/armour.png').convert('RGBA').resize((16,16),Image.Resampling.NEAREST);d=ImageDraw.Draw(im);d.line([(7,3),(6,6),(9,8),(7,11),(9,14)],fill='#9c6558',width=2);im.save(OUT/'assets/broken-armour.png',optimize=True);record(OUT/'assets/broken-armour.png','破甲 16px status icon','Accepted armour glyph plus native crack')
for key in ['slow','accuracy']:
 im=Image.new('RGBA',(16,16));d=ImageDraw.Draw(im)
 if key=='slow':
  d.polygon([(4,2),(11,2),(13,5),(13,11),(10,14),(5,14),(2,11),(2,5)],fill=outline)
  d.line([(5,4),(4,6),(4,10),(6,12),(9,12),(11,10),(11,6),(10,4)],fill='#a3b8ba',width=3)
  d.line([(7,7),(12,7)],fill='#c5926e',width=2)
 else:
  d.rectangle((2,2,13,13),fill=outline);d.rectangle((4,4,11,11),fill='#aabbb9');d.rectangle((5,5,10,10),fill=outline)
  d.line([(7,1),(7,5)],fill='#d6d8c7');d.line([(7,10),(7,14)],fill='#d6d8c7');d.line([(1,7),(5,7)],fill='#d6d8c7');d.line([(10,7),(14,7)],fill='#d6d8c7');d.line([(3,13),(13,3)],fill='#bb8378',width=2)
 p=OUT/'assets'/(key+'.png');im.save(p,optimize=True);record(p,'16px state symbol, native pixel clusters','tools/prepare.py')
(OUT/'source/assets.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
(OUT/'source/rig-checks.json').write_text(json.dumps({'horse_lower_body_fixed':True,'pose_count':6,'fixed_region':[16,74,96,38],'source':'accepted map atlas frame 0','native_density':4},indent=2))
print('Prepared',len(manifest),'images')
