extends "res://core/main.gd"
# Preview-only camera: production scene drawing, captions and input chrome omitted.
func _draw() -> void:
 draw_set_transform(_canvas_offset())
 if hub_controller==null:return
 if view=="world":_draw_world()
 else:hub_controller.draw()
func _draw_hub_caption(_title:String,_hint:String) -> void:pass
func _draw_map_indicator(_direction:String,_at:Vector2) -> void:pass
func _panel(_rect:Rect2) -> void:pass
func _center_text(_text:String,_rect:Rect2,_color:Color=Color.WHITE,_audit:bool=true) -> void:pass
