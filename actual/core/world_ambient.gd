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

# The road layer and world graph stay intact as the snow retreats from the west.
func _thaw_edge(visual:Dictionary, props:Array) -> void:
	if visual.has("node_climates"):return
	var line := [46,46,46,45,45,44,44,44,45,45,46,46,45,45,44,44,44,45,45,46,46,45,44,44,45]
	var snow := {}
	for x in range(2,line.size()):
		for y in range(line[x],48):
			if visual.ground[y][x] != "sea":snow[Vector2i(x,y)] = true
	var edge = tiles.families.filter(func(f):return f.name=="snow_edge")[0].tiles_by_mask
	for p in snow:
		if p.y>=46 or p.x==2:continue
		var mask = mask_for(snow,p)
		reef_cache.layers[0][p.y][p.x]=tiles.base_tiles.grass[posmod(p.x*3+p.y,4)]
		reef_cache.layers[1][p.y][p.x]=edge[str(mask)]
		var road=visual.layers[3][p.y][p.x]
		if road!=null and road in tiles.roads.grass.values():
			var direction=tiles.roads.grass.find_key(road)
			reef_cache.layers[3][p.y][p.x]=tiles.roads.snow[direction]
	for prop in props:
		var cell = Vector2i(int(prop.position[0])/16,int(prop.position[1])/16)
		if snow.has(cell) and str(prop.key).begins_with("pine_"):
			prop.key=str(prop.key).replace("pine_","snow_")

func reef_visual(visual:Dictionary,world:Dictionary)->Dictionary:
	var key=str(visual.atlas)+str(visual.layers[0].hash())
	if key==reef_key:return reef_cache
	reef_key=key;reef_cache=visual.duplicate(false)
	reef_cache.layers=visual.layers.duplicate(false)
	for index in range(4):reef_cache.layers[index]=visual.layers[index].duplicate(true)
	if tiles.is_empty():tiles=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world_tiles/world-tiles.json"))
	var coast=tiles.families.filter(func(f):return f.name=="coast_grass")[0].tiles_by_mask
	var sand=tiles.families.filter(func(f):return f.name=="sand_edge")[0].tiles_by_mask
	var island={Vector2i(44,46):true};var queue=[Vector2i(44,46)]
	while not queue.is_empty():
		var cell:Vector2i=queue.pop_front()
		for d in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var p=cell+d
			if p.x<0 or p.x>=int(world.width) or p.y<0 or p.y>=int(world.height) or island.has(p) or world.ground[p.y][p.x]=="sea":continue
			island[p]=true;queue.append(p)
	var sand_cells={}
	for cell in island:
		if (cell.x<=40 and cell.y>=45) or (cell.x>=45 and cell.y<=45) or (cell.y>=48 and cell.x>=44):
			if (mask_for(island,cell)&15)==15:sand_cells[cell]=true
	# Retain the green island and its real coastline. Small beaches and low
	# natural rocks replace the purple rock-edge overlay; navigation is unchanged.
	for cell in island:
		var x=cell.x;var y=cell.y
		reef_cache.layers[0][y][x]=posmod(x*7+y*3,4)
		reef_cache.layers[1][y][x]=int(coast[str(mask_for(island,cell))])
		reef_cache.layers[2][y][x]=int(sand[str(mask_for(sand_cells,cell))]) if sand_cells.has(cell) else null
	var props=visual.get("natural_props",[]).duplicate(true)
	_thaw_edge(visual,props)
	for p in [[38,44],[45,43],[44,48]]:
		props.append({"key":"outcrop","position":[p[0]*16,p[1]*16],"size":[32,24],"flip":p[0]%2==0})
	for p in [[39,47],[46,46],[42,42]]:props.append({"key":"boulder","position":[p[0]*16,p[1]*16],"size":[16,16]})
	for p in [[41,44],[43,43],[42,48]]:props.append({"key":"brush","position":[p[0]*16,p[1]*16],"size":[16,16]})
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
