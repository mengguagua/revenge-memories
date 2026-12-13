extends "res://core/main.gd"

var show_world := false
var original_world := false
var preview_ready := false

func _ready() -> void:
	super._ready()
	set_process(false)
	set_process_input(false)
	set_physics_process(false)
	elapsed = 0.75
	instant_mode = true
	title_menu = false

func _canvas_offset() -> Vector2:
	return Vector2.ZERO if show_world else super._canvas_offset()

func _draw() -> void:
	if not preview_ready: return
	draw_set_transform(_canvas_offset())
	if not show_world:
		hub_controller.draw()
		return
	var visual = _world_visual_data() if original_world else world_ambient.reef_visual(_world_visual_data(),world)
	_draw_ocean(Vector2.ZERO)
	_draw_second_chapter_world(visual,Vector2.ZERO)
	world_ambient.air(self, Vector2.ZERO)
