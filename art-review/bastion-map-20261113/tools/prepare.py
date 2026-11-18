"""Package existing map pixels and generated native VFX for the art-only review."""
import json
import shutil
import hashlib
from pathlib import Path
from PIL import Image, ImageOps
ROOT=Path(__file__).resolve().parents[3]
OUT=Path(__file__).resolve().parents[1]
D=json.loads((OUT/'source/runtime.json').read_text())
manifest=[]
def record(p,use,source):
 im=Image.open(p);manifest.append({'path':str(p.relative_to(OUT)),'use':use,'size':list(im.size),'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source':source})
# Reuse actual engine pixels. Logical terrain is recovered from the integer-2x viewport.
p=OUT/'source/terrain.png';im=Image.open(p).convert('RGBA');scale=int(D['pixel_scale']);cx,cy=D['center_cell'];ox,oy=D['canvas_offset'];gx,gy,_,_=D['game_rect'];left=round(gx+(ox+cx-88)*scale);top=round(gy+(oy+cy-64)*scale)
terrain=im.crop((left,top,left+192*scale,top+128*scale)).resize((192,128),Image.Resampling.NEAREST);p=OUT/'assets/terrain.png';terrain.save(p,optimize=True);record(p,'Current M15 native terrain, no stretch','source/terrain.png; crop '+str([left,top,192*scale,128*scale]))
for n,m in enumerate(D['members']):
 s=m['sprite'];src=ROOT/'actual'/s['path'].removeprefix('res://');p=OUT/'assets'/('unit-'+str(n)+'.png');shutil.copyfile(src,p);record(p,'Unchanged accepted current map body',str(src.relative_to(ROOT)));s['path']=str(p.relative_to(OUT))
 m['point']=[round(m['cell'][0]-cx+88),round(m['cell'][1]-cy+64)]
 if s.get('ground_shadow'):
  src=ROOT/'actual'/s['ground_shadow']['path'].removeprefix('res://');p=OUT/'assets'/('shadow-'+str(n)+'.png');shutil.copyfile(src,p);s['ground_shadow']['path']=str(p.relative_to(OUT));record(p,'Existing fixed ground shadow',str(src.relative_to(ROOT)))
font=json.loads((ROOT/'actual/data/legacy/font_small_zh.json').read_text());src=ROOT/'actual'/font['path'].removeprefix('res://');p=OUT/'assets/font.png';shutil.copyfile(src,p);font['path']='assets/font.png';D['font']=font;record(p,'Existing native 8px combat number font',str(src.relative_to(ROOT)))
# The imagegen source was authored as 64px tiles expanded 8x. Recover its native
# grid, normalize only fringe alpha, then index the limited palette. No filter,
# blur, bevel, or texture is added to imitate pixel art.
raw=Image.open(ROOT/'source/bastion-map-20261113/fx-v2-raw.png').convert('RGBA');fx=Image.new('RGBA',(192,128));bounds=[]
for i in range(6):
 cell=raw.crop(((i%3)*512,(i//3)*512,(i%3+1)*512,(i//3+1)*512)).resize((64,64),Image.Resampling.NEAREST)
 cell.putalpha(cell.getchannel('A').point(lambda a:255 if a>=180 else 0));alpha=cell.getchannel('A')
 visible=[(r,g,b) for r,g,b,a in cell.getdata() if a>0]
 strip=Image.new('RGB',(len(visible),1));strip.putdata(visible);palette=strip.quantize(colors=12,method=Image.Quantize.MEDIANCUT)
 rgb=cell.convert('RGB').quantize(palette=palette,dither=Image.Dither.NONE).convert('RGB');cell=rgb.convert('RGBA');cell.putalpha(alpha)
 fx.alpha_composite(cell,((i%3)*64,(i//3)*64));bounds.append(list(alpha.getbbox()))
p=OUT/'assets/fx.png';fx.save(p,optimize=True);record(p,'Six native 64px generated VFX / clean binary alpha','source/bastion-map-20261113/fx-v2-raw.png')
# An actual small state glyph, kept separate from all animation frames.
a=fx.crop((0,64,64,128));box=a.getchannel('A').getbbox();icon=a.crop(box);icon.thumbnail((12,12),Image.Resampling.NEAREST);p=OUT/'assets/taunt.png';canvas=Image.new('RGBA',(16,16));canvas.alpha_composite(icon,((16-icon.width)//2,(16-icon.height)//2));canvas.save(p,optimize=True);record(p,'Taunt state glyph at actual 16px size','Native VFX tile 3, transparent extent fitted to 12px inside 16px')
# Reuse the already accepted armour symbol for the defence-debuff detail row.
src=ROOT/'actual/assets/healer-map-20261104/strong-body.png';p=OUT/'assets/armour.png';shutil.copyfile(src,p);record(p,'Existing armour symbol, debuff meaning written beside it',str(src.relative_to(ROOT)))
D.update({'schema':1,'preview_only':True,'duration':1.3,'reaction_duration':1.15,'impact':.32,'taunt_at':.52,'chance':50,'taunt_enemy_phases':1,'defence_down_turns':2,'hp_costs':[0,5,5],'defence_costs':[0,0,4],'fx_bounds':bounds,'fx_anchors':[[32,47],[32,47],[32,47],[32,32],[32,32],[32,32]],'default_rolls':[18,74,82,36],'native_size':[192,128], 'cast_rig':{'weapon_mask':[[19,10],[25,10],[25,40],[28,46],[28,53],[25,53],[25,64],[18,64],[18,53],[15,50],[15,45],[18,43]],'weapon_pivot':[22,48],'shield_mask':[[57,35],[79,35],[79,65],[57,65]],'shield_pivot':[61,38]}})
(OUT/'data.js').write_text('window.BASTION_DATA='+json.dumps(D,ensure_ascii=False,separators=(',',':'))+';\n');(OUT/'source/assets.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
board=Image.new('RGB',(768,512),'#182730');big=fx.resize((768,512),Image.Resampling.NEAREST);board.paste(big,(0,0),big);board.save(OUT/'source/fx-native-check.png',optimize=True)
print('ASSETS',len(manifest),'FX_BOUNDS',bounds,'base',D['members'][0]['unit']['strength'],'equip',D['weapon'].get('might'),'def',D['stats']['defence'])
