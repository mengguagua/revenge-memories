extends RefCounted
## Gold is campaign-wide. Stock and redemption belong to the route convoy,
## and a deployed character uses only the potions in their own slots.
const Items = preload("res://core/item_rules.gd")
const STARTING_GOLD := 6
const SLOT_COUNT := 3
const POTION_PRICE := 3
const POTION_HEAL := 10
const KEY := "campaign_shop"
# Multiples of five keep the 80% sell price exact in whole gold.
const EQUIPMENT_PRICES := {
	1:5, 59:5, 61:5, 63:5, 65:5, 48:5,
	60:10, 62:10, 64:10, 66:10, 68:10,
	2:15, 4:15, 11:15, 20:15, 49:15, 67:15,
	3:20, 5:20, 6:20, 12:20, 13:20, 16:20, 19:20, 21:20, 22:20, 50:20, 69:20,
	14:25, 15:25, 51:25, 52:25, 54:25, 58:25,
	10:30, 18:30, 56:30, 57:30,
	7:35, 8:35, 9:35, 53:35, 55:35,
	17:40,
}

static func state(game) -> Dictionary:
	return _normalized(game.flags.get(KEY,{}),game.route)

static func _normalized(record: Dictionary, route: String) -> Dictionary:
	if record.has("stock"):return record
	var stock := {"alm":0,"celica":0}
	stock[route]=int(record.get("potions",0))
	return {"gold":int(record.get("gold",STARTING_GOLD)), "sold":record.get("sold",{"alm":[],"celica":[]}), "stock":stock, "carried":{}}

static func migrate_checkpoint(checkpoint: Dictionary) -> void:
	var flags: Dictionary=checkpoint.flags
	var record: Dictionary=flags.get(KEY,{})
	if record.has("potions"):flags[KEY]=_normalized(record,str(checkpoint.route))
	var retry: Dictionary=checkpoint.get("battle_start_snapshot",{})
	if not retry.is_empty():migrate_checkpoint(retry)
	for phase_start in checkpoint.get("battle_rewind",{}).get("starts",[]):
		migrate_checkpoint(phase_start)
	var origin: Dictionary=flags.get("training_active",{}).get("origin",{})
	if not origin.is_empty():migrate_checkpoint(origin)

static func stock_count(game) -> int:
	return int(state(game).stock[game.route])

static func slots(game, id: String) -> Array:
	return state(game).carried.get(id,[]).map(func(slot):return int(slot))

static func price(id: int) -> int:
	return int(EQUIPMENT_PRICES.get(id, 0))

static func sell_price(id: int) -> int:
	@warning_ignore("integer_division")
	return price(id)*4/5

static func valid(game, flags: Dictionary) -> bool:
	if not flags.has(KEY):return true
	var record: Variant = flags[KEY]
	if not record is Dictionary or not record.get("sold") is Dictionary:return false
	if not game.SaveValidation._integer(record.get("gold"),0,2147483647):return false
	if record.sold.size()!=2:return false
	for route in ["alm","celica"]:
		if not record.sold.get(route) is Array:return false
		for id in record.sold[route]:
			if not game.SaveValidation._integer(id,1,Items.data().items.size()-1) or price(int(id))==0:return false
	# Older shared pouches are returned to the active team's bag on load.
	if record.has("potions"):
		return not record.has("stock") and not record.has("carried") and game.SaveValidation._integer(record.potions,0,SLOT_COUNT)
	if not record.get("stock") is Dictionary or record.stock.size()!=2 or not record.get("carried") is Dictionary:return false
	for route in ["alm","celica"]:
		if not game.SaveValidation._integer(record.stock.get(route),0,2147483647):return false
	for id in record.carried:
		if not game.characters.has(id) or not record.carried[id] is Array:return false
		var occupied := {}
		for slot in record.carried[id]:
			if not game.SaveValidation._integer(slot,0,SLOT_COUNT-1) or occupied.has(int(slot)):return false
			occupied[int(slot)]=true
	return true

static func transaction_reason(game, operation: String, id: int = 0) -> String:
	if game.mode!="world":return "请在大地图打开商店"
	var record := state(game)
	match operation:
		"buy":
			if int(record.gold)<POTION_PRICE:return "金币不足"
		"sell":
			if price(id)==0 or not game.convoy[game.route].any(func(value):return int(value)==id):return "本队行囊里没有这件装备"
		"redeem":
			if price(id)==0 or not record.sold[game.route].any(func(value):return int(value)==id):return "这件装备不在本队赎回清单"
			if int(record.gold)<price(id):return "金币不足"
			if game.convoy[game.route].size()>=40:return "本队行囊已满"
		_:return "交易不可用"
	return ""

static func transact(game, operation: String, id: int = 0) -> String:
	var reason := transaction_reason(game,operation,id)
	if not reason.is_empty():return reason
	var saved: Variant = game.flags.get(KEY)
	var stored: Array = game.convoy[game.route]
	var record := state(game).duplicate(true)
	var sold: Array = record.sold[game.route]
	match operation:
		"buy":
			record.gold=int(record.gold)-POTION_PRICE
			record.stock[game.route]=int(record.stock[game.route])+1
		"sell":
			var remaining := stored.duplicate()
			remaining.remove_at(stored.map(func(value):return int(value)).find(id))
			game.convoy[game.route]=remaining
			record.gold=int(record.gold)+sell_price(id)
			sold.append(id)
		"redeem":
			game.convoy[game.route]=stored.duplicate()
			if not game.receive_equipment(id,false).valid:
				game.convoy[game.route]=stored
				return "本队行囊已满"
			record.gold=int(record.gold)-price(id)
			sold.remove_at(sold.map(func(value):return int(value)).find(id))
	game.flags[KEY]=record
	if game.save_game():return ""
	game.convoy[game.route]=stored
	if saved==null:game.flags.erase(KEY)
	else:game.flags[KEY]=saved
	return "保存失败，交易未完成"

static func allocation_reason(game, id: String, slot: int) -> String:
	if game.mode not in ["world","hub"]:return "战斗中无法分配道具"
	if not game.party.has(id) or slot<0 or slot>=SLOT_COUNT:return "该道具格不可用"
	if slots(game,id).has(slot):return ""
	if not game.can_deploy(game.roster.get(id,{})):return "该队员暂不能领取药水"
	if stock_count(game)==0:return "行囊里没有药水"
	return ""

static func transfer_potion(game, id: String, slot: int) -> String:
	var reason := allocation_reason(game,id,slot)
	if not reason.is_empty():return reason
	var prior: Variant=game.flags.get(KEY)
	var updated := state(game).duplicate(true)
	var occupied := slots(game,id)
	var stock := int(updated.stock[game.route])
	if occupied.has(slot):
		occupied.erase(slot)
		updated.stock[game.route]=stock+1
	else:
		occupied.append(slot)
		updated.stock[game.route]=stock-1
	if occupied.is_empty():updated.carried.erase(id)
	else:updated.carried[id]=occupied
	game.flags[KEY]=updated
	if game.save_game():return ""
	if prior==null:game.flags.erase(KEY)
	else:game.flags[KEY]=prior
	return "保存失败，药水位置未改变"

static func potion_reason(game, actor: Dictionary, slot: int) -> String:
	if game.mode!="battle" or game.phase!="player" or not game.battle_outcome.is_empty():return "当前不能使用道具"
	if actor.is_empty() or actor.id!=game.selected_id or actor.side!="player" or actor.acted or not actor.get("controllable",true) or actor.get("temporary",false) or not game.can_deploy(actor):
		return "当前角色不能使用道具"
	if not slots(game,str(actor.id)).has(slot):return "这个道具格是空的"
	if int(actor.hp)>=int(actor.max_hp):return "生命已满，无需用药"
	return ""

static func use_potion(game, slot: int) -> Dictionary:
	var actor: Dictionary = game.find_unit(game.selected_id)
	var reason := potion_reason(game,actor,slot)
	if not reason.is_empty():return {"reason":reason}
	var record := state(game)
	var id := str(actor.id)
	var occupied := slots(game,id)
	occupied.erase(slot)
	if occupied.is_empty():record.carried.erase(id)
	else:record.carried[id]=occupied
	var before := int(actor.hp)
	actor.hp=mini(int(actor.max_hp),before+POTION_HEAL)
	game.flags[KEY]=record
	game.mark_wait(id)
	return {"actor":actor, "heal":int(actor.hp)-before}
