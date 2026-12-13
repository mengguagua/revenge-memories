extends SceneTree
const Renderer = preload("res://reports/maps-20261212/source/places_canvas.gd")
var vp: SubViewport
var out: String
var shots: Array = []

func _initialize() -> void:
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE") != "1": quit(1); return
	call_deferred("run")

func capture(ui, key: String) -> void:
	ui.preview_ready = true
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(vp.get_texture().get_image().save_png(out + key + ".png") == OK)
	ui.preview_ready = false

func check_room(hub, start: Vector2i) -> Dictionary:
	var seen = {start:true}
	var todo = [start]
	var found = {}
	while not todo.is_empty():
		var p: Vector2i = todo.pop_front()
		for dir in [Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]:
			var step: Vector2i = p + dir
			for i in range(hub.objects.size()):
				if hub.object_occupies(hub.objects[i],step): found[i]=true
			if seen.has(step) or step.y<1 or step.y>7:continue
			var margin := 0 if hub.room == "H25" else 1
			if step.x<margin or step.x>=14-margin or not hub.east_walkable(step):continue
			if hub.objects.any(func(o):return hub.object_occupies(o,step)):continue
			if hub.scenery.any(func(d):return d.get("blocking",true) and d.rect.has_point(step)):continue
			seen[step]=true
			todo.append(step)
	var unreachable=[]
	for i in range(hub.objects.size()):
		if not found.has(i):unreachable.append([hub.objects[i].name,hub.objects[i].position])
	return {"reachable":seen.size(),"exit":seen.has(Vector2i(6,7)),"inaccessible":unreachable}

func run():
	out = "/private/tmp/map-review-20261212/" + OS.get_environment("MAP_AUDIT_PHASE") + "/"
	vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.size = Vector2i(448,256)
	var batches = {1:["P00","H01","H02","H03","H04","H05","H06","H07","H08","H09"],
		2:["H21","H22","H23","H24","H25","H26","H27"],
		3:["H30","H31","H32","H33","H34","H35","H36","H37","H10"],
		4:["H41","H42","H43","H44","H45","H46","H47","H48","H49","H50","H10"],
		5:["H51","H52","H53","H54","H55","H56"]}
	for chapter in batches:
		for room in batches[chapter]:
			var ui = Renderer.new()
			vp.add_child(ui)
			var g = ui.game
			var source := "res://reports/chapter%d-environment-20261023/hubs/%s.json" % [chapter,room]
			if chapter == 1: source = "res://reports/chapter1-climate-20261022/side/hubs/" + room + ".json"
			var saved := false
			if FileAccess.file_exists(source):
				g.save_path = source
				saved = g.load_game()
			if not saved:
				g.new_game()
				g.chapter = chapter
			g.save_path = out + "working.json"
			var hub = ui.hub_controller
			hub.enter_room(room, saved, false)
			var key = room if room!="H10" else "H10-"+str(chapter)
			await capture(ui,key)
			var assessment=check_room(hub,g.hub_position)
			shots.append({"key":key,"room":room,"chapter":chapter,"title":hub.title,"hint":hub.hint,"checks":assessment,"errors":ui.layout_errors,"saved":saved})
			print(key," ",hub.title, " ", saved, " ",assessment.inaccessible," ",ui.layout_errors)
			ui.queue_free()
			await process_frame
	vp.size = Vector2i(896,1024)
	var ui = Renderer.new()
	vp.add_child(ui)
	ui.show_world=true
	ui.view="world"
	for key in ["W1","W1R","W2","W2B","W3","W4","W4T","W4V","W5","W5N","W5C"]:
		var ch := int(key[1])
		ui.game.chapter=ch
		ui.game.flags={"chapter1_complete":ch>1 or key=="W1R","F22_confirmed":ch>2 or key=="W2B","chapter4_complete":ch==5,
			"island_loop_safe":ch==5 or key in ["W4T","W4V"],"D42_done":ch==5 or key=="W4V",
			"east_network_ready":key in ["W5N","W5C"],"campaign_complete":key=="W5C"}
		if key=="W1R":
			ui.original_world=true
			await capture(ui,"W1R-original")
			ui.original_world=false
		await capture(ui,key)
		print(key, " ", ui._world_overview_texture().resource_path)
	var file = FileAccess.open(out+"rooms.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(shots,"  "))
	file.close()
	vp.queue_free()
	await process_frame
	quit()
