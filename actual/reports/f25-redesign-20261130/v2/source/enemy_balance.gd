extends SceneTree
const State = preload("res://core/game_state.gd")
const Stats = preload("res://core/equipment_comparison.gd")
func _initialize() -> void:
	call_deferred("run")

func describe(g: State, unit: Dictionary) -> Dictionary:
	var actor = g.combatant_at(unit, g.pos(unit))
	var equipped := Stats.stats(actor)
	var out := {
		"id":unit.id, "name":unit.name_zh, "class":unit.class_name_zh, "level":int(unit.level), "position":unit.position,
		"hp":int(unit.hp), "strength":int(unit.strength), "skill":g.Traits.skill(unit), "speed":int(unit.speed),
		"luck":int(unit.luck), "defence":int(unit.defence), "resistance":int(unit.resistance), "move":int(unit.move),
		"weapon":Stats.held_name(unit), "weapon_id":int(unit.get("item_id",0)), "attack":equipped.power,
		"effective_speed":equipped.speed, "effective_defence":equipped.defence, "effective_resistance":equipped.resistance,
		"range":Stats.range_name(equipped.reach), "facing":g.F25Infiltration.facing_text(unit), "sight":int(unit.f25_sight),
	}
	if g.Mechanical.is_puppet(unit):out.parts=unit.parts
	return out

func run() -> void:
	var g=State.new()
	g.new_game()
	g.cleared_stages.append(105)
	g.flags.chapter1_complete=true
	assert(g.begin_chapter_two())
	g.world_node=int(g.stages[205].node)
	assert(g.start_battle(205))
	var initial=g.living("enemy").map(func(unit):return describe(g,unit))
	var waves=[]
	for turn in range(1,15):
		var current=int(g.flags.quest.f25_spawned)
		g.next_phase()
		if turn%2==0:
			var landed=g.living("enemy").filter(func(unit):return str(unit.id).begins_with("F25_watch_") and int(str(unit.id).trim_prefix("F25_watch_"))>current)
			waves.append({"turn":turn,"spawned":landed.map(func(unit):return describe(g,unit)),"waiting":int(g.flags.quest.f25_waiting)})
		g.next_phase()
	var data={"initial":initial,"waves":waves,"enemy_slots":g.enemy_slot_limit(),"plan":g.F25Infiltration.reinforcement_plan(g.battle_data),"entrances":g.battle_data.infiltration.entrances,
		"scope":"Fresh F25 infiltration battle, real stats and spawn resolution in Godot. No casualties or enemy movement between these launch samples."}
	var file=FileAccess.open("res://reports/f25-redesign-20261130/v2/enemy-balance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"  "));file.close()
	quit()
