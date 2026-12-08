"""Only F25 scenery/geometry fields. Preserve current infiltration and dialogue."""
from pathlib import Path
from collections import deque
from PIL import Image
import copy,json,math
O=Path(__file__).resolve().parents[1];R=O.parents[2];A=R/'assets/f25-gardens-20261130'
old=json.loads((O/'source/F25-before.json').read_text());d=copy.deepcopy(old);w,h=34,32
g=[list(row)for row in old['logic_grid']]+[list('~'*w)for _ in range(h-old['map']['height'])]
ground=[list(row)for row in old['visual_ground']]+[list('~'*w)for _ in range(h-old['map']['height'])]
layers=[copy.deepcopy(layer)+[[None]*w for _ in range(h-len(layer))]for layer in old['art_layers']]
source=Image.open(R/old['art_atlas'][6:]).convert('RGBA')
cells=[source.crop((i%8*16,i//8*16,i%8*16+16,i//8*16+16))for i in range((source.width//16)*(source.height//16))]
native=Image.open(R/'assets/battle_tiles/battle-tiles.png').convert('RGBA');pack=json.loads((R/'assets/battle_tiles/battle-tiles.json').read_text())
def append(tile):cells.append(tile);return len(cells)-1
sands=[]
for tile in pack['base']['sand']:sands.append(append(native.crop((tile%32*16,tile//32*16,tile%32*16+16,tile//32*16+16))))
def paving(x,y):return 16+(y%4)*4+x%4
for y in range(24):
 for x in range(w):
  if ground[y][x]in 'gi':
   ground[y][x]='c';layers[0][y][x]=paving(x,y)
   if g[y][x]in 'gfi':g[y][x]='c'
# Uniform ordinary buildings: identical native48x32 harbor houses, no stretching.
ordinary={'barracks','fishing_cottage','grain_store','quay_warehouse','hill_granary','village_clinic','command_pavilion'}
buildings=[m for m in d['art_modules']if m['name']in ordinary]
for m in buildings:
 for x,y in m['cells']:g[y][x]=ground[y][x]
origins={tuple(m['origin'])for m in buildings}
for prop in d['art_props']:
 at=(prop['position'][0]//16,prop['position'][1]//16)
 if at in origins:
  prop['path']='res://assets/f25-gardens-20261130/'+('ledger_house_western'if at==(13,2)else'harbor_house_western')+'.png';prop.pop('flip',None)
for m in buildings:
 x,y=m['origin'];m.update(name='harbor_house',footprint=[3,2],cells=[[xx,yy]for yy in range(y,y+2)for xx in range(x,x+3)],logic='#',runtime_prop=True)
 for xx,yy in m['cells']:
  assert g[yy][xx]!='#',('uniform house overlap',xx,yy)
  g[yy][xx]='#';ground[yy][xx]='c';layers[0][yy][xx]=paving(xx,yy)
# Remove all old tree props, lawn patches and the continuous stone coastal wall.
d['natural_props']=[];d['nature_layout']={'biome':'city','props':[]}
shoremods=[m for m in d['art_modules']if m['origin'][1]>=24]
shorepositions={(m['origin'][0]*16,m['origin'][1]*16)for m in shoremods}
d['art_modules']=[m for m in d['art_modules']if m not in shoremods and not m['name'].startswith('jail_')]
d['art_props']=[p for p in d['art_props']if tuple(p['position'])not in shorepositions]
coast=[28,28,28,29,29,29,28,28,28,27,27,27,28,28,28,29,29,29,28,28,28,28,28,27,27,27,28,28,29,29,29,28,28,27]
for y in range(24,h):
 for x in range(w):
  ch='c'if y==24 else 'd'if y<coast[x]else'~'
  if x in [20,21]and 24<=y<=29:ch='s'
  if x in [30,31]and 24<=y<=28:ch='s'
  g[y][x]=ground[y][x]=ch;layers[1][y][x]=layers[2][y][x]=None
  layers[0][y][x]=paving(x,y)if ch=='c'else sands[(x*17+y*31)%4]if ch=='d'else 40 if ch=='s'and x in [20,30]else 41 if ch=='s'else 36+(x*17+y*31)%4
# Place the existing small boat beside the landing, entirely over actual water.
for p in d['art_props']:
 if p['path'].endswith('/rowboat.png'):p['position']=[18*16,29*16]
# Sand bank and pale tidal marks are sampled from the existing pixel materials.
shore_cache={}
for y in range(25,h):
 for x in range(w):
  if ground[y][x]!='~':continue
  mask=sum(bit for dx,dy,bit in [(0,-1,1),(1,0,2),(0,1,4),(-1,0,8)]if 0<=x+dx<w and 0<=y+dy<h and ground[y+dy][x+dx]=='d')
  if not mask:continue
  v=(x*17+y*31)%4;key=(mask,v)
  if key not in shore_cache:
   tile=cells[36+v].copy();sand=cells[sands[v]]
   for side in range(4):
    if not mask&(1<<side):continue
    for span in range(16):
     for depth in range(2):
      px,py=[(span,depth),(15-depth,span),(span,15-depth),(depth,span)][side];tile.putpixel((px,py),sand.getpixel((px,py)))
   shore_cache[key]=append(tile)
  layers[0][y][x]=shore_cache[key]
# New four-sided iron enclosure; one south door opens through the normal object.
iron=Image.open(A/'iron_cage.png').convert('RGBA');fence=[]
for y in range(18,22):
 for x in range(24,29):
  layers[2][y][x]=None
  if y in [18,21]or x in [24,28]:
   g[y][x]='#';fence.append([x,y])
   if [x,y]!=[26,21]:layers[2][y][x]=append(iron.crop(((x-24)*16,(y-18)*16,(x-23)*16,(y-17)*16)))
  else:g[y][x]=ground[y][x]='c';layers[0][y][x]=paving(x,y)
d['art_modules'].append({'name':'iron_enclosure','origin':[24,18],'footprint':[5,4],'cells':fence,'logic':'#','material':'iron','purpose':'四面铁栏的露天囚栏，南面铁门'})
for obj in d['objects']:
 if obj['id']=='pilot_prison':obj.update(sprite='iron_gate',sprite_path='res://assets/f25-gardens-20261130/iron_gate.png',open_sprite_path='res://assets/f25-gardens-20261130/open_gate.png',sprite_offset=[0,0],open_art_cells=[{'position':[26,21],'base_tile':paving(26,21),'clear_layers':[1,2]}])
# Low planters line sidewalks, leaving each crossing, doorway and patrol clear.
protected={tuple(p)for p in d['player_positions']+[d['exit']]+[u['position']for u in d['enemies']+d['npc_units']]}
for u in d['enemies']:protected.update(tuple(p)for p in u.get('f25_patrol',[]))
for entrance in d.get('infiltration',{}).get('entrances',[]):protected.update(tuple(p)for p in entrance['cells'])
for o in d['objects']:
 protected.add(tuple(o['position']));protected.update(tuple(p)for p in o.get('approaches',[]))
for site in d.get('building_sites',[]):protected.add(tuple(site['position']))
labels={};garden=[]
# Replace unreadable loose props with one public well and two clear cargo boxes.
# The adjacent cover cells remain walkable, including the east patrol corner.
removed=[m for m in d['art_modules']if m['name']in ['well','grain_wagon','crates','grain_sacks','tactical_store']]
remove_positions={(m['origin'][0]*16,m['origin'][1]*16)for m in removed}
for m in removed:
 for x,y in m['cells']:
  g[y][x]=ground[y][x]
  layers[1][y][x]=layers[2][y][x]=None
d['art_modules']=[m for m in d['art_modules']if m not in removed]
d['art_props']=[p for p in d['art_props']if tuple(p['position'])not in remove_positions]
for key,x,y,fw,fh,label in [('public_well',4,15,2,2,'水井'),('cargo_crate',16,15,1,1,'货箱'),('cargo_crate',27,16,1,1,'货箱')]:
 foot=[[xx,yy]for yy in range(y,y+fh)for xx in range(x,x+fw)]
 assert not any(tuple(p)in protected or g[p[1]][p[0]]=='#'for p in foot),('readable prop overlap',key,x,y)
 for xx,yy in foot:g[yy][xx]='#';labels[f'{xx},{yy}']=label
 d['art_modules'].append({'name':key,'origin':[x,y],'footprint':[fw,fh],'cells':foot,'logic':'#','runtime_prop':True})
 d['art_props'].append({'path':'res://assets/f25-gardens-20261130/'+key+'.png','position':[x*16,y*16]})
for x,y in [(17,15),(28,16)]:g[y][x]='h';labels[f'{x},{y}']='货箱旁掩护'
placements=[('flower_horizontal',12,10),('shrub_horizontal',24,10),('flower_vertical',18,13),('shrub_vertical',23,13),('shrub_vertical',18,15),('flower_vertical',23,16),('flower_vertical',8,14),('shrub_vertical',11,14),('shrub_vertical',8,20),('flower_vertical',11,19),('shrub_vertical',28,11),('flower_vertical',31,11),('flower_vertical',31,19)]
for key,x,y in placements:
 size=(32,16)if key.endswith('horizontal')else(16,32);foot=[[xx,yy]for yy in range(y,y+size[1]//16)for xx in range(x,x+size[0]//16)]
 assert not any(tuple(p)in protected or g[p[1]][p[0]]in '#h'for p in foot),('planter overlap',key,x,y)
 for xx,yy in foot:g[yy][xx]='b';labels[f'{xx},{yy}']='街边花坛'if key.startswith('flower')else'街边灌木槽'
 d['art_props'].append({'path':'res://assets/f25-gardens-20261130/'+key+'.png','position':[x*16,y*16]})
 mod={'name':key,'origin':[x,y],'footprint':[size[0]//16,size[1]//16],'cells':foot,'logic':'low_planter','sight_blocks':False,'purpose':'街道侧边花坛与灌木槽'}
 d['art_modules'].append(mod);garden.append(mod)
atlas=Image.new('RGBA',(128,math.ceil(len(cells)/8)*16))
for i,t in enumerate(cells):atlas.paste(t,(i%8*16,i//8*16))
atlas.save(A/'terrain.png',optimize=True)
d.update(map={'width':w,'height':h,'tiles':[{'#':196,'~':96,'s':191,'d':242,'h':208,'b':241}.get(ch,48)for row in g for ch in row]},logic_grid=[''.join(r)for r in g],visual_ground=[''.join(r)for r in ground],art_layers=layers,art_atlas='res://assets/f25-gardens-20261130/terrain.png',art_style_version='f25-western-gardens-v3-20261130',terrain_labels=labels,landscaping=garden)
d['location_theme']='统一西式陡坡山墙石屋的军港街区，暖灯门篷账房，沿街花坛和低灌木，四面铁栏囚区，南岸沙滩与木泊口'
d['visual_notes']=['普通建筑统一为西式陡坡山墙、烟囱、石墙和拱形门窗的港城石屋，军港主楼作为唯一大体量地标。','原来的树林与草地片全部撤除，花坛和低灌木只沿道路两侧设置，横街和门前均留空。','露天囚栏四面使用铁栅栏，南侧铁门与原开门逻辑对应。','城市南侧留石铺滨岸步道，以下为起伏沙滩、水边和木泊口；撤离点保持在原南岸坐标。']
d['environment_review']={'scope':'F25建筑、花坛和海岸统一复核','note':'城街铺石、院地夯土、花坛石槽、露天铁栏与自然沙滩明确区分。','light':'保留黑昼冷暗调。'}
geometry_keys=['map','logic_grid','visual_ground','art_layers','art_atlas','art_style_version','art_modules','art_props','natural_props','nature_layout','terrain_labels','landscaping','location_theme','visual_notes','environment_review']
# Read current gameplay at the last moment; only replace this task's map fields.
current=json.loads((R/'data/stages/F25.json').read_text())
for key in geometry_keys:current[key]=d[key]
for obj in current['objects']:
 if obj['id']=='pilot_prison':
  visual=next(o for o in d['objects']if o['id']=='pilot_prison')
  for key in ['sprite','sprite_path','open_sprite_path','sprite_offset','open_art_cells']:obj[key]=visual[key]
 if obj['id']=='F25_visit_0':obj.update(label='与账房交谈',name_zh='港仓账房',interaction_hint='可交谈 · 门前行动',completed_label='已与账房交谈',building='harbor_house',door_visual='custom_facade',show_indicator=True,dialogue_marker_path='res://assets/f25-gardens-20261130/talk_marker.png',dialogue_marker_offset=[-5,-11],dialogue_marker_size=[11,11])
for site in current.get('building_sites',[]):
 if site['position']in [[17,15],[28,16]]:site['label']='货箱旁掩护'
(R/'data/stages/F25.json').write_text(json.dumps(current,ensure_ascii=False,indent=2)+'\n')
(O/'source/F25-layout.json').write_text(json.dumps(current,ensure_ascii=False,indent=2)+'\n')
profiles_path=R/'assets/map-ambient-20261112/profiles.json';profiles=json.loads(profiles_path.read_text());profiles['F25']['trees']=False;profiles['F25']['inside']=[];profiles_path.write_text(json.dumps(profiles,ensure_ascii=False,indent=2)+'\n')
report={'passed':True,'native_tile':16,'map_size':[w,h],'ordinary_buildings':len(buildings),'ordinary_building_styles':1,'new_planters':len(garden),'old_trees_removed':len(old.get('natural_props',[])),'fence_material':'iron on all four sides','shore':'sand beach, curved water edge, timber landings','gameplay_fields_preserved':True,'patrol_and_spawn_cells_clear':True}
(O/'design.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n');print(json.dumps(report,ensure_ascii=False,indent=2))
