extends RefCounted
## One world-configured pair. Planning uses the exchange's shadow units;
## committing a real hit never creates another hit, counter or defence roll.
const CONFIG := "life_link"
const BATTLE := "life_link_battle"
const REMAINDERS := "life_link_exp_remainders"

static func config(g) -> Dictionary:
	return g.flags.get(CONFIG, {"enabled":false,"pair":[]})

static func eligible(g, unit:Dictionary, world:bool=false) -> bool:
	var id=str(unit.get("id",""))
	return (not unit.is_empty() and g.roster.has(id) and (not world or g.party.has(id))
		and unit.get("side","player")=="player" and int(unit.get("hp",0))>0
		and not unit.get("dead",false) and not unit.get("dying",false)
		and not unit.get("temporary",false) and not unit.get("neutral",false)
		and not unit.get("event_object",false) and not unit.get("hidden",false)
		and not unit.get("escaped",false) and not unit.get("retreated",false))

static func candidates(g) -> Array:
	return g.party.filter(func(id):return eligible(g,g.roster.get(str(id),{}),true))

static func configure(g, pair:Array, enabled:bool=true) -> bool:
	if g.mode!="world":return false
	if enabled and (pair.size()!=2 or pair[0]==pair[1] or not pair.all(func(id):return id is String and eligible(g,g.roster.get(id,{}),true))):return false
	g.flags[CONFIG]={"enabled":enabled,"pair":pair.duplicate() if enabled else []}
	return true

static func prepare_battle(g) -> void:
	var c=config(g);var ids:Array=[]
	for unit in g.units:
		if eligible(g,unit):ids.append(str(unit.id))
	var pair:Array=c.get("pair",[]).duplicate()
	var enabled=bool(c.get("enabled",false)) and not g.Training.active(g)
	if not enabled or pair.size()!=2 or not pair.all(func(id):return ids.has(id)):pair=[]
	g.flags[BATTLE]={"enabled":enabled,"pair":pair,"ended":false,"participants":ids}

static func battle(g) -> Dictionary:
	return g.flags.get(BATTLE,{})

static func partner(g, unit:Dictionary, living:bool=true) -> Dictionary:
	if unit.is_empty() or g.Training.active(g):return {}
	var b=battle(g);var pair:Array=b.get("pair",[]);var id=str(unit.get("id",""))
	if not b.get("enabled",false) or pair.size()!=2 or not pair.has(id):return {}
	var peer=g.find_unit(str(pair[1-pair.find(id)]))
	if living and (b.get("ended",false) or not eligible(g,unit) or not eligible(g,peer)):return {}
	return peer

static func refresh(g) -> void:
	var b=battle(g);var pair:Array=b.get("pair",[])
	if pair.size()==2 and not b.get("ended",false):
		if pair.any(func(id):return not eligible(g,g.find_unit(str(id)))):b.ended=true

static func split(g, target:Dictionary, damage:int, shadow:Dictionary, affected:Array=[]) -> Dictionary:
	if damage<=0 or not eligible(g,target) or g.Training.active(g):return {}
	var b=battle(g);var pair:Array=b.get("pair",[]);var id=str(target.id)
	if not b.get("enabled",false) or b.get("ended",false) or pair.size()!=2 or not pair.has(id):return {}
	var peer_id=str(pair[1-pair.find(id)])
	# The same announced area wave hitting both members is not shared again.
	if affected.has(id) and affected.has(peer_id):return {}
	var original=g.find_unit(peer_id)
	var peer:Dictionary=shadow.get(peer_id,original)
	if not eligible(g,peer):return {}
	var amount=mini(damage/2,maxi(0,int(peer.hp)-1))
	if amount<=0:return {}
	if not shadow.has(peer_id):shadow[peer_id]=peer.duplicate(true);peer=shadow[peer_id]
	var before=int(peer.hp);peer.hp=before-amount
	return {"unit":peer_id,"target":id,"damage":amount,"hp_before":before,"hp_after":int(peer.hp),"remaining_damage":damage-amount}

static func commit(g, event:Dictionary) -> void:
	var receipt:Dictionary=event.get("life_link",{})
	if not receipt.is_empty():
		var peer=g.find_unit(str(receipt.unit))
		if not peer.is_empty():
			var before=int(peer.hp);peer.hp=int(receipt.hp_after)
			g.Battlefield.record_damage(g,str(peer.id),maxi(0,before-int(peer.hp)))
	refresh(g)

static func experience(g, unit:Dictionary, gain:int) -> int:
	var b=battle(g)
	if gain<=0 or not b.get("enabled",false) or g.mode not in ["battle","victory","defeat"] or g.battle_settled or g.Training.active(g):return gain
	var id=str(unit.get("id",""));var participants:Array=b.get("participants",[])
	if not participants.has(id):
		if not eligible(g,g.find_unit(id)):return gain
		participants.append(id);b.participants=participants
	var remainders:Dictionary=g.flags.get(REMAINDERS,{})
	var scaled=gain*9+int(remainders.get(id,0))
	remainders[id]=scaled%10;g.flags[REMAINDERS]=remainders
	return scaled/10

static func valid(g, flags:Dictionary) -> bool:
	if flags.has(CONFIG):
		var c=flags[CONFIG]
		if not c is Dictionary or not c.get("enabled") is bool or not _pair(g,c.get("pair")):return false
		if bool(c.enabled)!=(c.pair.size()==2):return false
	if flags.has(BATTLE):
		var b=flags[BATTLE]
		if not b is Dictionary or not b.get("enabled") is bool or not b.get("ended") is bool or not _pair(g,b.get("pair")):return false
		if not b.enabled and not b.pair.is_empty():return false
		if not b.get("participants") is Array or b.participants.size()>g.characters.size():return false
		var seen={}
		for id in b.participants:
			if not id is String or not g.characters.has(id) or seen.has(id):return false
			seen[id]=true
	if flags.has(REMAINDERS):
		var r=flags[REMAINDERS]
		if not r is Dictionary:return false
		for id in r:
			if not id is String or not g.characters.has(id) or not r[id] is int and not r[id] is float:return false
			if float(r[id])!=floorf(float(r[id])) or float(r[id])<0 or float(r[id])>9:return false
	return true

static func _pair(g, value:Variant) -> bool:
	if not value is Array or value.size() not in [0,2]:return false
	return value.is_empty() or (value[0] is String and value[1] is String and value[0]!=value[1] and g.characters.has(value[0]) and g.characters.has(value[1]))
