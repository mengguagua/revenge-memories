extends RefCounted
## Chapter-two objectives use explicit event state, never fabricated formal units.
const S21_RESCUE_EXP := 20
const S21_NODE := 33
const MOORING_NODE := 18
const LIGHTHOUSE_SPRING_LIMIT := 3

static func lighthouse_spring_claims(flags: Dictionary) -> Dictionary:
	var claims: Dictionary = flags.get("lighthouse_spring_claims", {}).duplicate()
	# Older journals already applied the gain. Count that use without applying it again.
	if flags.get("lighthouse_spring_used", false):
		claims[str(flags.get("lighthouse_spring_recipient", ""))] = true
	return claims

static func lighthouse_spring_remaining(flags: Dictionary) -> int:
	return maxi(0, LIGHTHOUSE_SPRING_LIMIT - lighthouse_spring_claims(flags).size())

static func claim_lighthouse_spring(g, id: String) -> Dictionary:
	var member: Dictionary = g.roster.get(id, {})
	if g.chapter != 2 or g.route != "celica" or g.mode != "hub" or g.hub_record != "H25" or id not in g.party or not g.can_deploy(member):
		return {"valid":false, "message":"这名队员目前不能使用抗性泉"}
	var claims := lighthouse_spring_claims(g.flags)
	if claims.has(id):return {"valid":false, "message":"这名队员已经使用过抗性泉"}
	if claims.size() >= LIGHTHOUSE_SPRING_LIMIT:return {"valid":false, "message":"抗性泉已用尽"}

	var base_claims: Dictionary = g.flags.get("lighthouse_spring_claims", {})
	var updated := member.duplicate(true)
	var class_bonus := 15 if int(member.class_id) == 10 else 0
	var personal := int(member.get("personal_resistance", int(member.get("resistance", 0)) - class_bonus))
	updated.personal_resistance = mini(40, personal + 1)
	updated.resistance = int(updated.personal_resistance) + class_bonus
	g.roster[id] = updated
	g.flags.lighthouse_spring_claims = base_claims.duplicate()
	g.flags.lighthouse_spring_claims[id] = true
	if not g.save_game():
		g.roster[id] = member
		if base_claims.is_empty():g.flags.erase("lighthouse_spring_claims")
		else:g.flags.lighthouse_spring_claims = base_claims
		return {"valid":false, "message":"保存失败，泉水未使用"}

	var effect := "的个人魔防永久+1" if int(updated.personal_resistance) > personal else "的个人魔防已达上限"
	return {"valid":true, "message":str(member.name_zh) + effect + " · 剩余%d次" % lighthouse_spring_remaining(g.flags)}

static func upgrade_shia_checkpoint(state: Dictionary) -> void:
	var checkpoints: Array = [state, state.get("battle_start_snapshot", {})]
	checkpoints.append_array(state.get("battle_rewind", {}).get("starts", []))
	for checkpoint in checkpoints:
		var actors: Array = checkpoint.get("units", []).duplicate()
		actors.append(checkpoint.get("roster", {}).get("shia", {}))
		for unit in actors:
			if unit.get("id") != "shia" or int(unit.get("shia_stats_revision", 0)) >= 1:continue
			# Adjust the old base while preserving level-up gains and missing HP.
			var floors: Dictionary = {}
			if unit.get("promoted", false):
				floors = preload("res://core/item_rules.gd").data().promotion_bases.get(str(int(unit.class_id)), {})
			unit.skill = maxi(int(unit.skill) - 2, int(floors.get("skill", 0)))
			unit.speed = maxi(int(unit.speed) - 1, int(floors.get("speed", 0)))
			var hp_gain := clampi(52 - int(unit.max_hp), 0, 2)
			unit.max_hp = int(unit.max_hp) + hp_gain
			if int(unit.hp) > 0:unit.hp = int(unit.hp) + hp_gain
			unit.shia_stats_revision = 1

static func prepare_f22_prisoners(stage: int,actors: Array) -> void:
	if stage!=202:return
	for unit in actors:
		if str(unit.get("id","")) not in ["prisoners_0","prisoners_1","prisoners_2"]:continue
		if int(unit.get("rescue_stats_revision",0))>=1:continue
		unit.strength=4;unit.speed=4;unit.rescue_stats_revision=1

static func restore_f23_camp(g) -> void:
	if g.stage_id!=203:return
	# The villagers shelter in the cottages. Remove the former person-shaped
	# camp target from live, retry and rewind state without redeploying anyone.
	var groups=[g.units,g.battle_data.get("npc_units",[])]
	if int(g.battle_start_snapshot.get("stage_id",0))==203:groups.append(g.battle_start_snapshot.get("units",[]))
	if int(g.battle_rewind.get("stage",0))==203:
		for start in g.battle_rewind.get("starts",[]):groups.append(start.units)
	for actors in groups:
		for i in range(actors.size()-1,-1,-1):
			if str(actors[i].get("id",""))=="fishers":actors.remove_at(i)
	if g.selected_id=="fishers":g.selected_id=""
	for field in ["goal","tactical_notes","visual_notes","before","during","after"]:
		g.battle_data[field]=g.stages[203][field].duplicate(true) if g.stages[203][field] is Array else g.stages[203][field]

static func at_s21(g) -> bool:
	return g.chapter == 2 and g.world_node == S21_NODE

static func s21_patient(g,u: Dictionary) -> bool:
	return g.stage_id==211 and str(u.get("id","")) in ["patients0","patients1"] and u.get("quest_kind","")=="patient"

static func restore_s21_combatants(g) -> void:
	if g.stage_id!=211:return
	var boss=g.find_unit("S21_boss")
	# A journal stores the live enemy separately from the stage definition.
	if not boss.is_empty():
		boss.guard_alerted=true
		boss.guard_ai_revision=2
	for unit in g.units:
		if not s21_patient(g,unit):continue
		for authored in g.stages[211].npc_units:
			if authored.id!=unit.id:continue
			for field in ["strength","speed","defence","move","no_counter"]:
				unit[field]=authored[field]
			break

static func s21_patient_start_changed(g,actors: Array) -> bool:
	if g.stage_id!=211:return false
	for authored in g.stages[211].npc_units:
		if not s21_patient(g,authored):continue
		if not actors.any(func(u):return u.id==authored.id and u.position==authored.position):
			return true
	return false

static func allowed_nodes(g) -> Array[int]:
	if g.flags.get("chapter2_complete",false):return [6]
	var nodes: Array[int]=[17]
	if g.flags.get("east_departure_ready",false):nodes.append(18)
	if g.stage_cleared(201) and g.flags.get("F21_confirmed",false):
		nodes.append(19)
		if g.flags.get("S21_invited",false) and (not g.flags.get("east_departure_confirmed",false) or g.stage_cleared(211)):nodes.append(33)
	if g.stage_cleared(202) and g.flags.get("F22_confirmed",false):nodes.append(20)
	if g.stage_cleared(203) and g.flags.get("F23_confirmed",false):
		nodes.append(21)
		if g.flags.get("S22_invited",false) and (not g.flags.get("east_departure_confirmed",false) or g.stage_cleared(212)):nodes.append(34)
	if g.stage_cleared(204) and g.flags.get("islanders_settled",false) and not g.ChapterTwoStory.h25_handover_pending(g):nodes.append(22)
	if g.stage_cleared(205) and g.flags.get("sea_chart_collected",false) and g.flags.get("east_departure_confirmed",false):nodes.append(23)
	return nodes

static func initialize(g) -> void:
	if g.stage_id<200:return
	restore_f23_camp(g)
	g.flags.quest.beacon_since=-1;g.flags.quest.beacon_contested=false
	g.flags.quest.boats=[]
	for raw in g.battle_data.get("event_boats",[]):
		var boat: Dictionary=raw.duplicate(true)
		boat.path_index=0;boat.arrived=false;boat.stopped=false;boat.position=boat.path[0].duplicate()
		g.flags.quest.boats.append(boat)
	g.F24Lamp.sync_bonuses(g)

static func free_spawn(g,u: Dictionary,at: Vector2i) -> Vector2i:
	var seen={at:true};var queue: Array[Vector2i]=[at]
	while not queue.is_empty():
		var p=queue.pop_front()
		if g.in_bounds(p) and g.unit_at(p).is_empty() and g.movement_cost(u,p)<255:return p
		for d in g.DIRECTIONS:
			var n=p+d
			if g.in_bounds(n) and not seen.has(n):seen[n]=true;queue.append(n)
	return Vector2i(-1,-1)

static func ai_action(g,u: Dictionary,gather:bool=false) -> Dictionary:
	if g.SeaCaveBoss.applies(g,u):return g.SeaCaveBoss.action(g,u,gather)
	if g.stage_id==203 and u.side=="enemy" and str(u.id) in ["F23_boss","F23_e9","F23_e10"] and g.turn>=2:
		# Turn-based departure also applies to older journals. Keep the sentry
		# weapon/counter rules without persisting an alert across a rewind.
		var advancing=u.duplicate(true);advancing.guard_alerted=true
		return g.CampaignTactics.action(g,advancing,gather)
	var roan=preload("res://core/reef_roan_support.gd")
	if roan.applies(g,u):return roan.action(g,u,gather)
	if bool(u.get("battle_guard",false)) and u.side=="player":
		# Volunteer guards protect their existing posts. Class, weapon, counter
		# and HP costs use ordinary combat; they never chase enemies off-island.
		var saved_move=int(u.move);u.move=0
		var choice=g.TacticalAI.action(g,u,false);u.move=saved_move
		return choice
	if u.get("objective_role","")=="seize_beacon" and u.side=="enemy" and g.stage_id==204:
		var beacon=Vector2i(g.battle_data.targets[0][0],g.battle_data.targets[0][1])
		if g.F24Lamp.enabled(g) and g.F24Lamp.white(g):
			beacon=g.F24Lamp.capture_cell(g)
			if g.can_stop(u,beacon) and g.reachable(u).costs.has(beacon):
				return {"destination":beacon,"target":""}
		var old_move=int(u.move)
		if g.pos(u)==beacon:u.move=0
		var choice=g.TacticalAI.action(g,u,false);u.move=old_move
		if not str(choice.get("target","")).is_empty():return choice
		if g.pos(u)==beacon:
			# Holding the light is the objective, but a wounded occupier must
			# respond to ranged fire instead of becoming a permanently fixed target.
			return g.TacticalAI.action(g,u,false) if int(u.hp)<int(u.max_hp) else choice
		return g._toward(u,beacon)
	if g.F25Infiltration.prisoner(g,u):
		if not g.F25Infiltration.can_flee(g,u):return {"destination":g.pos(u),"target":""}
		return g._toward(u,Vector2i(g.battle_data.exit[0],g.battle_data.exit[1]),true)
	if not u.has("quest_kind"):return {}
	var kind=str(u.quest_kind)
	if bool(u.get("locked",false)) or kind in ["witness","ship","camp","islanders"]:
		return {"destination":g.pos(u),"target":""}
	if kind not in ["prisoner","patient","sailor"]:return {}
	if g.stage_id==212 and kind=="sailor":
		var retreat=g.RefugeeTactics.disengage(g,u,true)
		if not retreat.is_empty():return retreat
	return g._safe_escort_move(u,Vector2i(g.battle_data.exit[0],g.battle_data.exit[1]))

static func after_wait(g,u: Dictionary) -> void:
	var evacuates: bool = str(u.get("quest_kind","")) in ["prisoner","patient","sailor"] or g.F25Infiltration.can_flee(g,u)
	if evacuates and not bool(u.get("locked",false)) and g.pos(u)==Vector2i(g.battle_data.exit[0],g.battle_data.exit[1]):
		if not g.flags.quest.evacuated.has(str(u.id)):g.flags.quest.evacuated.append(str(u.id))
		u.side="evacuated";u.hidden=true
	if g.stage_id==203 and u.side=="player" and not u.get("neutral",false) and g.pos(u).y<=13:
		g.queue_lines(_mid_lines(g),"F23-MID")

static func open_object(g,o: Dictionary) -> void:
	if o.kind in ["door","rescue","bridge"]:
		var opens: Array=o.get("opens",[o.position] if o.kind in ["door","rescue"] else [])
		for cell in opens:
			var p=Vector2i(cell[0],cell[1])
			if g.in_bounds(p):g.battle_data.map.tiles[p.y*int(g.battle_data.map.width)+p.x]=int(o.get("open_tile",208))
	for id in o.get("unlock_units",[]):
		var u=g.find_unit(str(id))
		if not u.is_empty():u.locked=false

static func interact(g,id: String) -> void:
	for o in g.battle_data.objects:
		if str(o.id)!=id:continue
		g.flags.quest.objects[id]=true;open_object(g,o)
		if g.F25Infiltration.enabled(g) and id==g.F25Infiltration.PRISON_GATE:g.F25Infiltration.open_prison(g)
		if g.stage_id==212 and id=="relics" and o.get("sprite","")=="treasure_chest":
			g.queue_lines("旁白：找到了船员的衣物和家书。出洞后，把遗物交给渔村长者。",g.SeaCaveTides.CHEST_EVENT)
		if o.kind in ["door","rescue"] and not (f25_city(g) and id=="pilot_prison"):
			g.queue_lines(_mid_lines(g),str(g.battle_data.code)+"-MID")
		if g.stage_id==205 and id=="myth_box":g.flags.quest.myth_box_secured=true
		if g.stage_id==204 and id=="shelter":g.flags.quest.shelter_open=true
		return

static func _distance(a: Vector2i,b: Vector2i) -> int:return absi(a.x-b.x)+absi(a.y-b.y)
static func _boats(g) -> Array:return g.flags.get("quest",{}).get("boats",[])
static func event_boats(g) -> Array:
	var result=[]
	for boat in _boats(g):
		result.append({"id":str(boat.id),"position":boat.position.duplicate(),"hp":int(boat.hp),"max_hp":int(boat.max_hp),"arrived":bool(boat.arrived),"stopped":bool(boat.stopped),"waiting":g.turn<=int(boat.get("delay",0))})
	return result

static func before_phase(g) -> void:
	alert_f22_commander(g)
	if g.stage_id!=206:return
	for boat in _boats(g):
		if int(boat.hp)<=0 or bool(boat.arrived):continue
		boat.stopped=false
		if g.turn<=int(boat.get("delay",0)):continue
		if g.phase=="player":
			var speed=int(boat.get("speed",4))
			if g.living("enemy").is_empty() and (g.battle_data.reinforcements.is_empty() or g.flags.quest.get("reinforced",false)):speed=maxi(6,speed)
			for _step in range(speed):
				var index=mini(int(boat.path_index)+1,boat.path.size()-1);var cell=Vector2i(boat.path[index][0],boat.path[index][1])
				if g.living("enemy").any(func(e):return _distance(g.pos(e),cell)<=maxi(3,g.Rules.attack_range(e).y+1)):
					boat.stopped=true;break
				boat.path_index=index;boat.position=boat.path[index].duplicate()
				if index>=boat.path.size()-1:boat.arrived=true;break
			if int(boat.path_index)>=boat.path.size()/2:g.queue_pages([],"F26-MID",boat.position)
		else:
			var at=Vector2i(boat.position[0],boat.position[1]);var damage=0
			for enemy in g.living("enemy"):
				var reach=g.Rules.attack_range(enemy)
				var distance=_distance(g.pos(enemy),at)
				if distance>=maxi(1,reach.x) and distance<=reach.y:damage+=maxi(1,int(enemy.strength)/3)
			if damage>0:
				boat.hp=maxi(0,int(boat.hp)-damage)
				if int(boat.hp)>0:g.queue_pages([],"F26-BOAT-HIT",boat.position)
	g.check_outcome()

static func alert_f22_commander(g) -> void:
	if g.stage_id!=202:return
	var boss=g.find_unit("F22_boss")
	if boss.is_empty() or int(boss.hp)<=0 or boss.get("guard_alerted",false):return
	for u in g.living("player"):
		if not u.get("controllable",true) or u.get("neutral",false) or u.get("hidden",false) or u.get("event_object",false):continue
		if not _on_f22_enemy_deck(g,g.pos(u)):continue
		# Keep the alert after a boarding party retreats; saves and rewinds
		# carry this ordinary guard state with the rest of the combatants.
		boss.guard_alerted=true
		boss.guard_ai_revision=2
		return

static func _on_f22_enemy_deck(g,cell: Vector2i) -> bool:
	if not g.in_bounds(cell) or g.category(cell) in [7,12]:return false
	for zone in g.battle_data.get("deck_zones",[]):
		if zone.get("label","")!="押送舰":continue
		var b=zone.bounds
		return cell.x>=int(b[0]) and cell.y>=int(b[1]) and cell.x<=int(b[2]) and cell.y<=int(b[3])
	# Early checkpoints predate deck zones. Find the enemy hull's left edge
	# on the commander's authored row, beyond the water separating the ships.
	for enemy in g.battle_data.enemies:
		if enemy.id!="F22_boss":continue
		var origin=g.pos(enemy);var left=origin.x
		while left>0 and g.category(Vector2i(left-1,origin.y))!=7:left-=1
		return cell.x>=left
	return false

static func _beacon_enemy(g) -> Dictionary:
	if g.stage_id!=204:return {}
	var target=g.battle_data.targets[0];var u=g.unit_at(Vector2i(target[0],target[1]))
	return u if not u.is_empty() and u.side=="enemy" and int(u.hp)>0 else {}

static func f25_city(g) -> bool:
	return g.stage_id==205 and g.battle_data.get("objective_revision","") in ["f25-city","f25-infiltration"]

static func f24_defense(g) -> bool:
	return g.stage_id==204 and int(g.battle_data.get("objective_revision",0))>=3

static func beacon_needs_retake(g) -> bool:
	return g.battle_data.get("beacon_retake",false) and not g.flags.quest.objects.get("beacon",false)

static func after_phase(g) -> void:
	if g.stage_id<200:return
	if g.stage_id==204 and not f24_defense(g):
		var occupied=not _beacon_enemy(g).is_empty();g.flags.quest.beacon_contested=occupied
		if not occupied or beacon_needs_retake(g):g.flags.quest.beacon_since=-1
		elif g.phase=="player":
			if int(g.flags.quest.beacon_since)>=0 and g.turn>int(g.flags.quest.beacon_since):g._fail("航灯被敌军连续占据一整回合")
			else:
				g.flags.quest.beacon_since=g.turn
				g.queue_lines("战场提示：敌军占住了灯座。下一我方回合开始前夺回航灯。","F24-BEACON-WARNING")
		if not g.battle_data.get("beacon_retake",false) and g.phase=="player" and g.turn==4:g.queue_lines(_mid_lines(g),"F24-MID")

static func _alive(g,id: String) -> bool:
	var u=g.find_unit(id);return not u.is_empty() and int(u.hp)>0
static func _units_of_kind(g,kind: String) -> Array:return g.units.filter(func(u):return str(u.get("quest_kind",""))==kind)
static func _all_dead(values: Array) -> bool:return not values.is_empty() and values.all(func(u):return int(u.hp)<=0)
static func _boss_defeated(g) -> bool:
	var boss=g.find_unit(str(g.battle_data.boss_id));return not boss.is_empty() and (int(boss.hp)<=0 or bool(boss.get("surrendered",false)))

static func _s21_rescued(g,patients: Array) -> int:
	var evacuated: Array=g.flags.quest.evacuated
	return patients.filter(func(u):return int(u.hp)>0 and evacuated.has(str(u.id))).size()

static func can_finish_s21_early(g) -> bool:
	if g.stage_id!=211 or g.mode!="battle" or g.phase!="player" or not g.battle_outcome.is_empty():return false
	var patients=_units_of_kind(g,"patient")
	return _s21_rescued(g,patients)==1 and patients.filter(func(u):return int(u.hp)>0).size()>1 and g.living("enemy").is_empty() and _boss_defeated(g)

static func finish_s21_early(g) -> bool:
	if not can_finish_s21_early(g):return false
	g.battle_outcome="victory"
	return true

static func _award_s21_full_rescue(g) -> void:
	if g.flags.get("S21_full_rescue_reward",false) or _s21_rescued(g,_units_of_kind(g,"patient"))<2:return
	for id in g.party:
		var member: Dictionary=g.roster.get(str(id),{})
		if member.is_empty() or member.get("dead",false) or int(member.level)>=20 or member.get("no_experience",false):continue
		var injured=int(member.hp)<=0
		var receipt=g.CampaignExperience.award(g,member,S21_RESCUE_EXP)
		if injured:member.hp=0
		receipt.s21_full_rescue_bonus=S21_RESCUE_EXP
		g.victory_rewards.append(receipt)
		var deployed=g.find_unit(str(id))
		if not deployed.is_empty():
			for field in ["level","exp","max_hp","hp","strength","skill","speed","luck","defence","magic_level","magic_flags"]:
				if member.has(field):deployed[field]=member[field]
	g.flags.S21_full_rescue_reward=true
	g.queue_lines("战场提示：两组病人都已靠岸。本队全体正式成员额外获得20点经验，未出阵成员也可获得。","S21-FULL-RESCUE-REWARD")

static func check_outcome(g) -> String:
	if g.battle_outcome=="defeat":return g.battle_outcome
	for id in ["hunapu","eileen"]:
		var hero=g.find_unit(id)
		if not hero.is_empty() and int(hero.hp)<=0:return g._fail(str(hero.name_zh)+"濒死，无法继续作战")
	var q: Dictionary=g.flags.quest;var objects: Dictionary=q.objects;var evacuated: Array=q.evacuated;var ready=false
	match g.stage_id:
		201:
			if not _alive(g,"friendly_ship"):return g._fail("己方船损毁")
			ready=true
		202:
			alert_f22_commander(g)
			var prisoners=_units_of_kind(g,"prisoner").filter(func(u):return str(u.id)!="lord")
			if prisoners.filter(func(u):return int(u.hp)>0).size()<3:return g._fail("无法救出三名普通俘虏")
			ready=objects.get("prison_door",false) and prisoners.filter(func(u):return evacuated.has(str(u.id))).size()>=3
			# A rescue reaching the shared exit must not cut off later friendly
			# slots in this same phase. They receive only their ordinary action;
			# Lord need not survive or arrive for the main objective to count.
			q.pending_friendly_actions=false
			if ready and g.phase=="player" and _units_of_kind(g,"prisoner").any(func(u):return int(u.hp)>0 and u.side=="player" and not u.get("locked",false) and not u.get("hidden",false) and not u.get("acted",false)):
				q.pending_friendly_actions=true;ready=false
		203:
			ready=g.living("enemy").is_empty()
		204:
			if g.F24Lamp.enabled(g):
				g.F24Lamp.update_control(g)
				var reinforcements_arrived=g.battle_data.reinforcements.is_empty() or q.get("reinforced",false)
				if reinforcements_arrived and g.living("enemy").is_empty():g.battle_outcome="victory"
				return g.battle_outcome
			elif f24_defense(g):
				ready=not _alive(g,"F24_e5")
			else:
				var lamp_free=_beacon_enemy(g).is_empty()
				if lamp_free:q.beacon_since=-1;q.beacon_contested=false
				var white=lamp_free and not beacon_needs_retake(g)
				if g.battle_data.get("beacon_retake",false) and white and g.turn>=4 and g.phase=="player" and not g.flags.get("seen_F24-MID",false):
					g.queue_lines(_mid_lines(g),"F24-MID")
				ready=g.turn>=6 and g.phase=="player" and white and q.objects.get("shelter",false)
		205:
			ready=objects.get("myth_box",false) and (f25_city(g) or objects.get("pilot_prison",false))
			if g.F25Infiltration.enabled(g):ready=ready and objects.get(g.F25Infiltration.DEPARTURE,false)
		206:
			if _all_dead(_boats(g)):return g._fail("居民船队全部损毁")
			ready=_boats(g).any(func(b):return int(b.hp)>0 and bool(b.arrived))
		211:
			var patients=_units_of_kind(g,"patient")
			if patients.any(func(u):return int(u.hp)<int(u.max_hp)):g.queue_lines(_mid_lines(g),"S21-MID")
			if _all_dead(patients):return g._fail("载病人的船组均未能获救")
			var rescued=_s21_rescued(g,patients)
			# One arrival unlocks settlement. Keep the battle open if the
			# other survivor is still moving so the bonus remains attainable.
			ready=rescued>0 and rescued==patients.filter(func(u):return int(u.hp)>0).size() and g.living("enemy").is_empty()
		212:
			var sailor=g.find_unit("old_sailor")
			var rescued=not sailor.is_empty() and (int(sailor.hp)<=0 or evacuated.has("old_sailor"))
			if g.battle_data.get("open_shelter_route",false):
				rescued=_units_of_kind(g,"sailor").all(func(u):return int(u.hp)<=0 or evacuated.has(str(u.id)))
			ready=g.living("enemy").is_empty() and objects.get("relics",false) and rescued
	if _boss_defeated(g) and ready:g.battle_outcome="victory"
	return g.battle_outcome

static func on_victory(g) -> void:
	var code=str(g.battle_data.code);g.flags["clear_"+code]=true
	if not g.flags.has("east_recruit_ready"):g.flags.east_recruit_ready={}
	match g.stage_id:
		202:
			g.flags.east_recruit_ready.lord=_alive(g,"lord") and g.flags.quest.evacuated.has("lord")
			g.flags.F22_soldiers_surrendered=not g.living("enemy").is_empty()
		203:g.flags.east_recruit_ready.roan=_alive(g,"roan")
		204:
			if f24_defense(g):
				g.flags.east_recruit_ready.shia=_alive(g,"shia") and g.flags.quest.get("ch2_talk_done",{}).get("shia",false)
				g.flags.quest.objects.beacon=true
				if g.F24Lamp.enabled(g):g.flags.quest.f24_lamp_white=true;g.F24Lamp.sync_bonuses(g)
				for enemy in g.living("enemy"):
					enemy.hidden=true
			else:g.flags.east_recruit_ready.shia=_alive(g,"shia")
		205:
			g.flags.pesa_defeated=true
			g.flags.ch2_harbor_pilot_alive=_alive(g,"sailors1") and not g.find_unit("sailors1").get("locked",false)
			if g.campaign.scenes.has("D22_DEFEAT"):g.queue_pages(g.campaign.scenes.D22_DEFEAT,"D22-DEFEAT")
		206:g.flags.east_boats_arrived=_boats(g).filter(func(b):return int(b.hp)>0 and bool(b.arrived)).size()
		211:
			if not g.flags.get("drifting_fishers_rescued",false) and not g.flags.get("seen_S21_visit_0-REWARD",false):
				g.convoy.celica.append(int(g.stages[211].victory_gift_item))
			g.flags.drifting_fishers_rescued=true
			_award_s21_full_rescue(g)
		212:
			g.flags.old_sailor_rescued=_alive(g,"old_sailor") and g.flags.quest.evacuated.has("old_sailor");g.flags.sailor_rescued=g.flags.old_sailor_rescued
			if g.flags.get("ch2_s22_revision",0)==1:
				g.flags.ch2_s22_carlo_helped=g.party.has("carlo") and g.speaker_alive("卡洛")
				g.flags.carlo_promise_completed=false # The handover callback completes the promise.
			else:g.flags.carlo_promise_completed=g.flags.old_sailor_rescued and g.speaker_alive("卡洛")
			g.flags.relics_recovered=true
	if g.stage_id==205 and not g.F25Infiltration.enabled(g):
		for enemy in g.living("enemy"):enemy.side="neutral";enemy.surrendered=true;enemy.no_counter=true
	g.queue_lines(_end_lines(g),code+"-END")

static func status(g) -> Array[String]:
	var result: Array[String]=[];var q: Dictionary=g.flags.get("quest",{});var objects: Dictionary=q.get("objects",{});var evacuated: Array=q.get("evacuated",[])
	var boss=g.find_unit(str(g.battle_data.get("boss_id","")))
	var boss_state="已击败" if not boss.is_empty() and int(boss.hp)<=0 else "未击败"
	match g.stage_id:
		201:
			var ship=g.find_unit("friendly_ship")
			result.append("击败指挥官并保住己方船。指挥官："+boss_state)
			result.append("船体耐久：%d/%d。敌人可以攻击船体，船体不能反击或接受治疗。" % [int(ship.get("hp",0)),int(ship.get("max_hp",0))])
			result.append("步兵沿甲板和两块跳板通行，海面不可落脚。")
			result.append("两条跳板回避＋20，踏上即生效，无需交互。药车右侧两格为船医补给位，己方阶段开始恢复5生命。")
			var guard=g.find_unit("injured_passengers")
			result.append("受伤护卫只在己方左侧甲板助战。低于半血时停止主动攻击并后退。")
			result.append("护卫存活通关，本队全体正式成员额外获得20经验。" if not guard.is_empty() and int(guard.hp)>0 else "护卫已阵亡。本关仍可继续，失去护卫存活奖励。")
		202:
			var count=_units_of_kind(g,"prisoner").filter(func(u):return str(u.id)!="lord" and evacuated.has(str(u.id))).size()
			result.append("打开囚舱、击败舰队首领，并让三名普通俘虏抵达总闸旁的接应旗标。")
			result.append("囚舱：%s；舰队首领：%s；普通俘虏：%d/3。" % ["已打开" if objects.get("prison_door",false) else "未打开",boss_state,count])
			var lord=g.find_unit("lord");var lord_state="已撤离，可在据点交谈招募" if evacuated.has("lord") else "阵亡，失去招募" if not lord.is_empty() and int(lord.hp)<=0 else "尚未撤离，保护他沿安全路线走向出口"
			result.append("洛德："+lord_state+"。他单独记录，不替代三名普通俘虏。")
			result.append("获救者每次己方行动结束走两格，附近有敌人时停下。")
			if q.get("pending_friendly_actions",false):result.append("三名普通俘虏已经撤离，等待本轮其余获救者行动结束后结算。")
		203:
			result.append("清除岸上全部魔物，为伤者清出安全的落脚处；仅击败首领不算胜利。")
			result.append("剩余魔物：%d。村民已躲进西南沙滩旁的小屋。" % g.living("enemy").size())
			result.append("罗恩存活可在渔村招募；他的阵亡不影响长者提供航路。")
			result.append("罗恩第2回合起跟在队伍后方支援；低于半血时停止主动攻击并后退。")
		204:
			if g.F24Lamp.enabled(g):
				result.append("击败全部敌军。当前剩余：%d。" % g.living("enemy").size())
				if g.turn<3 and not _boss_defeated(g):result.append("防卫首领将从第3个敌方回合起主动进攻。")
				if not q.get("reinforced",false):result.append("东南援军将在第3敌方回合抵达。")
				result.append("守灯人小屋：白灯。敌方移动＋1。" if g.F24Lamp.white(g) else "守灯人小屋：红灯。敌方力量、物防各＋1。")
				result.append("在小屋正门格结束行动即可占领。艾琳可与相邻的女骑士交谈。")
				return result
			elif f24_defense(g):
				var guard_state="已击退" if not _alive(g,"F24_e5") else "未击退"
				result.append("中央石坪守军：%s。海灯岛防卫首领：%s。" % [guard_state,boss_state])
				result.append("艾琳可与相邻的女骑士交谈。交谈不是胜利条件。")
				return result
			result.append("保住航灯至第6己方回合，并击败首领。当前第%d回合；首领：%s。" % [g.turn,boss_state])
			if beacon_needs_retake(g):
				result.append("登上灯座，在行动菜单选择「换回白灯」" if _beacon_enemy(g).is_empty() else "灯座被敌军占据。先击退守兵，再换回白灯。")
			else:
				result.append("警告：敌人占住航灯，下个我方回合前必须夺回！" if q.get("beacon_contested",false) else "守住灯座。敌军连续占据一整回合即失败。")
			result.append("船只出入簿：%s。战后核对扣船收条。" % ("已取到" if objects.get("shelter",false) else "未取到"))
		205:
			var box_state="已取走" if objects.get("myth_box",false) else "未取走"
			var door_state="已打开" if objects.get("pilot_prison",false) else "未打开"
			if g.F25Infiltration.enabled(g):
				result.append("伏击裴萨。艾琳取走扣船文书箱后，从南岸登船撤离。")
				result.append("裴萨：%s。扣船文书箱：%s。" % [boss_state,box_state])
				result.append("警报已响，各处守军正在围攻。" if g.F25Infiltration.alerted(g) else "潜行中。避开巡兵视线，采取主动攻击也会触发警报。")
				var next := int(g.F25Infiltration.next_turn(g))
				if next >= 0:result.append("第 %d 回合敌方行动时有下一批增援。" % next)
				elif int(q.get("f25_waiting",0))>0:result.append("还有 %d 名增援在街口等待空位。" % int(q.f25_waiting))
				else:result.append("五波增援已到齐。")
				result.append("可选：打开东街牢门。")
			elif f25_city(g):
				result.append("击败裴萨并取走扣船文书箱。")
				result.append("裴萨：%s。扣船文书箱：%s。" % [boss_state,box_state])
				result.append("可选：打开东街的牢门。牢门：%s。" % door_state)
			else:
				result.append("击败裴萨、打开引航者牢门，并亲自确认神教箱。")
				result.append("裴萨：%s；牢门：%s；箱子：%s。" % [boss_state,door_state,box_state])
				result.append("箱子是剧情证物，战斗胜利后还需在军港面对神教箱取回航图。")
		206:
			result.append("护送至少一艘居民船抵达西岸，并击败封航首领。首领："+boss_state)
			for b in event_boats(g):result.append("%s：%d/%d，%s。" % ["居民船一" if str(b.id).ends_with("0") else "居民船二",b.hp,b.max_hp,"已抵达" if b.arrived else "损毁" if b.hp<=0 else "等候前船出发" if b.waiting else "前方有敌，暂时停船" if b.stopped else "沿指定水路前进"])
			result.append("每次己方行动结束船队前进；先清除沿岸敌人。敌方回合结束，射程内的敌人会损伤船体。")
		211:
			var patients=_units_of_kind(g,"patient")
			var survivors=patients.filter(func(u):return int(u.hp)>0).size()
			var arrived=_s21_rescued(g,patients)
			result.append("清除全部海上魔物，护送至少一组病人抵达安全停泊口。")
			result.append("剩余魔物：%d；存活病人组：%d；已靠岸：%d。" % [g.living("enemy").size(),survivors,arrived])
			result.append("病人每回合自动向出口移动，最多3格。请清理敌人，让出通道。")
			result.append("两组均靠岸，本队全体正式成员额外获得20点经验。")
			if can_finish_s21_early(g):result.append("已达到基本目标。可继续护送，或在菜单选择结算救援。")
		212:
			var open_route=bool(g.battle_data.get("open_shelter_route",false))
			result.append("清除魔物、取回遗物箱，并护送%s到出口。" % ("幸存船员" if open_route else "旧船员"))
			if not g.SeaCaveTides.spec(g).is_empty():
				result.append("第3回合南口涨潮，第5回合西洞口接通。涨潮时水位覆盖的单位损失5生命，并被冲向北侧陆地。")
			if g.battle_data.has("cave_altar"):
				result.append("首领在岩泉祭台每回合恢复5生命。前3回合会消耗5生命召唤1只飞行魔物，第4回合起主动追击。")
			result.append("剩余魔物：%d；遗物箱：%s；费恩：%s。" % [g.living("enemy").size(),"已取得" if objects.get("relics",false) else "未取得","已撤离" if evacuated.has("old_sailor") else "阵亡" if not _alive(g,"old_sailor") else "向出口撤离" if open_route else "等待救援"])
			result.append("船员死亡不阻断清场和取回遗物，卡洛的承诺按真实存活结果记录。")
	return result


static func _mid_lines(g) -> String:
	return str(g.battle_data.during)

static func _end_lines(g) -> String:
	return str(g.battle_data.after)

static func before_lines(g) -> String:
	return str(g.battle_data.before)

static func restore_f22_dialogue(g) -> void:
	if g.stage_id != 202:return
	g.battle_data.goal = g.stages[202].goal
	alert_f22_commander(g)
	_restore_f22_visit_reward(g)
	for event in g.story_events:
		if event.get("key", "") == "F22-BEGIN":_rename_f22_pages(event.pages)
		if event.get("key", "") == "F22_visit_0-REWARD":_repair_f22_reward_pages(g,event.pages)
	var plot: Dictionary = g.flags.get("active_plot", {})
	if plot.get("return", "") == "battle":
		_rename_f22_pages(plot.pages)
		_repair_f22_reward_pages(g,plot.pages)

static func _restore_f22_visit_reward(g) -> void:
	if g.flags.get("bagged_F22_visit_0",false) or not g.flags.get("quest",{}).get("objects",{}).get("F22_visit_0",false):return
	var archer=g.find_unit("F22_school_archer")
	if archer.is_empty() or int(archer.get("item_id",0))!=48:return
	# Transfer the existing reward, rather than awarding a second copy.
	# Like automatic supply reconciliation, migration preserves it even
	# when manual storage is full. Later manual claims still respect capacity.
	g.convoy.celica.append(48)
	archer.item_id=0
	g.flags.bagged_F22_visit_0=true

static func _repair_f22_reward_pages(g,pages: Array) -> void:
	if not g.flags.get("bagged_F22_visit_0",false):return
	for page in pages:
		if page.get("speaker","")=="旁白" and page.get("text","") in ["获得皮盾，<null>装备。","获得皮盾，学舍弓手装备。"]:
			page.text="获得皮盾，学舍弓手将装备放入行囊。"

static func _rename_f22_pages(pages: Array) -> void:
	for page in pages:
		if page.speaker in ["舰长", "搜捕首领"]:page.speaker = "舰队首领"
		page.text = str(page.text).replace("舰长", "舰队首领")
