extends RefCounted
## Conservative cover attacks for armed escorts. No RNG or speculative kills.
const Rules=preload("res://core/combat_rules.gd")
const Items=preload("res://core/item_rules.gd")
const DIRECTIONS=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]

static func safe_attack(game,unit: Dictionary,minimum_hp_ratio:float=0.6,allowed_cells:Dictionary={}) -> Dictionary:
	if int(unit.hp)<=0 or unit.get("acted",false) or float(unit.hp)<float(unit.max_hp)*minimum_hp_ratio:return {}
	var graph=game.reachable(unit);var best={};var score=-INF
	var cells=graph.costs.keys()
	cells.sort_custom(func(a,b):return a.y<b.y if a.y!=b.y else a.x<b.x)
	for cell in cells:
		if not allowed_cells.is_empty() and not allowed_cells.has(cell):continue
		if not game.can_stop(unit,cell):continue
		if game.stage_id==101 and str(unit.id) in ["M11_refugees0","M11_refugees1"] and not _has_cover(game,cell):continue
		var risk=evaluate(game,unit,cell)
		if not risk.safe_position:continue
		var attack=game.combatant_at(unit,cell)
		for target in game.living("enemy"):
			var distance=_distance(cell,game.pos(target))
			if not Rules.can_attack(attack,distance) or Rules.attack_blocked(attack,target):continue
			var counter=Rules.default_counter(game.combatant_at(target,game.pos(target)),distance)
			var strikes=Rules.strike_sequence(attack,counter,distance)
			var damage=_damage(counter,unit,game.terrain_avoid(cell))
			var counter_loss=strikes.count("defender")*damage
			var total=counter_loss+int(risk.incoming)
			var reserve=maxi(5,ceili(int(unit.max_hp)*.35))
			if int(unit.hp)-total<reserve:continue
			if int(risk.threats)>=2 and total>int(unit.max_hp)*.30:continue
			var own=Rules.attack_stats(attack,target,game.terrain_avoid(game.pos(target)))
			var value=float(own.damage)*float(own.hit)/100.0-total*2-float(graph.costs[cell])*.1
			if value>score:
				score=value
				best={"destination":cell,"target":str(target.id),"spell_id":-1,"support":false,"teleport":false,
					"reason":"safe_escort_attack","risk":{"threats":risk.threats,"incoming":risk.incoming,"counter":counter_loss,"hp_reserve":int(unit.hp)-total}}
	return best

static func _has_cover(game,cell:Vector2i)->bool:
	for ally in game.living("player"):
		if not ally.get("neutral",false) and not ally.get("temporary",false) and _distance(cell,game.pos(ally))<=2:return true
	return false

static func disengage(game,unit:Dictionary,prefer_distance:bool=false)->Dictionary:
	# Armed refugees can stop volunteering to attack when hurt, but must not
	# then freeze on the exposed tile chosen on their previous turn.
	var origin=game.pos(unit);var current=evaluate(game,unit,origin)
	if int(current.incoming)<=0:return {}
	var graph=game.reachable(unit);var best={};var best_loss=int(current.incoming);var best_cover=999
	var enemies=game.living("enemy") if prefer_distance else []
	var origin_distance=_nearest_enemy(game,origin,enemies)
	var best_distance=origin_distance
	for cell in graph.costs:
		if cell==origin or not game.can_stop(unit,cell):continue
		var risk=evaluate(game,unit,cell);var loss=int(risk.incoming)
		var distance=_nearest_enemy(game,cell,enemies)
		if loss>int(current.incoming) or (loss==int(current.incoming) and distance<=origin_distance):continue
		var cover=999
		for ally in game.living("player"):
			if not ally.get("neutral",false) and not ally.get("temporary",false):cover=mini(cover,_distance(cell,game.pos(ally)))
		if loss<best_loss or (loss==best_loss and (distance>best_distance or (distance==best_distance and cover<best_cover))):
			best_loss=loss;best_cover=cover;best_distance=distance
			best={"destination":cell,"target":"","reason":"escort_disengage","risk_before":current.incoming,"risk_after":loss}
	return best

static func _nearest_enemy(game,cell:Vector2i,enemies:Array)->int:
	var distance=999
	for enemy in enemies:distance=mini(distance,_distance(cell,game.pos(enemy)))
	return distance

static func _distance(a: Vector2i,b: Vector2i) -> int:
	return absi(a.x-b.x)+absi(a.y-b.y)

static func _damage(attacker: Dictionary,defender: Dictionary,avoid: int) -> int:
	var stats=Rules.attack_stats(attacker,defender,avoid)
	# Forecast the full damage rather than relying on a miss. Any possible
	# critical is included; escorts never need to gamble on surviving it.
	return int(stats.damage)*(3 if int(stats.critical)>0 else 1)

static func evaluate(game,unit: Dictionary,cell: Vector2i) -> Dictionary:
	var occupied={}
	for actor in game.units:
		if int(actor.hp)>0 and actor.side!="evacuated" and str(actor.id)!=str(unit.id):occupied[game.pos(actor)]=actor
	occupied[cell]=unit
	var threats=0;var incoming=0
	var defender=game.combatant_at(unit,cell)
	for enemy in game.living("enemy"):
		if enemy.get("locked",false) or enemy.get("hidden",false) or enemy.get("offering_surrender",false):continue
		if not Rules.can_attack(enemy) or Rules.attack_blocked(enemy,unit):continue
		var graph=_enemy_reach(game,enemy,occupied)
		var worst=0
		for at in graph:
			if occupied.has(at) and str(occupied[at].id)!=str(enemy.id):continue
			var distance=_distance(at,cell)
			var attack=Rules.attack_context(game.combatant_at(enemy,at),distance)
			if not Rules.can_attack(attack,distance):continue
			var sequence=Rules.strike_sequence(attack,Rules.default_counter(defender,distance),distance)
			worst=maxi(worst,sequence.count("attacker")*_damage(attack,unit,game.terrain_avoid(cell)))
		if worst>0:threats+=1;incoming+=worst
	return {"threats":threats,"incoming":incoming,"safe_position":threats<3}

static func _enemy_reach(game,enemy: Dictionary,occupied: Dictionary) -> Dictionary:
	var start=game.pos(enemy);var costs={start:0};var queue=[start]
	if Rules.platform_bow(game.combatant_at(enemy,start)):return costs
	# A guard can leave its post when a combatant enters its threat range.
	# Forecast its real movement rather than inviting escorts into a false
	# safe zone. Explicit, finite deployment delays remain stationary.
	var advance_turn=maxi(int(enemy.get("advance_after",0)),game.CampaignTactics.boss_advance_turn(game,enemy))
	var budget=0 if game.turn<advance_turn else Items.movement(enemy)
	while not queue.is_empty():
		queue.sort_custom(func(a,b):return costs[a]<costs[b])
		var at: Vector2i=queue.pop_front()
		for direction in DIRECTIONS:
			var next=at+direction
			if not game.in_bounds(next) or next.x<=0 or next.y<=0 or next.x>=int(game.battle_data.map.width)-1 or next.y>=int(game.battle_data.map.height)-1:continue
			if occupied.has(next) and occupied[next].side!=enemy.side:continue
			var step=game.movement_cost(enemy,next);var cost=int(costs[at])+step
			if step>=255 or cost>budget or (costs.has(next) and int(costs[next])<=cost):continue
			costs[next]=cost;queue.append(next)
	return costs
