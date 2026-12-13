extends SceneTree
const Renderer = preload("res://reports/maps-20261212/source/battle_canvas.gd")
const DIR = "/private/tmp/map-review-20261212/events/"
const SEQUENCES = {
	202:["reserve_bridge","prison_door"],
	212:["3","5"],
	407:["dry_3"],
	502:["bridge_1","bridge_2","bridge_3"],
	533:["court_west","court_inside_east","court_east"]
}

func _initialize() -> void:
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE") != "1": quit(1); return
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var canvas = Renderer.new()
	vp.add_child(canvas)
	await process_frame
	var info = {}
	for id in SEQUENCES:
		canvas.prepare(id)
		var g = canvas.game
		var d = g.battle_data
		vp.size = Vector2i(int(d.map.width)*16+64,int(d.map.height)*16+64)
		canvas.size = Vector2(vp.size)
		canvas.battle_camera = -Vector2(32,32)
		await process_frame
		for key in SEQUENCES[id]:
			match id:
				202:g.ChapterTwo.interact(g,key)
				212:
					g.turn=int(key)
					g.SeaCaveTides.restore(g)
				407:g.ChapterFour.interact(g,key)
				502,533:g.ChapterFive.interact(g,key)
			canvas.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var name = d.code + "-" + key
			info[name] = canvas.info()
			assert(vp.get_texture().get_image().save_png(DIR+name+".png")==OK)
			print("Event ",name)
	var output=FileAccess.open(DIR+"cells.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(info))
	output.close()
	vp.queue_free()
	await process_frame
	quit()
