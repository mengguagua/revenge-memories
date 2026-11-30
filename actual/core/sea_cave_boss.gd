extends RefCounted
## S22's altar gives the guardian one summon action per enemy phase for three turns.
const SPECIAL="s22_altar_summon"

static func applies(game,unit:Dictionary)->bool:
	return game.stage_id==212 and game.battle_data.has("cave_altar") and unit.get("side","")=="enemy" and unit.id==game.battle_data.boss_id

static func action(game,unit:Dictionary,gather:bool)->Dictionary:
	var spec:Dictionary=game.battle_data.cave_altar
	var decision=game.EnemyRoles.base(game,unit)
	if int(unit.hp)<=0 or unit.get("acted",false) or gather:return decision
	if game.turn>int(spec.turns):
		var attacker=unit.duplicate(false)
		attacker.guard_alerted=true
		return game.CampaignTactics.action(game,attacker)
	if game.phase=="enemy" and int(unit.hp)>int(spec.hp_cost):
		decision.special=SPECIAL
	return decision

static func summon(game,caster:Dictionary)->Dictionary:
	if not applies(game,caster) or game.phase!="enemy" or caster.get("acted",false):return {}
	var spec:Dictionary=game.battle_data.cave_altar
	if game.turn>int(spec.turns) or int(caster.hp)<=int(spec.hp_cost):return {}
	var template=game.battle_data.enemies.filter(func(unit):return unit.id==spec.minion)[0]
	# Leave the stonework above the recovery tile clear so the newly
	# materialized creature has a separate silhouette on the battlefield.
	var altar=game.battle_data.recovery_sites[0].position
	var stonework=Vector2i(int(altar[0]),int(altar[1])-1)
	var spawned=game._summon(caster,int(template.class_id),1,{"avoid_objectives":true,"excluded_cells":[stonework]})
	if spawned.is_empty():
		game.mark_wait(str(caster.id))
		return {}
	var minion=game.find_unit(str(spawned[0]))
	for field in ["name_zh","level","hp","max_hp","strength","skill","speed","luck","defence","resistance","move"]:
		minion[field]=template[field]
	# A new enemy becomes active on the next enemy phase. Its legal slot and
	# ownership come from the normal summon allocator.
	minion.acted=true
	minion.ai_flags=0
	minion.raw_ai_flags=0
	minion.no_drop=true
	game.EnemyExperience.prepare(game.stage_id,[minion])
	var cost=int(spec.hp_cost)
	caster.hp=int(caster.hp)-cost
	game.mark_wait(str(caster.id))
	return {"action":SPECIAL,"spawned":spawned,"spell_name":str(spec.spell_name),"hp_cost":cost}
