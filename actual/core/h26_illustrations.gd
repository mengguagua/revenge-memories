extends RefCounted
## Saved story pages carry a picture key rather than a path or a timed cut.
const ROOT := "res://assets/h26-illustrations/"
const PICTURES := ["warehouse", "chart", "gangway", "reef", "dockyard", "stone_gate"]

static func active(page: Dictionary) -> bool:
	return str(page.get("h26_picture", "")) in PICTURES

static func draw(ui, page: Dictionary, panel_top: float) -> void:
	var bounds: Rect2 = ui._visible_native_rect()
	var area := Rect2(bounds.position + Vector2(10, 6), Vector2(bounds.size.x - 20, panel_top - bounds.position.y - 12))
	ui.draw_rect(bounds, Color("#111620"))
	var picture: Texture2D = ui._tex(ROOT + str(page.h26_picture) + ".png")
	if picture == null or area.size.y <= 0.0:return
	var size := (picture.get_size() * minf(1.0, minf(area.size.x / picture.get_width(), area.size.y / picture.get_height()))).floor()
	ui.draw_texture_rect(picture, Rect2((area.get_center() - size / 2.0).round(), size), false)
