extends RefCounted

const ASSETS = "res://assets/promotion-ceremony-20261126/"
const EFFECTS = ASSETS + "class-effects/"
const DURATION = 3.55
const REVEAL = 1.04

var ui
var art
var config: Dictionary
var previous_view := ""
var before: Dictionary
var after: Dictionary
var spec: Dictionary
var elapsed := 0.0

func _init(owner):
	ui = owner
	art = preload("res://core/progression_art.gd").new(owner)
	config = JSON.parse_string(FileAccess.get_file_as_string(EFFECTS + "ceremony.json"))

func start(old: Dictionary, updated: Dictionary) -> void:
	var key := str(updated.get("hero_profession", int(updated.class_id)))
	spec = config.jobs.get(key, {})
	if spec.is_empty():return
	before = old.duplicate(true)
	after = updated.duplicate(true)
	previous_view = ui.view
	elapsed = 0.0
	ui.held_direction = Vector2i.ZERO
	ui.view = "promotion"
	ui.audio.play_jingle(str(spec.cue))
	ui.queue_redraw()

func process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:finish()
	ui.queue_redraw()

func skip() -> void:
	if elapsed >= REVEAL:finish()

func finish() -> void:
	ui.audio.stop_jingle(str(spec.cue))
	ui.view = previous_view
	ui.queue_redraw()

func profession(actor: Dictionary) -> String:
	return preload("res://core/equipment_comparison.gd").profession_name(actor, ui.game.catalog.classes)

func _movement(time: float) -> Vector2:
	var anticipation := sin(clampf(time / REVEAL, 0.0, 1.0) * PI)
	var finish_ := clampf((time - REVEAL) / 0.68, 0.0, 1.0)
	var lift := sin(finish_ * PI)
	match str(spec.motion):
		"ride":return Vector2(-19.0 * smoothstep(0.25, REVEAL, time) * pow(1.0 - finish_, 2), 0)
		"brace":return Vector2(0, roundf(3 * anticipation) + roundf(lift * 2))
		"rise":return Vector2(lift * 14, -24.0 * lift)
		"draw":return Vector2(-5.0 * anticipation + 9.0 * lift, 0)
		"aim":return Vector2(-6.0 * anticipation + 4.0 * lift, 2.0 * anticipation)
		_:return Vector2(0, -3.0 * anticipation - 3.0 * lift)

func _effect(layer_name: String, anchor: Vector2, safe: Rect2) -> void:
	var layer: Dictionary = spec.layers.get(layer_name, {})
	if layer.is_empty():return
	var frame := floori(elapsed * float(layer.fps))
	if frame >= int(layer.frames):return
	var size := Vector2(layer.size[0], layer.size[1])
	var columns := int(layer.columns)
	var source := Rect2(Vector2(frame % columns, int(frame / columns)) * size, size)
	var bounds := Rect2((anchor - Vector2(layer.pivot[0], layer.pivot[1])).floor(), size)
	if not safe.encloses(bounds):ui.layout_errors.append("Promotion effect outside stage: " + str(layer.path))
	ui.draw_texture_rect_region(ui._tex(EFFECTS + str(layer.path)), bounds, source)

func draw() -> void:
	var bounds: Rect2 = ui._visible_native_rect()
	var size := Vector2(minf(bounds.size.x - 16, 368.0), 216)
	var r := Rect2((bounds.get_center() - size / 2).floor(), size)
	var stage := Rect2(r.position + Vector2(14, 42), Vector2(size.x - 28, 130))
	var color := Color(str(spec.color))
	var revealed := elapsed >= REVEAL
	art.audit.clear()
	art.surfaces.clear()
	art.surface_audit.clear()
	ui.field_notes.bodies.clear()
	ui.draw_rect(bounds, Color("101b30"))
	art.panel(r)
	art.panel(stage, false, "card")
	art.text(str(after.name_zh) + " · 职业进阶", Rect2(r.position + Vector2(12, 13), Vector2(size.x - 24, 18)), art.GOLD)
	var at := Vector2(stage.get_center().x, stage.end.y - 18)
	var moving := _movement(elapsed).round()
	var glint := maxf(0.0, 1.0 - absf(elapsed - REVEAL) / .19)
	var safe := stage.grow(-8)
	_effect("back", at + Vector2(moving.x, 0), safe)
	var body := Rect2(at + moving - Vector2(55, 80), Vector2(110, 80))
	ui.field_notes.draw_body(after if revealed else before, body, "ceremony", Color.WHITE.lerp(color, .24 * glint))
	_effect("front", at + moving, safe)
	art.text(profession(before) + " → " + profession(after),
		Rect2(r.position + Vector2(12, 182), Vector2(size.x - 24, 18)), color if revealed else art.INK)
	for pose in ui.field_notes.bodies:
		if not safe.encloses(pose.bounds):ui.layout_errors.append("Promotion actor outside stage")
	ui.presentation_audit.promotion_ceremony = {
		"panel": r, "stage": stage, "time": elapsed, "cue": spec.cue,
		"before": before.id, "destination": profession(after), "revealed": revealed,
		"body": ui.field_notes.bodies.duplicate(true), "text": art.audit.duplicate(true)
	}
