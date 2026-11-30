extends RefCounted
## Battle-only expiries. No base stats, inventory, or RNG are changed by status reads.
const ROOT="res://assets/profession-map-20261118/"
const EXPIRIES=["map_taunt_until_turn","map_guard_until_turn","map_breach_until_turn","map_arrow_armour_until_turn","map_arrow_slow_until_turn","map_accuracy_until_turn"]

static func clear(unit:Dictionary)->void:
	for field in EXPIRIES:unit.erase(field)
	unit.erase("map_taunt_target")

static func remaining(unit:Dictionary,field:String,turn:int)->int:
	return maxi(0,int(unit.get(field,0))-turn)

static func active(unit:Dictionary,field:String)->bool:
	return int(unit.get(field,0))>0

static func defence_penalty(unit:Dictionary)->int:
	return (4 if active(unit,"map_breach_until_turn") else 0)+(1 if active(unit,"map_arrow_armour_until_turn") else 0)

static func movement_penalty(unit:Dictionary)->int:
	return 1 if active(unit,"map_arrow_slow_until_turn") else 0

static func hit_penalty(unit:Dictionary)->int:
	return 15 if active(unit,"map_accuracy_until_turn") else 0

static func forbidden_target(actor:Dictionary,target:Dictionary)->bool:
	return actor.get("side","")=="enemy" and active(actor,"map_taunt_until_turn") and not str(actor.get("map_taunt_target","")).is_empty() and str(actor.map_taunt_target)!=str(target.get("id",""))

static func guarded_pair(actor:Dictionary,target:Dictionary)->bool:
	return actor.get("side","")=="enemy" and target.get("side","")=="player" and active(actor,"map_taunt_until_turn") and str(actor.get("map_taunt_target",""))==str(target.get("id","")) and active(target,"map_guard_until_turn")

static func guard_damage(actor:Dictionary,target:Dictionary,amount:int)->int:
	return maxi(1,ceili(float(amount)/2.0)) if amount>0 and guarded_pair(actor,target) else amount

static func mounted(unit:Dictionary)->bool:
	# Enemy ids3/5 are stone/bone flying beasts, not Pegasus mounts.
	if int(unit.get("class_id",0)) in [1,4,7,20]:return true
	return unit.get("side","")=="player" and int(unit.get("class_id",0)) in [3,5]

static func apply_arrow(unit:Dictionary,turn:int)->String:
	var slow=mounted(unit)
	unit["map_arrow_slow_until_turn" if slow else "map_arrow_armour_until_turn"]=turn+3
	return "迟缓" if slow else "破甲"

static func refresh(g)->void:
	for unit in g.units:
		for field in EXPIRIES:
			if int(unit.get(field,0))<=int(g.turn):unit.erase(field)
		if active(unit,"map_taunt_until_turn"):
			var target=g.find_unit(str(unit.get("map_taunt_target","")))
			if target.is_empty() or int(target.get("hp",0))<=0 or target.get("hidden",false) or target.get("escaped",false) or target.get("retreated",false):unit.erase("map_taunt_until_turn")
		if not active(unit,"map_taunt_until_turn"):unit.erase("map_taunt_target")

static func valid(unit:Dictionary)->bool:
	for key in EXPIRIES:
		if unit.has(key):
			var v=unit[key]
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or float(v)!=floor(float(v)) or float(v)<0 or float(v)>2147483647:return false
	if unit.has("map_taunt_target"):
		if not unit.map_taunt_target is String or unit.map_taunt_target.is_empty() or unit.map_taunt_target.length()>128 or unit.get("side","")!="enemy" or not active(unit,"map_taunt_until_turn"):return false
	if active(unit,"map_taunt_until_turn") and not unit.has("map_taunt_target"):return false
	return true

static func entries(g,unit:Dictionary)->Array:
	var rows=[];var turn=int(g.turn)
	if remaining(unit,"map_taunt_until_turn",turn)>0:
		var target=g.find_unit(str(unit.get("map_taunt_target","")))
		if not target.is_empty() and int(target.get("hp",0))>0:
			rows.append({"name":"嘲讽","icon":ROOT+"taunt.png","turns":remaining(unit,"map_taunt_until_turn",turn),"phase":true,"summary":"仅攻击"+str(target.name_zh),"details":["强制目标："+str(target.name_zh),"攻击该目标伤害减半，对方不反击","无法合法触及时移动或待机"]})
	if remaining(unit,"map_guard_until_turn",turn)>0:rows.append({"name":"镇阵","icon":ROOT+"guard.png","turns":remaining(unit,"map_guard_until_turn",turn),"phase":true,"summary":"受嘲讽者攻击减半","details":["只减免被自己嘲讽者的攻击","不反击这些敌人；其它攻击正常"]})
	for spec in [["map_breach_until_turn","破绽","broken-armour.png","物防-4"],["map_arrow_armour_until_turn","破甲","broken-armour.png","物防-1"],["map_arrow_slow_until_turn","迟缓","slow.png","移动-1"],["map_accuracy_until_turn","失准","accuracy.png","命中-15个百分点"]]:
		var n=remaining(unit,spec[0],turn)
		if n>0:rows.append({"name":spec[1],"icon":ROOT+spec[2],"turns":n,"phase":false,"summary":spec[3],"details":[spec[3]+"，剩余"+str(n)+"回合","同状态刷新时长，不叠加数值"]})
	return rows
