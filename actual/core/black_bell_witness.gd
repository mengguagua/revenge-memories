extends RefCounted
## The cart is a timed conversation on the road, not a combatant or an escort.
const L = preload("res://core/late_dialogue.gd")
const CART := "witness_cart"

static func begin(g) -> void:
	g.flags.quest.witness_cart = true
	restore(g)

static func heard(g) -> bool:
	var q: Dictionary = g.flags.get("quest", {})
	return q.get(CART, false) and q.get("objects", {}).get(CART, false)

static func wait_reason(g, id: String) -> String:
	if id != CART:
		return ""
	if not g.flags.get("quest", {}).get(CART, false) or g.turn > g.battle_data.witness_road.size():
		return "车已出村"
	return ""

static func restore(g) -> void:
	var stage: Dictionary = g.battle_data
	if not stage.has("witness_road"):
		return
	# Older battles had no cart. Preserve their objectives and avoid showing a
	# newly spawned interaction during load, retry or turn rewind.
	if not g.flags.get("quest", {}).get(CART, false):
		stage.objects = stage.objects.filter(func(o): return o.id != CART)
		stage.goal = "击败焚毁队长。名册尚存时要取回名册，已经焚毁仍可过关。"
		stage.tactical_notes = ["到东屋南门取回名册，并确认西南的避难院，胜利后可领取续愿戒。"]
		return
	# 接通西边的村路，车往左出村。旧战局保留原来的林地与移动消耗。
	var row := int(stage.witness_road.front()[1])
	var tiles: Array = stage.witness_road_art
	for x in range(tiles.size()):
		stage.art_layers[0][row][x] = tiles[x]
		stage.map.tiles[row * int(stage.map.width) + x] = 48
	for grid in [stage.logic_grid, stage.visual_ground]:
		grid[row] = "p".repeat(tiles.size()) + str(grid[row]).substr(tiles.size())
	stage.natural_props = stage.natural_props.filter(func(p): return int(p.position[1]) != row * 16 or int(p.position[0]) >= tiles.size() * 16)
	place_cart(g)

static func place_cart(g) -> void:
	var stage: Dictionary = g.battle_data
	var road: Array = stage.witness_road
	for obj in stage.objects:
		if obj.id == CART:
			obj.position = road[clampi(g.turn - 1, 0, road.size() - 1)].duplicate()
			# Keep the cart in view until the conversation is over.
			obj.map_only = g.turn > road.size() or (heard(g) and int(g.flags.quest.get("witness_turn", 0)) != g.turn)
			return

static func next_turn(g) -> void:
	if g.phase != "player" or not g.flags.quest.get(CART, false):
		return
	place_cart(g)
	if not heard(g) and g.turn == g.battle_data.witness_road.size() + 1:
		var cell: Array = g.battle_data.witness_road.back()
		var pages = L.pages(g, L.lines("S41", "战中交互", 4))
		for page in pages:
			page.focus_cell = [int(cell[0]), int(cell[1])]
		g.queue_pages(pages, "S41-CART-LEFT")

static func ask(g) -> void:
	if heard(g) or not wait_reason(g, CART).is_empty():
		return
	# 第一次拦车时只画老人亲眼见过的一家。名册的第二页必须留到东屋取回原件时。
	var pages = L.pages(g, L.lines("S41", "战中交互", 3))
	var cell: Array = g.battle_data.witness_road[g.turn - 1]
	for page in pages:
		page.focus_cell = [int(cell[0]), int(cell[1])]
	g.flags.quest.witness_turn = g.turn
	g.flags.quest.objects[CART] = true
	g.queue_pages(pages, "S41-WITNESS")
	place_cart(g)

static func progress(g) -> Array[String]:
	var result: Array[String] = []
	var used: Dictionary = g.flags.quest.objects
	var saved := bool(used.get("black_register", false))
	if heard(g):
		result.append("老人已说清是谁押了老师傅一家进村。")
	elif g.turn > g.battle_data.witness_road.size():
		result.append("老人已离村。")
	else:
		result.append("回乡的车正沿西南村路往西走。第 5 回合结束前，到车旁选「问车上的老人」。")
	if g.flags.quest.get("record_lost", false):
		result.append("名册已烧毁，无法领取续愿戒。")
		return result
	if saved:
		result.append("名册已取回。")
	else:
		result.append("第 %d 回合起，焚毁兵会赶往东屋。若让他连续两回合在南门点火，名册就会烧毁。" % int(g.battle_data.burn_start))
	if not used.get("refuge_court", false):
		result.append("要领续愿戒，还得在胜利前确认西南的避难院。" if saved else "要领续愿戒，请在胜利前取回名册并确认西南的避难院。")
	else:
		result.append("胜利后可到避难院领取续愿戒。" if saved else "避难院已确认。要领续愿戒，还得在胜利前取回名册。")
	return result
