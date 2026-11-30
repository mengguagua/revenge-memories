extends RefCounted
## Use the standard menu input, pagination and focus, with a price column and
## the same panel material as the world settings.
const Rules = preload("res://core/shop_rules.gd")
const CHEST := "res://assets/shop-ui/shop.png"
const COIN := "res://assets/shop-ui/coin.png"
const POTION := "res://assets/shop-ui/potion.png"
const BACK := "res://assets/story-memories/settings-icons/return.png"
const CAPACITY := 5
const ROW_HEIGHT := 24.0
const HEADER := 51.0

var ui
var rows: Array = []
var footer := ""
var confirmation := ""
var equipment_id := 0
var potion_slot := 0
var member_id := ""

func _init(owner) -> void:
	ui=owner

func active() -> bool:
	return handles(ui.menu_context)

func handles(context: String) -> bool:
	return context.begins_with("shop:") or context in ["potion_members","potion_loadout","battle_items","potion_confirm"]

func battle_items() -> bool:
	return ui.menu_context in ["battle_items","potion_confirm"]

func row(label: String, action: String, value: String = "", icon: String = "", muted: bool = false) -> Dictionary:
	return {"label":label,"action":action,"value":value,"icon":icon,"muted":muted}

func page(context: String, options: Array, note: String) -> void:
	rows=options
	footer=note
	ui.notice_time=0
	ui._open_menu(context,rows.map(func(option):return option.label),rows.map(func(option):return option.action),Vector2.ZERO)
	ui.queue_redraw()

func open() -> void:
	page("shop:root",[
		row("购买药水","buy","%d金币"%Rules.POTION_PRICE,POTION),
		row("贩卖装备","sell","",CHEST),
		row("赎回装备","redeem","",BACK),
	],"本队行囊有 %d 瓶药水"%Rules.stock_count(ui.game))

func equipment_list(operation: String, message: String = "") -> void:
	var selling := operation=="sell"
	var equipment: Array = ui.game.convoy[ui.game.route] if selling else Rules.state(ui.game).sold[ui.game.route]
	var options: Array = []
	for item in Rules.Items.inventory_groups(equipment):
		var id := int(item.id)
		if Rules.price(id)==0:continue
		var cost := "+%d金币"%Rules.sell_price(id) if selling else "%d金币"%Rules.price(id)
		var unaffordable := not selling and int(Rules.state(ui.game).gold)<Rules.price(id)
		options.append(row(item.label,"select:%d"%id,cost,"",unaffordable))
	var note := "本队行囊装备按原价八折收购" if selling else "按装备原价赎回至本队行囊"
	if options.is_empty():
		note="本队行囊暂无可贩卖装备" if selling else "本队暂无已贩卖的装备"
		options.append(row("返回商店","back"))
	page("shop:"+operation,options,note if message.is_empty() else message)

func confirm_trade(operation: String, id: int = 0, message: String = "") -> void:
	confirmation=operation
	equipment_id=id
	var label := "购买药水" if operation=="buy" else ("贩卖 " if operation=="sell" else "赎回 ")+str(Rules.Items.item(id).name_zh)
	var cost := "%d金币"%Rules.POTION_PRICE if operation=="buy" else "+%d金币"%Rules.sell_price(id) if operation=="sell" else "%d金币"%Rules.price(id)
	var reason := Rules.transaction_reason(ui.game,operation,id)
	var note := message if not message.is_empty() else reason
	if note.is_empty():
		note="恢复%dHP · 购买后存入本队行囊"%Rules.POTION_HEAL if operation=="buy" else "装备送入赎回清单" if operation=="sell" else "装备收回本队行囊"
	page("shop:confirm",[row(label,"commit",cost,POTION if operation=="buy" else "",not reason.is_empty()),row("取消","back")],note)

func open_members() -> void:
	var options: Array = []
	for id in ui.game.party:
		var occupied := Rules.slots(ui.game,str(id))
		var unit: Dictionary=ui.game.roster[id]
		options.append(row(str(unit.name_zh),"member:"+str(id),"%d/%d 格"%[occupied.size(),Rules.SLOT_COUNT],"",not ui.game.can_deploy(unit)))
	page("potion_members",options,"选择队员，打开其道具栏")
	for i in range(options.size()):
		if options[i].action=="member:"+member_id:
			ui._move_menu_selection(i)
			break

func open_loadout(id: String, message: String = "") -> void:
	member_id=id
	var occupied := Rules.slots(ui.game,id)
	var options: Array = []
	for slot in range(Rules.SLOT_COUNT):
		var full := occupied.has(slot)
		var unavailable := not Rules.allocation_reason(ui.game,id,slot).is_empty()
		options.append(row("%d  %s"%[slot+1,"药水" if full else "空位"],"slot:%d"%slot,
			"放回行囊" if full else "取出药水",POTION if full else "",unavailable))
	var note := "选择空位取出药水，选择药水放回行囊"
	page("potion_loadout",options,note if message.is_empty() else message)

func open_items(message: String = "") -> void:
	var occupied := Rules.slots(ui.game,ui.game.selected_id)
	var options: Array = []
	for i in range(Rules.SLOT_COUNT):
		var full := occupied.has(i)
		options.append(row("%d  %s"%[i+1,"药水" if full else "空位"],"slot:%d"%i,"恢复%dHP"%Rules.POTION_HEAL if full else "",POTION if full else "",not full))
	var note := "战前可从装备行囊取出药水" if occupied.is_empty() else "对自己使用 · 消耗本次行动"
	page("battle_items",options,note if message.is_empty() else message)

func confirm_potion(slot: int) -> void:
	var actor: Dictionary=ui.game.find_unit(ui.game.selected_id)
	var reason := Rules.potion_reason(ui.game,actor,slot)
	if not reason.is_empty():
		open_items(reason)
		ui._move_menu_selection(slot)
		return
	potion_slot=slot
	var before := int(actor.hp)
	var after := mini(int(actor.max_hp),before+Rules.POTION_HEAL)
	page("potion_confirm",[row("使用药水","use","恢复%dHP"%(after-before),POTION),row("取消","back")],
		"%s  HP %d → %d/%d"%[actor.name_zh,before,after,int(actor.max_hp)])

func cancel(context: String) -> void:
	match context:
		"shop:root":ui.story_memories.open_settings()
		"shop:receipt":
			if confirmation=="buy":open()
			else:equipment_list(confirmation)
		"shop:sell","shop:redeem":open()
		"shop:confirm":
			if confirmation=="buy":open()
			else:equipment_list(confirmation)
		"potion_members":ui._camp_action("convoy")
		"potion_loadout":open_members()
		"battle_items":ui._unit_action_menu()
		"potion_confirm":open_items();ui._move_menu_selection(potion_slot)
	ui.queue_redraw()

func choose(action: String, context: String) -> void:
	if action=="back":cancel(context);return
	match context:
		"shop:root":
			if action=="buy":confirm_trade("buy")
			else:equipment_list(action)
		"shop:sell","shop:redeem":
			confirm_trade(context.get_slice(":",1),int(action.get_slice(":",1)))
		"shop:confirm":
			var error := Rules.transact(ui.game,confirmation,equipment_id)
			if not error.is_empty():confirm_trade(confirmation,equipment_id,error);return
			var text := "药水已存入本队行囊" if confirmation=="buy" else "装备已加入赎回清单" if confirmation=="sell" else "装备已放回本队行囊"
			page("shop:receipt",[row("继续","back")],text)
		"potion_members":open_loadout(action.get_slice(":",1))
		"potion_loadout":
			var slot := int(action.get_slice(":",1))
			var returning := Rules.slots(ui.game,member_id).has(slot)
			var error := Rules.transfer_potion(ui.game,member_id,slot)
			var receipt := "药水已放回行囊" if returning else "药水已放入第%d格"%(slot+1)
			open_loadout(member_id,receipt if error.is_empty() else error)
			ui._move_menu_selection(slot)
		"battle_items":confirm_potion(int(action.get_slice(":",1)))
		"potion_confirm":ui._use_battle_potion(potion_slot)

func rect() -> Rect2:
	var bounds: Rect2=ui._visible_native_rect()
	var scroll := 19.0 if rows.size()>CAPACITY else 0.0
	var size := Vector2(minf(bounds.size.x-16,232),HEADER+mini(rows.size(),CAPACITY)*ROW_HEIGHT+33+scroll)
	var at := (bounds.get_center()-size/2).floor()
	if battle_items() and bounds.size.x>=292:
		var actor_x: float = ui._battle_cell_screen(ui.game.cursor).x
		at.x=bounds.position.x+8 if actor_x>bounds.get_center().x else bounds.end.x-size.x-8
	return Rect2(at,size)

func row_rect(slot: int) -> Rect2:
	var panel := rect()
	return Rect2(panel.position+Vector2(13,HEADER+slot*ROW_HEIGHT),Vector2(panel.size.x-26,ROW_HEIGHT))

func page_rect(step: int) -> Rect2:
	var panel := rect()
	return Rect2(panel.position+Vector2(14 if step<0 else panel.size.x-38,panel.size.y-43),Vector2(24,18))

func draw() -> void:
	var panel := rect()
	var material=ui.story_memories
	material.art.audit.clear()
	ui.menu_scroll=clampi(ui.menu_scroll,maxi(0,ui.menu_selected-CAPACITY+1),ui.menu_selected)
	material.frame(panel,6)
	var title: String={
		"shop:root":"商店","shop:sell":"贩卖装备","shop:redeem":"赎回装备",
		"shop:confirm":"确认交易","shop:receipt":"交易完成",
		"potion_members":"分配药水","potion_loadout":"%s · 道具栏"%str(ui.game.roster.get(member_id,{}).get("name_zh","")),
		"battle_items":"战斗道具","potion_confirm":"确认用药",
	}[ui.menu_context]
	material.scaled_label(title,Rect2(panel.position+Vector2(14,10),Vector2(panel.size.x-28,18)),14)
	var stats := "本队行囊 · 药水 %d 瓶"%Rules.stock_count(ui.game)
	var trading: bool=ui.menu_context.begins_with("shop:")
	if trading:stats="%d 金币"%int(Rules.state(ui.game).gold)
	if battle_items():
		var actor: Dictionary=ui.game.find_unit(ui.game.selected_id)
		stats="%s · %d/%d 格已用"%[actor.get("name_zh",""),Rules.slots(ui.game,ui.game.selected_id).size(),Rules.SLOT_COUNT]
	var stats_rect := Rect2(panel.position+Vector2(14,31),Vector2(panel.size.x-28,14))
	if trading:
		var width: float=ui._small_text_width(stats)
		var group := Rect2(Vector2(floorf(stats_rect.get_center().x-(width+19)/2),stats_rect.position.y-1),Vector2(width+19,16))
		ui.draw_texture(ui._tex(COIN),group.position)
		stats_rect=Rect2(group.position+Vector2(19,1),Vector2(width,14))
	material.label(stats,stats_rect,true,Color("ead4a5"))
	var is_pouch: bool=ui.menu_context in ["battle_items","potion_loadout"]
	for i in range(ui.menu_scroll,mini(rows.size(),ui.menu_scroll+CAPACITY)):
		var entry: Dictionary=rows[i]
		var area := row_rect(i-ui.menu_scroll).grow_individual(0,-1,0,-1)
		var focused: bool=i==ui.menu_selected
		material.flat_row(area,focused)
		var label_color := Color("93a1b1") if entry.muted else Color("f0d8a9") if focused else Color("e0e7ed")
		var content := area.grow_individual(-8,-2,-8,-2)
		if not entry.icon.is_empty():
			var icon_rect := Rect2(Vector2(content.position.x,area.get_center().y-8).round(),Vector2(16,16))
			ui.draw_texture(ui._tex(entry.icon),icon_rect.position)
			if not area.encloses(icon_rect):ui.layout_errors.append("Shop icon outside row")
		if not entry.icon.is_empty() or is_pouch:
			content.position.x+=21
			content.size.x-=21
		if entry.value.is_empty():
			material.label(entry.label,content,false,label_color,entry.icon.is_empty() and not is_pouch)
		else:
			var value_width: float=ui._text_width(entry.value)
			var value_rect := Rect2(Vector2(content.end.x-value_width,content.position.y),Vector2(value_width,content.size.y))
			content.size.x-=value_width+7
			material.label(entry.label,content,ui._text_width(entry.label)>content.size.x,label_color,false)
			material.label(entry.value,value_rect,false,Color("9da9b7") if entry.muted else Color("e9cb91"))
	if rows.size()>CAPACITY:
		var region := Rect2(panel.position+Vector2(40,panel.size.y-44),Vector2(panel.size.x-80,17))
		material.label("%d至%d/%d"%[ui.menu_scroll+1,mini(ui.menu_scroll+CAPACITY,rows.size()),rows.size()],region,true,Color("c4cbd6"))
		if ui.menu_scroll>0:ui._draw_indicator("up",page_rect(-1).get_center()-Vector2(4,4))
		if ui.menu_scroll+CAPACITY<rows.size():ui._draw_indicator("down",page_rect(1).get_center()-Vector2(4,4))
	material.label(footer,Rect2(panel.position+Vector2(14,panel.size.y-27),Vector2(panel.size.x-28,18)),true,Color("c5d0dc"))
	ui.presentation_audit.shop={"context":ui.menu_context,"panel":panel,"text":material.art.audit.duplicate(true)}
