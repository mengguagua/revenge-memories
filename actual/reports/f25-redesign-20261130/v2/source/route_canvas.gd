extends "res://reports/f25-redesign-20261130/source/canvas.gd"

const ROUTE_COLOR := Color("#79dceb")
const EXIT_COLOR := Color("#b4ed93")
const BOX_COLOR := Color("#ffce78")
const SPAWN_COLOR := Color("#f5d78a")

var watch: Array = []
var route_points: Array = []
var retreat_points: Array = []
var mob_tags: Dictionary = {}
var show_route := false

func _draw() -> void:
	super._draw()
	if game.battle_data.is_empty() or not is_node_ready():
		return

	for guard in watch:
		var tint := Color(str(guard.color))
		for cell in guard.cells:
			var at := Vector2(PAD, PAD) + Vector2(cell) * 16
			draw_rect(Rect2(at + Vector2.ONE, Vector2(14, 14)), Color(tint, 0.38))
			draw_rect(Rect2(at + Vector2(2, 2), Vector2(3, 3)), tint)

	if show_route:
		var line := PackedVector2Array()
		for step in route_points:
			for cell in step.path:
				line.append(_cell_center(cell))
		if line.size() > 1:
			draw_polyline(line, Color("#122c37"), 5.0)
			draw_polyline(line, ROUTE_COLOR, 2.5)

	for actor in game.units:
		if int(actor.get("hp", 0)) <= 0 or actor.get("hidden", false):
			continue
		_draw_route_actor(actor)

	for guard in watch:
		var at := _cell_center(guard.position)
		var direction := Vector2(game.F25Infiltration.FACING[int(guard.direction)])
		var side := Vector2(-direction.y, direction.x)
		var tint := Color(str(guard.color))
		var tip := at + direction * 14
		draw_colored_polygon(PackedVector2Array([tip, tip - direction * 6 + side * 4, tip - direction * 6 - side * 4]), tint)
		_badge(at + Vector2(-10, -10), str(guard.number), tint, 6.5)

	if show_route:
		for step in route_points:
			_badge(_cell_center(step.to) + Vector2(-9, 8), str(step.turn), ROUTE_COLOR, 7.0)
		for step in retreat_points:
			_badge(_cell_center(step.to) + Vector2(11, -5), str(step.turn), EXIT_COLOR, 7.5)
		_pin(Vector2i(21, 7), "B", BOX_COLOR, Vector2(6, -12))
		_pin(Vector2i(22, 6), "P", BOX_COLOR, Vector2(12, -12))
		_pin(Vector2i(20, 25), "E", EXIT_COLOR, Vector2(-12, -12))

func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(PAD + 8, PAD + 8) + Vector2(cell) * 16

func _draw_route_actor(actor: Dictionary) -> void:
	var tint := Color("#f09f9b") if actor.side == "enemy" else ROUTE_COLOR
	if actor.side not in ["player", "enemy"]:
		tint = Color("#afbcad")
	var at := _cell_center(game.pos(actor))
	draw_rect(Rect2(at + Vector2(-6, 5), Vector2(12, 3)), Color("#13222c"))
	draw_rect(Rect2(at + Vector2(-5, 6), Vector2(10, 1)), tint)
	var unit := actor.duplicate()
	unit.acted = false
	var sprite := _map_unit_sprite(unit)
	if sprite.is_empty():
		if actor.side in ["player", "enemy"]:
			push_error("Missing F25 report sprite for " + str(actor.id))
		return
	var tile_origin: Array = sprite.get("tile_origin", [4, 4])
	var frames: Array = sprite.get("native_cycle", sprite.get("directions", {}).get("down", [0]))
	var frame := int(frames[0])
	_draw_frame(sprite, frame, at - Vector2(8 + tile_origin[0], 8 + tile_origin[1]), bool(sprite.get("idle_flip", false)))
	if mob_tags.has(actor.id):
		var tag: Dictionary = mob_tags[actor.id]
		_badge(at + Vector2(10, -10), str(tag.text), SPAWN_COLOR, 6.5)

func _badge(at: Vector2, value: String, tint: Color, radius: float) -> void:
	draw_circle(at, radius, Color("#13242d"))
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(font, at + Vector2(-width * 0.5, 3), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, tint)

func _pin(cell: Vector2i, value: String, tint: Color, offset: Vector2) -> void:
	var at := _cell_center(cell)
	draw_line(at, at + offset, Color("#13242d"), 4)
	draw_line(at, at + offset, tint, 2)
	draw_circle(at, 3, tint)
	_badge(at + offset, value, tint, 7.5)
