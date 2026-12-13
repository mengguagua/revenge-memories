extends "res://tools/map_catalog_canvas.gd"

func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	small_font = GameState.read_json("res://data/legacy/font_small_zh.json")
	chinese_font = GameState.read_json("res://data/legacy/font_zh.json")
	graphics = CampaignArt.graphics()
	elapsed = 0.75

func _draw() -> void:
	if game.battle_data.is_empty() or not is_node_ready() or not game.flags.has("quest"): return
	var d = game.battle_data
	var origin = Vector2(PAD,PAD)
	_draw_map(d.map, _tex(d.art_atlas), origin)
	for unit in d.npc_units:
		var at = origin + Vector2(unit.position[0],unit.position[1])*16
		if unit.has("sprite_path"):
			var texture = _tex(str(unit.sprite_path))
			var offset = Vector2((texture.get_width()-16)/2,texture.get_height()-16)
			if unit.has("sprite_offset"): offset = -Vector2(unit.sprite_offset[0],unit.sprite_offset[1])
			draw_texture(texture,at-offset)
		elif unit.id == "medicine_wagon":
			_draw_medicine_transport(unit,at)
