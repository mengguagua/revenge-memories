extends RefCounted
## F25's watch, reinforcements and extraction share the normal battle turn state.
const DEPARTURE := "f25_departure"
const PRISON_GATE := "pilot_prison"
const PRISONERS := ["sailors0", "sailors1"]
const FACING := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIRECTION_NAMES := ["北", "东", "南", "西"]
const SEARCH_RANGE := 4

static func enabled(g) -> bool:
	return g.stage_id == 205 and g.battle_data.has("infiltration")

static func open_prison(g) -> void:
	g.flags.quest.f25_prison_open_turn = g.turn
	if g.ChapterTwoStory.harbor_pilot_available(g):
		g.ChapterTwoStory.queue_talk(g, "sailors1")

static func restore_prison(g) -> void:
	if not enabled(g) or g.mode != "battle" or not g.battle_outcome.is_empty():return
	var quest: Dictionary = g.flags.quest
	if quest.objects.get(PRISON_GATE,false) and not quest.has("f25_prison_open_turn"):
		# Old checkpoints do not record when the gate opened.
		open_prison(g)

static func prisoner(g, unit: Dictionary) -> bool:
	return enabled(g) and unit.get("id","") in PRISONERS

static func can_flee(g, unit: Dictionary) -> bool:
	return prisoner(g,unit) and not unit.get("locked",false) and g.turn > int(g.flags.quest.get("f25_prison_open_turn",g.turn))

static func pending_escape(g) -> Array:
	if not enabled(g) or g.phase != "player" or not g.battle_outcome.is_empty():return []
	return g.living("player").filter(func(u):return not u.get("acted",false) and can_flee(g,u))

static func alerted(g) -> bool:
	return bool(g.flags.get("quest", {}).get("f25_alarm", false))

static func can_see(unit: Dictionary) -> bool:
	return unit.get("side") == "enemy" and int(unit.get("hp", 0)) > 0 and not unit.get("hidden", false) and int(unit.get("f25_sight", 0)) > 0

static func watched_unit(unit: Dictionary) -> bool:
	return unit.get("side") == "player" and not unit.get("hidden", false) and not unit.get("locked", false) and int(unit.get("hp", 0)) > 0

static func sight_cells(g, unit: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not can_see(unit):return cells
	var start: Vector2i = g.pos(unit)
	var forward: Vector2i = FACING[int(unit.f25_facing)]
	var side := Vector2i(-forward.y, forward.x)
	var depth := int(unit.f25_sight)
	for distance in range(1, depth + 1):
		var spread := mini(distance, depth - distance)
		for offset in range(-spread, spread + 1):
			var cell := start + forward * distance + side * offset
			if g.in_bounds(cell) and _clear_sight(g, start, cell):cells.append(cell)
	return cells

static func facing_text(unit: Dictionary) -> String:
	return DIRECTION_NAMES[int(unit.f25_facing)]

static func _clear_sight(g, start: Vector2i, target: Vector2i) -> bool:
	var dx := absi(target.x - start.x)
	var dy := -absi(target.y - start.y)
	var step := Vector2i(signi(target.x - start.x), signi(target.y - start.y))
	var error := dx + dy
	var cell := start
	while cell != target:
		var old := cell
		var twice := 2 * error
		if twice >= dy:
			error += dy
			cell.x += step.x
		if twice <= dx:
			error += dx
			cell.y += step.y
		# A ray cannot pass between the touching corners of two buildings.
		if old.x != cell.x and old.y != cell.y:
			if g.category(Vector2i(old.x, cell.y)) == 12 and g.category(Vector2i(cell.x, old.y)) == 12:return false
		if g.category(cell) == 12:return false
	return true

static func visibility(g) -> Dictionary:
	var seen := {}
	for guard in g.living("enemy"):
		for cell in sight_cells(g, guard):seen[cell] = true
	return seen

static func raise_alarm(g, attack: bool = false, seen_at: Vector2i = Vector2i(-1,-1)) -> void:
	if not enabled(g) or alerted(g) or not g.battle_outcome.is_empty():return
	g.flags.quest.f25_alarm = true
	var contact: Vector2i = seen_at if g.in_bounds(seen_at) else g.cursor
	g.flags.quest.f25_contact = [contact.x,contact.y]
	for guard in g.living("enemy"):
		if guard.id != g.battle_data.boss_id and guard.get("behavior","") in ["guard","guard_exit"]:
			guard.guard_alerted = true
	var reason := "我方发动了攻击。" if attack else "巡兵发现了队伍。"
	g.queue_lines("战场提示：" + reason + "警报已经响起，各处守军会离岗围攻！", "F25-ALARM")

static func check_positions(g) -> void:
	if not enabled(g) or alerted(g) or not g.battle_outcome.is_empty():return
	var seen := visibility(g)
	for actor in g.living("player"):
		if watched_unit(actor) and seen.has(g.pos(actor)):
			raise_alarm(g,false,g.pos(actor))
			return

static func move_exposed(g, unit: Dictionary, path: Array) -> bool:
	if not enabled(g) or alerted(g) or not watched_unit(unit):return false
	var seen := visibility(g)
	return path.any(func(cell):return seen.has(cell))

static func prefer_hidden_path(g, unit: Dictionary, normal: Array[Vector2i]) -> Array[Vector2i]:
	if normal.size() < 2 or not enabled(g) or alerted(g) or not watched_unit(unit):return normal
	var seen := visibility(g)
	var destination: Vector2i = normal[-1]
	if seen.has(destination) or not normal.any(func(cell):return seen.has(cell)):return normal
	var start: Vector2i = normal[0]
	var graph: Dictionary = g.reachable(unit)
	var costs := {start:0}
	var previous := {}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		open.sort_custom(func(a, b):return costs[a] < costs[b])
		var cell: Vector2i = open.pop_front()
		if cell == destination:
			var path: Array[Vector2i] = [cell]
			while path[0] != start:path.push_front(previous[path[0]])
			return path
		for heading in FACING:
			var next: Vector2i = cell + heading
			if seen.has(next) or not graph.costs.has(next):continue
			var cost := int(costs[cell]) + int(g.movement_cost(unit, next))
			if cost > g.Items.movement(unit) or cost >= int(costs.get(next, 255)):continue
			costs[next] = cost
			previous[next] = cell
			if not open.has(next):open.append(next)
	return normal

static func patrol_action(g, unit: Dictionary) -> Dictionary:
	var destination: Vector2i = g.pos(unit)
	var patrol: Array = unit.get("f25_patrol", [])
	var index := patrol.find_custom(func(point):return Vector2i(point[0],point[1])==destination)
	if index >= 0:
		var step: Array = patrol[(index + 1) % patrol.size()]
		var next := Vector2i(step[0], step[1])
		if g.can_stop(unit, next) and g.movement_cost(unit, next) < 255:destination = next
	return {"destination":destination,"target":""}

static func finish_patrol(g, unit: Dictionary, path: Array) -> void:
	if not can_see(unit) or alerted(g):return
	if path.size() >= 2:
		var last_step: Vector2i = path[-1] - path[-2]
		var direction := FACING.find(last_step)
		if direction >= 0:unit.f25_facing = direction
	check_positions(g)

static func search_cells(g, guard: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var origin: Vector2i = g.pos(guard)
	for y in range(-SEARCH_RANGE,SEARCH_RANGE+1):
		for x in range(-SEARCH_RANGE,SEARCH_RANGE+1):
			var cell := origin+Vector2i(x,y)
			if absi(x)+absi(y) <= SEARCH_RANGE and g.in_bounds(cell) and _clear_sight(g,origin,cell):cells.append(cell)
	return cells

static func search_targets(g, guard: Dictionary) -> Array:
	var origin: Vector2i = g.pos(guard)
	var targets: Array = []
	for actor in g.living("player"):
		if not watched_unit(actor):continue
		var cell: Vector2i = g.pos(actor)
		var distance := absi(cell.x-origin.x)+absi(cell.y-origin.y)
		if distance <= SEARCH_RANGE and _clear_sight(g,origin,cell):targets.append(actor)
	if not targets.is_empty():
		var contact: Vector2i = g.pos(targets[0])
		g.flags.quest.f25_contact = [contact.x,contact.y]
	return targets.map(func(actor):return str(actor.id))

static func search_action(g, guard: Dictionary) -> Dictionary:
	if guard.id == g.battle_data.boss_id:
		return {"destination":g.pos(guard),"target":""}
	var contact: Array = g.flags.quest.f25_contact
	var target := Vector2i(contact[0],contact[1])
	var action: Dictionary = g._toward(guard,target)
	if action.destination != g.pos(guard):return action
	var reachable: Dictionary = g.reachable(guard).costs
	for offset in range(FACING.size()):
		var heading: Vector2i = FACING[(int(guard.enemy_slot)+int(g.turn)+offset)%FACING.size()]
		var next: Vector2i = g.pos(guard)+heading
		if absi(next.x-target.x)+absi(next.y-target.y) > 2:continue
		if reachable.has(next) and g.can_stop(guard,next):
			action.destination = next
			break
	return action

static func initialize(g) -> void:
	if not enabled(g):return
	g.flags.quest.merge({"f25_alarm":false, "f25_contact":[], "f25_wave":0, "f25_waiting":0, "f25_spawned":0}, true)

static func enemy_slots(stage: Dictionary) -> int:
	var waves: Array = stage.get("infiltration",{}).get("waves",[])
	if waves.is_empty():return 20
	var reserve := 0
	for wave in waves:reserve += wave.units.size()
	return maxi(20, stage.get("enemies",[]).size() + reserve)

static func next_turn(g) -> int:
	var waves: Array = g.battle_data.infiltration.waves
	var next := int(g.flags.quest.get("f25_wave", 0))
	return int(waves[next].turn) if next < waves.size() else -1

static func reinforcement_plan(stage: Dictionary) -> Array[Dictionary]:
	var infiltration: Dictionary = stage.infiltration
	var gates: Array = infiltration.entrances
	var plan: Array[Dictionary] = []
	for wave in infiltration.waves:
		for profile in wave.units:
			var gate := plan.size() % gates.size()
			var gate_index := floori(float(plan.size()) / gates.size())
			plan.append({"turn":int(wave.turn), "profile":profile, "gate":gate, "position":gates[gate].cells[gate_index]})
	return plan

static func on_enemy_phase(g) -> void:
	if not enabled(g) or g.phase != "enemy":return
	var q: Dictionary = g.flags.quest
	while next_turn(g) >= 0 and g.turn >= next_turn(g):
		q.f25_wave = int(q.f25_wave) + 1
	var waves: Array = g.battle_data.infiltration.waves
	var released := 0
	for wave in waves.slice(0,int(q.f25_wave)):released += wave.units.size()
	q.f25_waiting = maxi(0,released - int(q.f25_spawned))
	if int(q.f25_waiting) > 0:_field_reinforcements(g, q, reinforcement_plan(g.battle_data))
	check_positions(g)

static func _field_reinforcements(g, q: Dictionary, plan: Array[Dictionary]) -> void:
	# Remove fielded casualties when their slots are needed again. Keep Pesa's
	# record for the objective and preserve ascending enemy-slot AI order.
	g.units = g.units.filter(func(u):return u.side != "enemy" or (int(u.hp) > 0 and not u.get("escaped",false)) or u.id == g.battle_data.boss_id)
	var slots := {}
	for enemy in g.units:
		if enemy.side == "enemy":slots[int(enemy.enemy_slot)] = true
	var gates: Array = g.battle_data.infiltration.entrances
	var deployed := 0
	for _i in range(mini(int(q.f25_waiting), enemy_slots(g.battle_data) - slots.size())):
		var order: Dictionary = plan[int(q.f25_spawned)]
		var entry := _free_entry(g, gates, order)
		if entry.is_empty():break
		var slot := 0
		while slots.has(slot):slot += 1
		slots[slot] = true
		q.f25_spawned = int(q.f25_spawned) + 1
		var unit := _reinforcement(g, slot, str(order.profile), int(q.f25_spawned), entry)
		g.units.append(unit)
		deployed += 1
	q.f25_waiting = int(q.f25_waiting) - deployed
	if deployed > 0:g.log_lines.append("潮狩军从街口增派了%d名守军。" % deployed)

static func _free_entry(g, gates: Array, order: Dictionary) -> Dictionary:
	var home: Array = order.position
	var start_gate := int(order.gate)
	if g.unit_at(Vector2i(home[0],home[1])).is_empty():
		return {"position":home,"facing":int(gates[start_gate].facing)}
	for step in range(gates.size()):
		var gate: Dictionary = gates[(start_gate + step) % gates.size()]
		for cell in gate.cells:
			if g.unit_at(Vector2i(cell[0], cell[1])).is_empty():
				return {"position":cell,"facing":int(gate.facing)}
	return {}

static func _reinforcement(g, slot: int, profile_id: String, serial: int, entry: Dictionary) -> Dictionary:
	var profile: Dictionary = g.battle_data.infiltration.recruit_profiles[profile_id]
	var source_index: int = g.battle_data.enemies.find_custom(func(unit):return unit.id == profile.source)
	var unit: Dictionary = g.battle_data.enemies[source_index].duplicate(true)
	for key in ["f25_patrol","objective_boss","battle_guard","guard_alerted","behavior","drop","drop_item","drop_item_id","drop_chance"]:
		unit.erase(key)
	unit.merge(profile.get("overrides",{}),true)
	unit.name_zh = str(profile.name)
	unit.id = "F25_watch_%d" % serial
	unit.position = entry.position.duplicate()
	unit.enemy_slot = slot
	unit.f25_facing = entry.facing
	unit.f25_sight = 4
	unit.no_drop = true
	unit.acted = false
	g.Mechanical.prepare(unit)
	g.EnemyExperience.prepare(g.stage_id, [unit])
	return unit
