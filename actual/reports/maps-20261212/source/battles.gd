extends SceneTree
const Renderer = preload("res://reports/maps-20261212/source/battle_canvas.gd")
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE") != "1": quit(1); return
	call_deferred("run")

func run():
	var out = "/private/tmp/map-review-20261212/" + OS.get_environment("MAP_AUDIT_PHASE") + "/"
	var vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var canvas = Renderer.new()
	vp.add_child(canvas)
	await process_frame
	var records = []
	var drills = OS.get_environment("MAP_AUDIT_PHASE") == "drills"
	if drills:
		for region in canvas.game.Training.config().regions:
			var base_id = int(region.base)
			var source = "/private/tmp/map-review-20261212/snapshot/stages/" + canvas.game.stages[base_id].code + ".json"
			canvas.game.stages[base_id] = JSON.parse_string(FileAccess.get_file_as_string(source))
		canvas.game.Training.register(canvas.game)
	var ids = canvas.game.stages.keys()
	ids.sort()
	for id in ids:
		if drills and not canvas.game.Training.is_stage(canvas.game,int(id)):continue
		canvas.prepare(int(id))
		if canvas.game.Training.is_stage(canvas.game,int(id)):
			canvas.game.flags.training_active = {}
			canvas.game.flags.quest = canvas.game.Training._quest()
		var d = canvas.game.battle_data
		vp.size = Vector2i(int(d.map.width)*16+64, int(d.map.height)*16+64)
		canvas.size = Vector2(vp.size)
		canvas.battle_camera = -Vector2(32,32)
		await process_frame
		canvas.queue_redraw()
		await RenderingServer.frame_post_draw
		var png = vp.get_texture().get_image()
		assert(png.save_png(out+str(d.code)+".png")==OK)
		records.append(canvas.info())
		print("MAP ", d.code, " ", vp.size)
	var f = FileAccess.open(out+"cells.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(records))
	f.close()
	vp.queue_free()
	await process_frame
	quit()
