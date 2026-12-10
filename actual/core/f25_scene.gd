extends RefCounted
## Map tableaux played by the ordinary, saved dialogue reader.
const PESA := {"path":"res://assets/f25-cinematics/pesa-last-moments.png", "frame_size":[32,24], "columns":5}
const BOAT := "res://assets/chapter2/modules/rowboat.png"
const BOAT_WITH_CREW := "res://assets/f25-cinematics/rowboat-with-crew.png"
const DECK := "res://assets/f25-cinematics/boat-deck.png"
const BOAT_PORTRAITS := {
	"艾琳":"res://assets/f25-cinematics/eileen.png",
	"米蕾":"res://assets/f25-cinematics/mireille.png",
	"马丁":"res://assets/f25-cinematics/martin.png",
}
const ROW_OUT_TIME := 2.6
const CAPITAL := "F25-CAPITAL"
const CAPITAL_ART := "res://assets/f25-capital/"
const WAREHOUSE := "res://assets/h26-illustrations/warehouse.png"
const SEAL_LIFT_TIME := 0.38
const HANDOFF_TIME := 0.74
var owner: WeakRef
var page_index := -1
var scene_key := ""
var time := 0.0
var audit := {}

func _init(ui) -> void:
	owner = weakref(ui)

func current_key() -> String:
	var ui = owner.get_ref()
	if ui.view != "plot":return ""
	if ui.plot_index < 0 or ui.plot_index >= ui.plot_pages.size():return ""
	var key := str(ui.plot_pages[ui.plot_index].get("ch2_scene", ""))
	if key == CAPITAL:return key
	if not ui.game.F25Infiltration.enabled(ui.game):return ""
	return key if key in ["D22-DEFEAT", "F25-END"] else ""

static func capital_caption(page: Dictionary) -> bool:
	return str(page.get("f25_capital_shot", "")).ends_with("-caption")

func sealing() -> bool:
	if current_key() != CAPITAL:return false
	sync()
	var ui = owner.get_ref()
	return ui.plot_pages[ui.plot_index].get("f25_capital_shot", "") == "handoff" and time < HANDOFF_TIME

static func boat_closeup(page: Dictionary) -> bool:
	if page.get("ch2_scene", "") != "F25-END":return false
	if page.has("f25_boat_closeup"):return page.f25_boat_closeup
	# Previously saved pages lack the shot tag.
	return page.speaker == "米蕾" or (page.speaker == "艾琳" and str(page.text).begins_with("……让我"))

func reset() -> void:
	page_index = -1
	scene_key = ""
	time = 0.0
	audit.clear()

func sync(delta: float = 0.0) -> void:
	var key := current_key()
	if key.is_empty():return
	var ui = owner.get_ref()
	if scene_key != key or page_index != ui.plot_index:
		scene_key = key
		page_index = ui.plot_index
		time = 0.0
	time += delta * (4.0 if ui.instant_mode else 1.0)

func hold() -> bool:
	var key := current_key()
	if key.is_empty():return false
	sync()
	var ui = owner.get_ref()
	var page: Dictionary = ui.plot_pages[ui.plot_index]
	if key == CAPITAL:return time < 0.45 if capital_caption(page) else sealing()
	if key == "F25-END":return page.speaker == "马丁" and not boat_closeup(page) and time < ROW_OUT_TIME
	if page.speaker == "旁白":return time < 1.35
	return ui.plot_index == 0 and time < 0.70

func draw() -> void:
	sync()
	var ui = owner.get_ref()
	var bounds: Rect2 = ui._visible_native_rect()
	var page: Dictionary = ui.plot_pages[ui.plot_index]
	if scene_key == CAPITAL:
		_draw_capital(ui, bounds, page)
		return
	var area := Rect2(bounds.position, Vector2(bounds.size.x, bounds.size.y - 96))
	if scene_key == "D22-DEFEAT":_draw_last_words(ui, area, page)
	elif boat_closeup(page):_draw_boat_closeup(ui, area, page)
	else:_draw_departure(ui, area, page)

func _draw_capital(ui, bounds: Rect2, page: Dictionary) -> void:
	ui.draw_rect(bounds, Color("#111620"))
	var shot := str(page.f25_capital_shot)
	var caption := capital_caption(page)
	var bottom := bounds.end.y - 96.0
	var introduction := shot == "dispatch"
	var upper := Rect2(bounds.position + Vector2(10, 6), Vector2(bounds.size.x - 20, bottom - bounds.position.y - 12))
	if introduction:upper.size.y -= 32.0
	var picture := shot
	if shot == "handoff" and time < HANDOFF_TIME:
		picture = "seal-down" if time < SEAL_LIFT_TIME else "seal-up"
	if shot != "capital-caption":
		var path := WAREHOUSE if shot == "warehouse-caption" else CAPITAL_ART + picture + ".png"
		var texture: Texture2D = ui._tex(path)
		var size := (texture.get_size() * minf(1.0, minf(upper.size.x / texture.get_width(), upper.size.y / texture.get_height()))).floor()
		ui.draw_texture_rect(texture, Rect2((upper.get_center() - size / 2.0).round(), size), false)
	if introduction:
		var identity := Rect2(Vector2(upper.position.x, bottom - 36.0), Vector2(upper.size.x, 32.0))
		ui.safe_panels.append(identity)
		ui._center_text("雷蒙 · 护日军统帅\n萨弥 · 日冠教团派驻盐原邦的神官", identity, Color("#f0ddb2"))
		ui.safe_panels.pop_back()
	if caption:
		var title := Rect2(bounds.position + Vector2(16, 18), bounds.size - Vector2(32, 36))
		if shot == "warehouse-caption":
			title.position.y = bottom + 9.0
			title.size.y = 56.0
		var lines: Array = ui._wrapped_lines(str(page.text),title.size.x)
		var tint := Color("#f0ddb2")
		tint.a = smoothstep(0.0, 0.35, time)
		ui.safe_panels.append(title)
		ui._center_text("\n".join(lines), title, tint)
		ui.safe_panels.pop_back()
		ui._draw_indicator("down", bounds.end - Vector2(25, 23))
	audit = {"scene":scene_key, "shot":picture, "speaker":page.speaker, "page":ui.plot_index}

func _draw_boat_closeup(ui, area: Rect2, page: Dictionary) -> void:
	var deck: Texture2D = ui._tex(DECK)
	# Crop proportionally for narrow and wide windows, preserving the seat and gunwale.
	var scale := maxf(area.size.x / deck.get_width(), area.size.y / deck.get_height())
	var source_size := area.size / scale
	var source := Rect2((deck.get_size() - source_size) / 2.0, source_size)
	ui.draw_texture_rect_region(deck, area, source)
	var portrait_rect := Rect2()
	var path := str(BOAT_PORTRAITS.get(page.speaker,""))
	if not path.is_empty():
		var face: Texture2D = ui._tex(path)
		var fit := minf(1.0, (area.size.y - 8) / face.get_height())
		var size := (face.get_size() * fit).floor()
		portrait_rect = Rect2(Vector2(roundf(area.get_center().x - size.x/2), area.end.y - size.y), size)
		ui.draw_texture_rect(face, portrait_rect, false)
	audit = {"scene":scene_key, "shot":"onboard", "speaker":page.speaker, "portrait":portrait_rect, "boat_progress":1.0, "page":ui.plot_index}

func _map(ui, origin: Vector2) -> void:
	ui._draw_map(ui.game.battle_data.map, ui._tex(str(ui.graphics.compat_atlas)), origin)

func _draw_last_words(ui, area: Rect2, page: Dictionary) -> void:
	var boss: Dictionary = ui.game.find_unit(str(ui.game.battle_data.boss_id))
	var boss_cell := Vector2i(22,6) if boss.is_empty() else ui.game.pos(boss) as Vector2i
	var origin := (area.get_center() - (Vector2(boss_cell) + Vector2(.2,.5)) * 16).round()
	_map(ui, origin)
	ui.draw_rect(area, Color(.035,.05,.09,.16))
	var pose := 1
	if ui.plot_index == 0 and time < .38:pose = 0
	elif page.speaker == "旁白":
		pose = 2 if time < .22 else 3 if time < .53 else 4
	elif page.speaker == "裴萨" and str(page.text).begins_with("不能放过"):pose = 2
	var hero: Dictionary = ui.game.find_unit("eileen")
	var hero_cell := boss_cell
	if not hero.is_empty() and int(hero.hp) > 0:
		hero_cell = _eileen_mark(ui.game, hero, boss_cell)
		var actor := hero.duplicate()
		actor.acted = false
		var sprite: Dictionary = ui._map_unit_sprite(actor)
		var anchor: Array = sprite.get("tile_origin",[4,4])
		ui._draw_frame(sprite, int(sprite.get("native_cycle",[0])[0]), origin + Vector2(hero_cell)*16 - Vector2(anchor[0],anchor[1]))
	var foot := origin + Vector2(boss_cell)*16 + Vector2(8,16)
	ui._draw_frame(PESA, pose, foot - Vector2(16,22), hero_cell.x > boss_cell.x)
	audit = {"scene":scene_key, "pose":pose, "boss_cell":boss_cell, "hero_cell":hero_cell, "page":ui.plot_index}

func _eileen_mark(game, hero: Dictionary, boss: Vector2i) -> Vector2i:
	for delta in [Vector2i(-2,0),Vector2i(-2,1),Vector2i(-1,1),Vector2i(2,0),Vector2i(1,1),Vector2i(0,2)]:
		var cell: Vector2i = boss + delta
		if game.in_bounds(cell) and game.movement_cost(hero,cell) < 255 and game.can_stop(hero,cell):return cell
	return game.pos(hero)

func _draw_departure(ui, area: Rect2, page: Dictionary) -> void:
	var progress := 0.0
	if page.speaker == "马丁":progress = smoothstep(0.12, ROW_OUT_TIME, time)
	elif ui.plot_index > 0:progress = 1.0
	var mooring := Vector2(19*16, 30.1*16)
	var boat_world := mooring + Vector2(-72,40)*progress
	var camera := Vector2(19.9*16,28.4*16).lerp(Vector2(15.6*16,30.2*16),progress)
	var origin := (area.get_center() - camera).round()
	_map(ui, origin)
	var at := (origin + boat_world).round()
	var start := clampf(progress*8.0, 0.0, 1.0)
	for i in range(5):
		var spread := float(i) * 2.0
		var tip := at + Vector2(13+spread,-7-spread*.45).round()
		var glint := Color(.70,.81,.85, start * (0.64 - i*.087))
		ui.draw_rect(Rect2(tip,Vector2(4+i,1)), glint)
		ui.draw_rect(Rect2(tip+Vector2(-3,-7),Vector2(4+i,1)), glint)
	var texture: Texture2D = ui._tex(BOAT_WITH_CREW)
	# A quarter turn keeps the native pixels sharp and points the bow along the coast.
	ui.draw_set_transform(ui._canvas_offset() + at, -PI/2.0)
	ui.draw_texture(texture, -texture.get_size()/2.0, Color(.91,.93,1))
	ui.draw_set_transform(ui._canvas_offset())
	audit = {"scene":scene_key, "shot":"departure", "boat_progress":progress, "boat_world":boat_world, "page":ui.plot_index}
