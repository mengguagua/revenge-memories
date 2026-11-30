extends RefCounted
## The terrain is derived from the turn. Only a real phase boundary deals damage.
const FIRST_EVENT="S22-TIDE-SOUTH"
const FINAL_EVENT="S22-TIDE-WEST"
const CHEST_EVENT="S22-RELICS-CHEST"

static func spec(g)->Dictionary:
	return g.battle_data.get("tides",{}) if g.stage_id==212 else {}

static func paint(g,changes:Array)->void:
	var width=int(g.battle_data.map.width)
	for entry in changes:
		var x=int(entry.cell[0])
		var y=int(entry.cell[1])
		g.battle_data.map.tiles[y*width+x]=int(entry.tile)
		g.battle_data.art_layers[0][y][x]=int(entry.art)

static func restore(g)->void:
	var tide=spec(g)
	if tide.is_empty():return
	if g.turn>=int(tide.flood_turn):
		paint(g,tide.south_flood)
		paint(g,tide.east_ebb)
	if g.turn>=int(tide.ebb_turn):paint(g,tide.west_ebb)

static func on_turn(g)->void:
	var tide=spec(g)
	if tide.is_empty() or g.phase!="player":return
	if g.turn==int(tide.flood_turn):
		restore(g)
		g.queue_lines("战场提示：潮水淹没了南洞口，西潮潭右半边露出了地面。",FIRST_EVENT)
		var north_bank=int(tide.south_flood[0].cell[1])-1
		for entry in tide.south_flood:north_bank=mini(north_bank,int(entry.cell[1])-1)
		var pushes=[]
		for actor in g.units:
			if int(actor.hp)<=0 or actor.get("hidden",false) or actor.side=="evacuated":continue
			if not tide.south_flood.any(func(entry):return _cell(entry)==g.pos(actor)):continue
			var origin=g.pos(actor)
			var landing=_landing(g,actor,origin,north_bank)
			actor.position=[landing.x,landing.y]
			actor.hp=maxi(0,int(actor.hp)-int(tide.damage))
			pushes.append({"id":str(actor.id),"from":[origin.x,origin.y],"to":actor.position.duplicate(),"hp":int(actor.hp)})
		for event in g.story_events:
			if event.get("key","")==FIRST_EVENT:event.tide_pushes=pushes
		for entry in pushes:
			if int(entry.hp)>0:continue
			var actor=g.find_unit(str(entry.id))
			actor.dead=true
			g.Summons.cleanup(g,actor)
			g.story_on_death(actor)
	elif g.turn==int(tide.ebb_turn):
		restore(g)
		g.queue_lines("战场提示：西潮潭已经退尽。沿露出的岩地可到达西洞口。",FINAL_EVENT)

static func _cell(entry:Dictionary)->Vector2i:
	return Vector2i(int(entry.cell[0]),int(entry.cell[1]))

static func _landing(g,actor:Dictionary,origin:Vector2i,north_bank:int)->Vector2i:
	# Prefer straight up. If occupied, search the nearest available dry shore.
	var width=int(g.battle_data.map.width)
	for y in range(north_bank,-1,-1):
		for dx in range(width):
			for x in ([origin.x] if dx==0 else [origin.x-dx,origin.x+dx]):
				var target=Vector2i(x,y)
				if g.in_bounds(target) and g.category(target)!=7 and g.movement_cost(actor,target)<255 and g.unit_at(target).is_empty():
					return target
	# The southern hall has more free landing cells than the maximum roster.
	return origin
