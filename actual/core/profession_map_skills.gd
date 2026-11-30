extends RefCounted
## Confirmed allied class MAPs. Only apply() consumes RNG/action/HP or commits damage.
const Rules=preload("res://core/combat_rules.gd")
const Items=preload("res://core/item_rules.gd")
const Status=preload("res://core/map_skill_status.gd")
const Experience=preload("res://core/campaign_experience.gd")
const LIMIT=3

static func eligible(unit:Dictionary)->bool:
	return unit.get("side","")=="player" and int(unit.get("class_id",0)) in [20,22] and not unit.get("neutral",false) and not unit.get("event_object",false) and not unit.get("dead",false) and unit.get("controllable",true)

static func profile(unit:Dictionary)->Dictionary:
	if not eligible(unit):return {}
	var wall=int(unit.class_id)==22;var tier=clampi(int(unit.get("map_uses",0)),0,3)
	return {"key":"bastion" if wall else "cross_rain","name":"镇阵·战吼" if wall else "十字箭雨","profession_map":true,"self_centered":wall,"male":false,"bow":not wall,"magic":false,"support":false,"advanced":true,"tier":tier,"power":0,"cost":([0,5,5] if wall else [0,4,5])[mini(2,tier)],"reach":0 if wall else 7,"radius":1,"depth":0}

static func cells(g,unit:Dictionary,center:Vector2i)->Array:
	var result=[]
	if int(unit.get("class_id",0))==22:
		center=g.pos(unit)
		for y in range(-1,2):
			for x in range(-1,2):
				var p=center+Vector2i(x,y)
				if g.in_bounds(p):result.append(p)
	else:
		for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			if g.in_bounds(center+offset):result.append(center+offset)
	return result

static func preview(g,id:String,center:Vector2i,facing:Vector2i=Vector2i.RIGHT)->Dictionary:
	var actor=g.find_unit(id);var spec=profile(actor)
	if spec.is_empty():return {"valid":false,"reason":"该角色没有职业MAP技能"}
	if spec.self_centered:center=g.pos(actor)
	var result=spec.duplicate(true)
	result.merge({"valid":false,"actor":id,"center":[center.x,center.y],"facing":[facing.x,facing.y],"targets":[],"cells":cells(g,actor,center),"range_cells":[],"reward":{},"opens_hook_bridge":false})
	if g.mode!="battle" or g.phase!="player" or not str(g.battle_outcome).is_empty():result.reason="当前不能释放MAP";return result
	if int(actor.get("hp",0))<=0 or actor.get("acted",false) or actor.get("retreated",false):result.reason="本回合已经行动";return result
	if int(spec.tier)>=LIMIT:result.reason="本场MAP三次额度已用尽";return result
	if int(actor.hp)<=int(spec.cost):result.reason="支付后至少需要保留1HP";return result
	var delta=center-g.pos(actor);var distance=absi(delta.x)+absi(delta.y)
	if not g.in_bounds(center) or (not spec.self_centered and (distance<1 or distance>7)):result.reason="中心格最远7格";return result
	if not spec.self_centered:
		for y in range(-7,8):
			for x in range(-7,8):
				var p=g.pos(actor)+Vector2i(x,y)
				if absi(x)+absi(y) in range(1,8) and g.in_bounds(p):result.range_cells.append(p)
	result.hp_before=int(actor.hp);result.hp_after=int(actor.hp)-int(spec.cost)
	var might=int(Items.weapon_profile(actor,Rules.weapon_index(actor)).get("might",0)) if spec.self_centered else 0
	result.base_attack=int(actor.strength);result.equipment_might=might
	for target in g.units:
		if target.get("side","")!="enemy" or int(target.get("hp",0))<=0 or target.get("hidden",false) or target.get("escaped",false) or target.get("event_object",false) or not result.cells.has(g.pos(target)):continue
		var context=g.combatant_at(target,g.pos(target))
		context.story_invulnerable=bool(target.get("story_invulnerable",false)) or Rules.boss_guard(target,int(g.turn))
		var defence=Rules.physical_defence(context,actor)
		var blocked=Rules.attack_blocked(actor,context)
		var damage=0 if blocked else maxi(1 if spec.self_centered else 5,int(actor.strength)+might-(3 if spec.self_centered else 0)-defence)
		var middle=not spec.self_centered and g.pos(target)==center
		result.targets.append({"id":str(target.id),"unit":target.duplicate(true),"position":target.position.duplicate(),"hp_before":int(target.hp),"hp_after":maxi(0,int(target.hp)-damage),"damage":mini(int(target.hp),damage),"raw_damage":damage,"center_bonus":0,"blocked":blocked,"middle":middle,"status_name":("迟缓" if Status.mounted(target) else "破甲") if middle else "","status_turns":3 if middle else 0,"taunt_chance":50 if spec.self_centered else 0,"taunted":false,"reflection_damage":2 if Rules.Body.Mechanical.core_active(target) else 0})
	result.reflection_damage=result.targets.reduce(func(total,hit):return total+int(hit.reflection_damage),0)
	result.hp_after_reflection=maxi(0,int(result.hp_after)-int(result.reflection_damage))
	if result.targets.is_empty():result.reason="范围内没有可攻击的目标";return result
	result.valid=true;result.reason="";return result

static func apply(g,id:String,center:Vector2i,facing:Vector2i=Vector2i.RIGHT)->Dictionary:
	var receipt=preview(g,id,center,facing)
	if not receipt.get("valid",false):return receipt
	var actor=g.find_unit(id);receipt.actor_unit=actor.duplicate(true)
	actor.hp=int(receipt.hp_after);actor.map_uses=int(actor.get("map_uses",0))+1;actor.acted=true
	if receipt.self_centered:actor.map_guard_until_turn=int(g.turn)+1
	var gain=0
	for hit in receipt.targets:
		var event={"attacker":id,"defender":str(hit.id),"hit":true,"critical":false,"damage":int(hit.damage),"hp_before":int(hit.hp_before),"hp_after":int(hit.hp_after),"kind":"hero_map"}
		g.commit_strike(event)
		hit.reflection_damage=int(event.get("reflection_damage",0));hit.source_hp_after=int(actor.hp)
		var target=g.find_unit(str(hit.id))
		if not hit.blocked and int(target.get("hp",0))>0:
			if receipt.self_centered and int(actor.hp)>0:
				hit.taunt_roll=g.random_bounded(100);hit.taunted=int(hit.taunt_roll)<50
				if hit.taunted:target.map_taunt_target=id;target.map_taunt_until_turn=int(g.turn)+1
			elif hit.middle:hit.status_name=Status.apply_arrow(target,int(g.turn))
		if int(hit.damage)>0 and not hit.unit.get("no_experience",false):gain=maxi(gain,Rules.experience_gain(actor,hit.unit,int(hit.hp_before),int(hit.hp_after),int(hit.hp_after)==0))
	if int(actor.map_uses)==3:
		actor["map_breach_until_turn" if receipt.self_centered else "map_accuracy_until_turn"]=int(g.turn)+2
	receipt.reward={}
	if gain>0 and int(actor.hp)>0 and not actor.get("no_experience",false) and not g.Training.active(g):
		receipt.reward=Experience.award(g,actor,gain);receipt.reward.victory_training=false;receipt.reward.map_skill=true
	actor.erase("weapon_index");receipt.hp_after=int(actor.hp)
	g.mark_wait(id);g.selected_id="";g.Cover.refresh(g);Status.refresh(g)
	if Rules.Traits.canto(actor)>0 and int(actor.hp)>0 and g.battle_outcome=="":actor.trait_canto_pending=Rules.Traits.canto(actor)
	g.log_lines.append(str(actor.name_zh)+"释放"+str(receipt.name)+"，命中"+str(receipt.targets.size())+"名敌人")
	return receipt
