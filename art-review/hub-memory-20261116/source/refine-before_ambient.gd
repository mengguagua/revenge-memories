extends RefCounted
## World-scale ambient motion, sharing accepted PixelFX sheets. No game RNG.
const FX="res://assets/map-ambient-20261112/"
var reef_key=""
var reef_cache:Dictionary={}
var audit:Dictionary={}
var tiles:Dictionary={}
const PEERS=[[0,-1,1],[1,0,2],[0,1,4],[-1,0,8],[1,-1,16],[1,1,32],[-1,1,64],[-1,-1,128]]

func mask_for(cells:Dictionary,cell:Vector2i)->int:
	var mask=0
	for p in PEERS:
		if cells.has(cell+Vector2i(p[0],p[1])):mask|=int(p[2])
	for p in [[16,1,2],[32,2,4],[64,4,8],[128,8,1]]:
		if not (mask&int(p[1]) and mask&int(p[2])):mask&=~int(p[0])
	return mask

func reef_visual(visual:Dictionary,world:Dictionary)->Dictionary:
	var key=str(visual.atlas)+str(visual.layers[0].hash())
	if key==reef_key:return reef_cache
	reef_key=key;reef_cache=visual.duplicate(false)
	reef_cache.layers=visual.layers.duplicate(false)
	for index in range(4):reef_cache.layers[index]=visual.layers[index].duplicate(true)
	if tiles.is_empty():tiles=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world_tiles/world-tiles.json"))
	var coast=tiles.families.filter(func(f):return f.name=="coast_sand")[0].tiles_by_mask
	var rocks=tiles.families.filter(func(f):return f.name=="rock_edge")[0].tiles_by_mask
	var island={Vector2i(44,46):true};var queue=[Vector2i(44,46)]
	while not queue.is_empty():
		var cell:Vector2i=queue.pop_front()
		for d in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var p=cell+d
			if p.x<0 or p.x>=int(world.width) or p.y<0 or p.y>=int(world.height) or island.has(p) or world.ground[p.y][p.x]=="sea":continue
			island[p]=true;queue.append(p)
	var rock_cells={}
	for cell in island:
		if (cell.x<=39 and cell.y<=46) or (cell.x>=45 and cell.y<=44) or (cell.y>=48 and cell.x>=44):rock_cells[cell]=true
	# Keep the real island outline and roads; exposed rock and sand replace its
	# broad, featureless green interior. This never changes routes or collision.
	for cell in island:
		var x=cell.x;var y=cell.y
		reef_cache.layers[0][y][x]=8+posmod(x*7+y*3,4)
		reef_cache.layers[1][y][x]=int(coast[str(mask_for(island,cell))])
		reef_cache.layers[2][y][x]=int(rocks[str(mask_for(rock_cells,cell))]) if rock_cells.has(cell) else null
		var road=visual.layers[3][y][x]
		if road!=null and int(road)<tiles.tiles.size() and tiles.tiles[int(road)].get("kind","")=="road":reef_cache.layers[3][y][x]=int(tiles.roads.sand[str(int(tiles.tiles[int(road)].route_mask))])
	var props=visual.get("natural_props",[]).duplicate(true)
	for p in [[38,44],[40,42],[46,43],[46,48],[39,48]]:
		props.append({"key":"stone_low","position":[p[0]*16,p[1]*16],"size":[32,16],"flip":p[0]%2==0})
	for p in [[41,43],[45,44],[42,48]]:props.append({"key":"brush","position":[p[0]*16,p[1]*16],"size":[16,16]})
	reef_cache.natural_props=props
	return reef_cache

func surface(ui,origin:Vector2)->void:
	var visible=ui._visible_native_rect();var world=ui.world;var time=float(ui.elapsed)
	var water_count=0
	for y in range(maxi(0,floori((visible.position.y-origin.y)/16)),mini(int(world.height),ceili((visible.end.y-origin.y)/16))):
		for x in range(maxi(0,floori((visible.position.x-origin.x)/16)),mini(int(world.width),ceili((visible.end.x-origin.x)/16))):
			if str(world.ground[y][x])!="sea" or posmod(x*37+y*19,23)>2:continue
			var frame=posmod(floori((time+posmod(x+y,9)*.2)*12),32)
			var source=Rect2((frame%8)*16,floori(float(frame)/8)*16,16,16)
			var at=origin+Vector2(x,y)*16
			ui.draw_texture_rect_region(ui._tex(FX+"sheen.png"),Rect2(at,Vector2(16,16)),source,Color(1,1,1,.5)*ui._second_chapter_world_tint(Vector2(x,y)))
			water_count+=1
	audit={"water_patches":water_count,"time":time,"uses_game_rng":false}

func air(ui,origin:Vector2)->void:
	var visible=ui._visible_native_rect();var time=float(ui.elapsed);var world=ui.world
	for y in range(maxi(0,floori((visible.position.y-origin.y)/16)),mini(int(world.height),ceili((visible.end.y-origin.y)/16))):
		for x in range(maxi(0,floori((visible.position.x-origin.x)/16)),mini(int(world.width),ceili((visible.end.x-origin.x)/16))):
			if str(world.ground[y][x]) not in ["grass","forest","sand"] or posmod(x*13+y*29,71)!=2:continue
			var age=fposmod(time+float(x+y)*.31,6)
			if age>1.4:continue
			var at=(origin+Vector2(x,y)*16+Vector2(floor(age*8),5)).round()
			ui.draw_polyline(PackedVector2Array([at,at+Vector2(4,-1),at+Vector2(8,-1)]),Color(.85,.86,.74,.35),1,false)

func tree(ui,prop:Dictionary,sprite:Dictionary,origin:Vector2,tint:Color)->bool:
	if sprite.get("kind","") not in ["forest","snow_forest"]:return false
	var size=Vector2(prop.get("size",sprite.size)[0],prop.get("size",sprite.size)[1]);var at=origin+Vector2(prop.position[0],prop.position[1])
	if not ui._visible_native_rect().intersects(Rect2(at,size)):return true
	var texture=ui._tex(str(sprite.path));var ratio=texture.get_size()/size
	for y in range(0,int(size.y),4):
		var h=mini(4,int(size.y)-y);var shift=1 if y<int(size.y*.4) and sin(ui.elapsed*TAU/7+float(prop.position[0])*.03-y*.04)>.6 else 0
		var dest=Rect2(at+Vector2(shift,y),Vector2(size.x,h))
		if prop.get("flip",false):dest.size.x=-dest.size.x
		ui.draw_texture_rect_region(texture,dest,Rect2(Vector2(0,y)*ratio,Vector2(size.x,h)*ratio),tint)
	return true
