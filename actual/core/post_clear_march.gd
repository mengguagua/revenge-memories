extends RefCounted
## Auto-finish only destinations that are part of a live battle objective.

static func next_step(g) -> Dictionary:
	if g.mode!="battle" or g.phase!="player" or not g.battle_outcome.is_empty():return {}
	if g.stage_id not in [101,111,112,202,206,211,212,301,304,305]:return {}
	if not g.living("enemy").is_empty() or not g.canto_actor().is_empty():return {}
	if not g.battle_data.reinforcements.is_empty() and not g.flags.quest.get("reinforced",false):return {}
	var q:Dictionary=g.flags.quest
	var destination=Vector2i(g.battle_data.exit[0],g.battle_data.exit[1])
	var ids:Array=[]
	match int(g.stage_id):
		101:ids=["M11_refugees0","M11_refugees1"]
		111:ids=["S11_miners0","S11_miners1"]
		112:
			ids=["medicine_wagon"]
			destination=Vector2i(g.battle_data.targets[0][0],g.battle_data.targets[0][1])
		202:ids=["prisoners_0","prisoners_1","prisoners_2","lord"]
		206:
			if g.event_boats().any(func(boat):return int(boat.hp)>0 and not boat.arrived):return {"advance":true}
		211:ids=["patients0","patients1"]
		212:ids=["old_sailor","wounded"]
		301:ids=["detained0","detained1"]
		304:
			if q.objects.get("ship_lock",false) and q.objects.get("mooring",false):ids=["eileen"]
		305:
			if q.objects.get("guide_notes",false):ids=["eileen"]
	var active=false
	var wait_for_turn=false
	for id in ids:
		var unit:Dictionary=g.find_unit(id)
		if unit.is_empty() or unit.side!="player" or int(unit.hp)<=0 or unit.get("locked",false) or unit.get("hidden",false):continue
		if id=="lord" and g.party.has("lord"):continue
		active=true
		var action:Dictionary=g._toward(unit,destination)
		if g.pos(unit)==destination or action.destination!=g.pos(unit):
			if not unit.acted:return {"actor":unit,"path":g.path_to(unit,action.destination)}
			wait_for_turn=true
			continue
		# A party member can step aside when occupying an otherwise reachable exit.
		var blocker:Dictionary=g.unit_at(destination)
		if blocker.get("side","")!="player" or not g.party.has(blocker.get("id","")) or ids.has(blocker.id):continue
		if not g.reachable(unit,true).costs.has(destination):continue
		for delta in g.DIRECTIONS:
			var cell=destination+delta
			if not g.can_stop(blocker,cell):continue
			var path:Array=g.path_to(blocker,cell)
			if path.size()!=2:continue
			if not blocker.acted:return {"actor":blocker,"path":path}
			wait_for_turn=true
			break
	var tide:Dictionary=g.SeaCaveTides.spec(g)
	if active and not tide.is_empty():
		if g.turn<int(tide.flood_turn) and tide.south_flood.any(func(entry):return not g.unit_at(Vector2i(entry.cell[0],entry.cell[1])).is_empty()):
			return {}
		if g.turn<int(tide.ebb_turn):wait_for_turn=true
	return {"advance":true} if wait_for_turn else {}
