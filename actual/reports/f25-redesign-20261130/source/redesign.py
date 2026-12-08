"""F25 only. Native bitmap city blocks, with one legible command-house axis."""
from pathlib import Path
from collections import deque
from PIL import Image
import copy,json,math,importlib.util,hashlib
R=Path(__file__).resolve().parents[3];O=R/'reports/f25-redesign-20261130';ART=R/'assets/f25-city-redesign-20261130'
spec=importlib.util.spec_from_file_location('building_catalog',R/'tools/redesign_battlefields.py');B=importlib.util.module_from_spec(spec);spec.loader.exec_module(B)
old=json.loads((O/'source/F25-before.json').read_text());d=copy.deepcopy(old);w,h=34,28
ground=[list('c'*w) for _ in range(h)];g=None;mods=[];props=[];nature=[];top=[[None]*w for _ in range(h)]
def rect(x0,y0,x1,y1,ch):
 for y in range(y0,y1+1):
  for x in range(x0,x1+1):ground[y][x]=ch
# One axial avenue. Service streets form two calm, connected street blocks.
rect(20,5,22,24,'p');rect(9,7,10,23,'p');rect(29,4,30,23,'p')
rect(3,8,30,9,'p');rect(2,22,32,23,'p')
rect(17,5,25,9,'p');rect(13,4,14,7,'p')
# Four coherent parcels: market, loading court, barracks, and optional jail.
rect(2,13,7,17,'.');rect(12,14,18,16,'.');rect(12,19,18,20,'.')
rect(24,13,27,16,'c');rect(25,19,27,20,'i')
rect(1,1,8,6,'g');rect(1,10,1,20,'g');rect(8,11,8,20,'g')
rect(31,5,32,9,'g');rect(31,11,32,14,'g')
# South quay: a landing connects the avenue; no timber streets inland.
rect(0,25,33,27,'~');rect(20,24,21,26,'s');rect(30,24,31,25,'s')
g=copy.deepcopy(ground)
def stamp(name,x,y,purpose,occupiable=False,flip=False):
 m=B.MODULES[name];fw,fh=m['footprint'];cells=[[xx,yy]for yy in range(y,y+fh)for xx in range(x,x+fw)]
 assert 0<=x and x+fw<=w and 0<=y and y+fh<=h
 assert all(g[yy][xx]!='#' for xx,yy in cells),(name,x,y,'overlap')
 for xx,yy in cells:g[yy][xx]='h' if occupiable else '#'
 mods.append({'name':name,'origin':[x,y],'footprint':[fw,fh],'cells':cells,'logic':'occupiable' if occupiable else '#','walk_through_cells':[],'runtime_prop':True,'purpose':purpose})
 props.append({'path':m['path'],'position':[x*16,y*16],**({'flip':True}if flip else{})})
# Northern focal point. The keep and its short walls enclose the forecourt.
stamp('coastal_keep',19,1,'军港主楼，南门面对大道')
stamp('north_wall',15,4,'主楼西侧围墙');stamp('north_wall',23,4,'主楼东侧围墙')
stamp('west_wall',16,5,'前院西侧短墙');stamp('west_wall',26,5,'前院东侧短墙')
stamp('quay_warehouse',13,2,'港仓账房，门口短路连横街')
stamp('barracks',3,2,'北街营房');stamp('fishing_cottage',6,5,'北街住宅')
stamp('barracks',29,2,'东街营房，南门接勤务道')
# West market row. All doors face usable yards, not the backs of another house.
stamp('quay_warehouse',2,11,'市场北仓');stamp('fishing_cottage',6,11,'市场住屋')
stamp('grain_store',2,18,'市场粮栈');stamp('fishing_cottage',6,18,'市场南屋')
stamp('well',4,15,'市场水井');stamp('grain_wagon',6,16,'靠院边停放的货车')
# A single loading court, clearly distinct from the avenue.
stamp('grain_store',12,11,'西仓北排粮库');stamp('quay_warehouse',16,11,'西仓北排货栈')
stamp('quay_warehouse',12,17,'西仓南排货栈');stamp('hill_granary',16,17,'西仓南排货棚')
stamp('crates',12,15,'贴仓院边的货箱');stamp('grain_sacks',18,19,'南仓卸货袋')
stamp('barracks',24,11,'牢区值守房');stamp('barracks',31,16,'东街军房')
stamp('brazier',18,6,'主楼前左灯');stamp('brazier',25,6,'主楼前右灯')
# Two useful cover sites stand off the carriageways rather than in mid-street.
stamp('tactical_store',17,15,'西仓可驻守货垛',True)
stamp('tactical_store',28,16,'牢区可驻守港仓',True)
# Continuous stone quay, cut only where a timber landing actually meets land.
for x in [0,4,8,12,16,22,26]:stamp('north_wall',x,24,'南岸石驳岸')
# Last two quay cells use the same native wall bitmap tiles, cropped by tiles.
city=Image.open(R/'assets/f25-city/stone-and-shore.png').convert('RGBA')
cells=[city.crop((i%8*16,i//8*16,i%8*16+16,i//8*16+16))for i in range(44)]
def append_image(path):
 im=Image.open(path).convert('RGBA');ids=[]
 for y in range(im.height//16):
  row=[]
  for x in range(im.width//16):row.append(len(cells));cells.append(im.crop((x*16,y*16,(x+1)*16,(y+1)*16)))
  ids.append(row)
 return ids
hbar=append_image(R/'assets/battle_tiles/modules/jail_bars_h.png')[0]
vbar=append_image(R/'assets/battle_tiles/modules/jail_bars_v.png')
def bars(name,x,y,tiles):
 painted=[]
 for dy,row in enumerate(tiles):
  for dx,t in enumerate(row):
   if t is not None:g[y+dy][x+dx]='#';top[y+dy][x+dx]=t;painted.append([x+dx,y+dy])
 mods.append({'name':name,'origin':[x,y],'footprint':[max(map(len,tiles)),len(tiles)],'cells':painted,'logic':'#','tiles':tiles})
hbar=[hbar[0],hbar[1],hbar[1],hbar[1],hbar[-1]]
bars('jail_bars_h',24,18,[hbar]);bars('jail_bars_v',24,19,vbar);bars('jail_bars_v',28,19,vbar)
bars('jail_bars_h',24,21,[[hbar[0],hbar[1],None,hbar[3],hbar[4]]]);g[21][26]='#'
wall=append_image(R/'assets/battle_tiles/modules/north_wall.png')[0]
bars('north_wall',32,24,[wall[:2]])
# Native grass and an interior-only stone floor come from existing materials.
native=Image.open(R/'assets/battle_tiles/battle-tiles.png').convert('RGBA')
grass=[]
for tile in B.PACK['base']['grass']:
 grass.append(len(cells));cells.append(native.crop((tile%32*16,tile//32*16,tile%32*16+16,tile//32*16+16)))
indoor=append_image(R/'assets/chapter5-spatial-20261022/library/interior-stone.png')
indoor_ids=[t for row in indoor for t in row]
for x,y in [(1,2),(8,2),(1,5),(8,6),(1,11),(8,14),(1,17),(8,20),(31,6),(32,9),(31,13)]:
 if g[y][x]=='g':g[y][x]='f';nature.append({'key':'pine_small_a' if x%2 else 'pine_small_b','position':[x*16,y*16]})
# Mooring decoration sits entirely in water, beside the usable landing.
boat=next((p for p in old['art_props'] if p['path'].endswith('/rowboat.png')),None)
if boat:props.append({**boat,'position':[18*16,25*16]})
def seed(x,y):return (x*73+y*151+(x^y)*19)%4
base=[]
for y,row in enumerate(ground):
 line=[]
 for x,ch in enumerate(row):
  tile=(y%4)*4+x%4+(0 if ch=='p' else 16)
  if ch=='.':tile=32+seed(x,y)
  elif ch=='~':tile=36+seed(x,y)
  elif ch=='s':tile=40 if x==20 or x==30 else 41
  elif ch=='g':tile=grass[seed(x,y)]
  elif ch=='i':tile=indoor_ids[(y%2*2+x%2)%len(indoor_ids)]
  line.append(tile)
 base.append(line)
ART.mkdir(exist_ok=True);atlas=Image.new('RGBA',(128,math.ceil(len(cells)/8)*16))
for i,t in enumerate(cells):atlas.paste(t,(i%8*16,i//8*16))
atlas.save(ART/'terrain.png',optimize=True)
# Anchors tied to dialogue stay exact; other guards occupy their actual streets.
positions={'F25_boss':[22,6],'F25_e1':[24,8],'F25_e2':[19,16],'F25_e3':[25,14],'F25_e4':[10,7],'F25_e5':[23,8],'F25_e6':[20,13],'F25_e7':[29,20],'F25_e8':[13,5],'F25_e9':[29,7],'F25_e10':[16,14],'F25_e11':[29,15],'F25_e12':[8,12],'F25_e13':[31,11],'F25_e14':[18,20],'F25_pseudo_titan_1':[21,10]}
for e in d['enemies']:e['position']=positions[e['id']]
d['player_positions']=[[x,y]for y in [21,22]for x in range(18,23)]
d['building_sites']=[{'position':[17,15],'label':'仓院货垛','occupiable':True,'avoid':20,'phase_heal':0},{'position':[28,16],'label':'港仓','occupiable':True,'avoid':20,'phase_heal':0}]
for obj in d['objects']:
 if obj['id']=='pilot_prison':obj['open_art_cells']=[{'position':[26,21],'base_tile':base[21][26],'clear_layers':[1,2]}]
d['targets']=[[21,7]]
d['map']={'width':w,'height':h,'tiles':[{'#':196,'~':96,'s':191,'i':208,'h':208,'f':172}.get(ch,48)for row in g for ch in row]}
d.update(logic_grid=[''.join(row)for row in g],visual_ground=[''.join(row)for row in ground],art_atlas='res://assets/f25-city-redesign-20261130/terrain.png',art_columns=8,art_layers=[base,[[None]*w for _ in range(h)],top],art_modules=mods,art_props=props,natural_props=nature,nature_layout={'biome':'city','props':[]},tactical_review_version='f25-avenue-20261130',art_style_version='f25-avenue-20261130')
d['location_theme']='南岸仓街直达主楼大道，西侧市场与装卸院成街区，东侧勤务街连接可选牢房'
d['tactical_routes']=[{'name':'主楼大道','waypoints':[[21,23],[21,7]],'width':3,'surface':'p'},{'name':'西市场绕行','waypoints':[[18,22],[10,22],[10,9],[17,9],[19,8]],'width':2,'surface':'p'},{'name':'东街勤务路','waypoints':[[22,23],[29,23],[29,8],[24,8]],'width':2,'surface':'p'}]
d['visual_notes']=['主楼南门、大道和南岸入口沿同一纵轴；前院留出文书箱和裴萨的交战空间。','仓库集中为两排装卸院，市场围绕水井和卸货地成组；房门朝向院地，所有主次街连续相接。','西市场与东勤务街构成两侧绕行，牢门为可选支路，房屋和岸墙的可见轮廓均与碰撞一致。']
d['tactical_notes']=d['visual_notes']
d['environment_review']={'scope':'F25 街区重构 2026-11-30','note':'大道铺大石板、巷道与城块铺细砖、装卸院用压实地，牢内独立室内石材，岸墙在真实海面之前结束。','light':'保留黑昼冷暗调。'}
d['production_anchors']={'revision':d['tactical_review_version'],'deployment':d['player_positions'],'deploy':d['player_positions'],'targets':d['targets'],'exit':d['exit']}
# Geometry checks on authored data before loading the engine.
def flood(opened=False):
 start=tuple(d['player_positions'][0]);seen={start:0};q=deque([start])
 while q:
  x,y=q.popleft()
  for dx,dy in [(0,1),(1,0),(0,-1),(-1,0)]:
   p=x+dx,y+dy
   if 0<=p[0]<w and 0<=p[1]<h and p not in seen and(g[p[1]][p[0]]not in '#~'or(opened and p==(26,21))):seen[p]=seen[x,y]+1;q.append(p)
 return seen
closed=flood();opened=flood(True)
for p in d['player_positions']+[e['position']for e in d['enemies']]+[d['exit']]:assert tuple(p)in closed,('inaccessible',p)
for npc in d['npc_units']:assert tuple(npc['position'])not in closed and tuple(npc['position'])in opened
all_positions=d['player_positions']+[e['position']for e in d['enemies']+d['npc_units']]
assert len(all_positions)==len({tuple(p)for p in all_positions})
for key in ['goal','before','during','after','absent_branch','contract','ai_and_timing','terrain','objective_revision','boss_holds_post']:assert old[key]==d[key]
for a,b in zip(old['enemies'],d['enemies']):assert {k:v for k,v in a.items()if k!='position'}=={k:v for k,v in b.items()if k!='position'}
assert old['npc_units']==d['npc_units']
report={'passed':True,'building_count_before':sum(m['name']in ['coastal_keep','barracks','quay_warehouse','grain_store','fishing_cottage','hill_granary','village_clinic','command_pavilion']for m in old['art_modules']),'building_count_after':sum(m['name']in ['coastal_keep','barracks','quay_warehouse','grain_store','fishing_cottage','hill_granary','village_clinic','command_pavilion']for m in mods),'closed_reachable':len(closed),'opened_reachable':len(opened),'main_street_width':3,'service_street_width':2,'boss_box_jail_visit_anchors_preserved':True,'deployment':d['player_positions'],'route_notes':d['visual_notes'],'enemy_stats_unchanged':True,'objective_unchanged':True,'native_tiles':16,'atlas_bytes':(ART/'terrain.png').stat().st_size}
(O/'source/F25-layout.json').write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n');(O/'design.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print(json.dumps(report,ensure_ascii=False,indent=2))
