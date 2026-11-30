extends RefCounted

const HEAL_ACTION := "f24_cyclops_heal"
const HEAL_RADIUS := 4
const BEAM_ATLAS := "res://assets/f24-lighthouse-20261124/lighthouse-beam.png"
const BEAM_SIZE := Vector2(116,58)
const BEAM_PIVOT := Vector2(104,41)
const BEAM_COLUMNS := 4
const BEAM_FRAMES := 30
const BEAM_FPS := 12

static func enabled(g) -> bool:
	return g.stage_id==204 and g.battle_data.has("f24_lamp")

static func white(g) -> bool:
	return g.flags.get("quest",{}).get("f24_lamp_white",false)

static func capture_cell(g) -> Vector2i:
	var point: Array=g.battle_data.f24_lamp.capture_cell
	return Vector2i(point[0],point[1])

static func update_control(g) -> void:
	var holder: Dictionary=g.unit_at(capture_cell(g))
	var side=str(holder.get("side",""))
	if side in ["player","enemy"]:
		g.flags.quest.f24_lamp_white=side=="player"
	sync_bonuses(g)

static func sync_bonuses(g) -> void:
	if not enabled(g):return
	var colour="white" if white(g) else "red"
	for unit in g.units:
		if unit.side=="enemy":unit.f24_lamp=colour
		else:unit.erase("f24_lamp")

static func combat_bonus(unit: Dictionary) -> int:
	return int(unit.get("side","")=="enemy" and unit.get("f24_lamp","")=="red" and not unit.get("mechanical_part_context",false))

static func movement_bonus(unit: Dictionary) -> int:
	return int(unit.get("side","")=="enemy" and unit.get("f24_lamp","")=="white")

static func draw_roof(canvas,origin: Vector2,g) -> void:
	var roof: Array=g.battle_data.f24_lamp.roof_position
	var at=origin+Vector2(roof[0],roof[1])
	var lit=white(g)
	var beam_tint=Color("#edf7ff") if lit else Color("#ff544a")
	var frame=posmod(floori(canvas.elapsed*BEAM_FPS),BEAM_FRAMES)
	var source=Rect2(Vector2(frame%BEAM_COLUMNS,floori(float(frame)/BEAM_COLUMNS))*BEAM_SIZE,BEAM_SIZE)
	var lens=at+Vector2(4,5)
	canvas.draw_texture_rect_region(canvas._tex(BEAM_ATLAS),Rect2(lens-BEAM_PIVOT,BEAM_SIZE),source,beam_tint)
	var rim=Color("#86a7b8") if lit else Color("#b94b42")
	var glass=Color("#f2fbff") if lit else Color("#ff6558")
	canvas.draw_rect(Rect2(at+Vector2(3,9),Vector2(3,5)),Color("#463d31"))
	canvas.draw_rect(Rect2(at+Vector2(1,1),Vector2(7,9)),Color("#2b2623"))
	canvas.draw_rect(Rect2(at+Vector2(2,3),Vector2(5,5)),rim)
	canvas.draw_rect(Rect2(at+Vector2(3,3),Vector2(3,4)),glass)
	canvas.draw_rect(Rect2(at+Vector2(4,3),Vector2(1,2)),Color.WHITE if lit else Color("#ffcf9f"))

static func heal_action(g,unit: Dictionary) -> Dictionary:
	if not enabled(g) or unit.side!="enemy" or not g.Mechanical.is_cyclops(unit) or not g.Mechanical.active(unit,"eye"):return {}
	if unit.get("acted",false) or int(unit.hp)<=0:return {}
	var origin: Vector2i=g.pos(unit)
	var allies: Array=g.living("enemy").filter(func(ally):return ally.id!=unit.id and not ally.get("hidden",false) and not ally.get("event_object",false))
	if not allies.any(func(ally):return _distance(origin,g.pos(ally))<=HEAL_RADIUS):return {}
	var wounded=allies.filter(func(ally):return int(ally.hp)<int(ally.max_hp))
	if wounded.is_empty():return {}
	var graph: Dictionary=g.reachable(unit)
	var best_cell=origin
	var best_heal=0
	for cell in graph.costs:
		if not g.can_stop(unit,cell):continue
		var healing=0
		for ally in wounded:
			var delta: Vector2i=cell-g.pos(ally)
			if maxi(absi(delta.x),absi(delta.y))==1:healing+=mini(5,int(ally.max_hp)-int(ally.hp))
		if healing>best_heal or (healing>0 and healing==best_heal and int(graph.costs[cell])<int(graph.costs[best_cell])):
			best_cell=cell
			best_heal=healing
	if best_heal>0:return {"destination":best_cell,"target":"","special":HEAL_ACTION}
	wounded.sort_custom(func(a,b):return _distance(origin,g.pos(a))<_distance(origin,g.pos(b)))
	return g._toward(unit,g.pos(wounded[0]))

static func apply_heal(g,unit: Dictionary) -> Dictionary:
	if not enabled(g) or unit.side!="enemy" or unit.get("acted",false) or int(unit.hp)<=0:return {}
	var changed: Array=g.Mechanical.heal_neighbours(g,unit)
	if not changed.is_empty():g.queue_pages([],"F24-EYE-HEAL")
	g.mark_wait(str(unit.id))
	return {"action":HEAL_ACTION,"changed":changed}

static func _distance(a: Vector2i,b: Vector2i) -> int:
	return absi(a.x-b.x)+absi(a.y-b.y)
