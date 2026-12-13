extends RefCounted
## The two outer switches lift opposite side gates. One lever on the far
## side then opens the shared bridge. All geometry is derived from the quest.
const L = preload("res://core/late_dialogue.gd")
const MODULES := "res://assets/battle_tiles/modules/"
const WEST := "court_west"
const EAST := "court_east"
const INSIDE_WEST := "court_inside_west"
const INSIDE_EAST := "court_inside_east"

static func enabled(g) -> bool:
	return g.flags.get("quest", {}).get("linked_gates", false) and g.battle_data.has("court_wall")

static func begin(g) -> void:
	g.flags.quest.linked_gates = true
	restore(g)

static func middle_open(g) -> bool:
	var used: Dictionary = g.flags.quest.objects
	# A lever inside a closed side entrance cannot open the middle gate.
	return (used.get(EAST, false) and used.get(INSIDE_WEST, false)) or (used.get(WEST, false) and used.get(INSIDE_EAST, false))

static func wait_reason(g, id: String) -> String:
	if not enabled(g) or id not in [INSIDE_WEST, INSIDE_EAST]:
		return ""
	if middle_open(g):
		return "中门已开"
	if id == INSIDE_WEST and not g.flags.quest.objects.get(EAST, false):
		return "到东边开西门"
	if id == INSIDE_EAST and not g.flags.quest.objects.get(WEST, false):
		return "到西边开东门"
	return ""

static func restore(g) -> void:
	var stage: Dictionary = g.battle_data
	if not stage.has("court_wall"):
		return
	if not enabled(g):
		# A pre-update formation can stand on the new wall. Retain the old
		# open courtyard and both mandatory flags for that battle only.
		stage.objects = stage.objects.filter(func(o): return o.id in [WEST, EAST])
		for obj in stage.objects:
			obj.optional = false
			obj.label = "确认前庭西阵" if obj.id == WEST else "确认前庭东阵"
			obj.name_zh = obj.label
			obj.completed_label = "已" + str(obj.label)
		stage.goal = "确认两翼的法阵，击败前庭统领。"
		stage.tactical_notes = ["两队分别从西南、东南入场。到两座法阵南边的旗子处确认。"]
		return
	var used: Dictionary = g.flags.quest.objects
	var opened := {"west": used.get(EAST, false), "east": used.get(WEST, false), "middle": middle_open(g)}
	for obj in stage.objects:
		if obj.id in [INSIDE_WEST, INSIDE_EAST]:
			obj.map_only = not wait_reason(g, obj.id).is_empty()
	# Tile 210 is category 9, unused elsewhere in this courtyard. Close this
	# row to every movement class without changing flight over other walls.
	var row := int(stage.court_row)
	var width := int(stage.map.width)
	for costs in stage.terrain.movement_by_class_and_category.values():
		costs[9] = 255
	for x in range(1, width - 1):
		stage.map.tiles[row * width + x] = 210
	stage.art_props = stage.art_props.filter(func(prop): return not prop.get("court_piece", false))
	stage.building_sites = stage.get("building_sites", []).filter(func(site): return not site.get("court_piece", false))
	for piece in stage.court_wall:
		var x := int(piece.x)
		var sprite := str(piece.get("sprite", "closed_gate"))
		var gate := str(piece.get("door", ""))
		var is_open := bool(opened.get(gate, false))
		if is_open: sprite = "open_gate"
		var title: String = {"west":"西门", "east":"东门", "middle":"中门"}.get(gate, "前庭宫墙")
		if not gate.is_empty(): title += "已开" if is_open else "关闭"
		for dx in range(int(piece.width)):
			stage.building_sites.append({"court_piece":true, "position":[x + dx, row], "label":title})
			if is_open:
				stage.map.tiles[row * width + x + dx] = 208
		# 宫墙贴图中央两格有砖，两侧各有一格透明留白。门图正好占两格。
		var offset := -16 if gate.is_empty() else 0
		for dx in range(0, int(piece.width), 2):
			stage.art_props.append({"court_piece":true, "path":MODULES + sprite + ".png", "position":[(x + dx) * 16 + offset, row * 16]})

static func use(g, id: String) -> void:
	if id not in [WEST, EAST, INSIDE_WEST, INSIDE_EAST] or not wait_reason(g, id).is_empty() or g.flags.quest.objects.get(id, false):
		return
	g.flags.quest.objects[id] = true
	restore(g)
	# 镜头跟到真正升起的门，不留在扳动机关的人身上。
	var gate := "east" if id == WEST else ("west" if id == EAST else "middle")
	var index := 0 if id == WEST else (1 if id == EAST else 2)
	var pages = L.pages(g, L.lines("J53", "战中交互", index))
	for piece in g.battle_data.court_wall:
		if piece.get("door") == gate:
			for page in pages:
				page.focus_cell = [int(piece.x), int(g.battle_data.court_row)]
			break
	g.queue_pages(pages, "J53-" + gate.to_upper() + "-OPEN")

static func progress(g) -> String:
	if middle_open(g):
		return "中门已开。击败前庭统领。"
	var used: Dictionary = g.flags.quest.objects
	var west := bool(used.get(EAST, false))
	var east := bool(used.get(WEST, false))
	if west or east:
		var side := "两侧的门" if west and east else ("西门" if west else "东门")
		return side + "已开。穿过侧门，在门内的旗子处拉开中门。"
	return "在西边开东门，或在东边开西门。两边任选一处。"
