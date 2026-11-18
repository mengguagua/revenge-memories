extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const OUT="/private/tmp/reef-chest-20261117/"
var viewport
var ui
var shots=[]
var errors=[]
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
	call_deferred("run")
func fixture():
	var g=State.new();g.save_path=OUT+"capture.json";g.slot_directory=OUT+"capture-slots"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
	assert(g.begin_chapter_two());g.world_node=int(g.stages[203].node);assert(g.start_battle(203))
	for enemy in g.living("enemy"):enemy.hp=0
	Story.recognize(g,"roan")
	assert(g.check_outcome()=="victory" and g.complete_battle());g.story_events.clear()
	g.flags.ch2_reef_welcome=true
	return g
func snap(label:String,record:bool=true):
	ui.queue_redraw()
	for i in range(2):await process_frame
	await RenderingServer.frame_post_draw
	assert(viewport.get_texture().get_image().save_png(OUT+label+".png")==OK)
	if record:
		shots.append({"name":label,"layout_errors":ui.layout_errors.duplicate(),"treasure":ui.hub_controller.treasure.audit.duplicate(true)})
		if not ui.layout_errors.is_empty():errors.append(label)
func run():
	for width in [320,426]:
		viewport=SubViewport.new();viewport.size=Vector2i(width*3,720)
		viewport.size_2d_override=Vector2i(width,240);viewport.size_2d_override_stretch=true
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
		ui=load("res://scenes/main.tscn").instantiate();ui.game.slot_directory=OUT+"capture-slots";viewport.add_child(ui)
		await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.game=fixture()
		ui.hub_controller.enter_room("H24",false,false);await process_frame
		ui.audio.stop_all();ui.game.hub_position=Vector2i(8,4);ui.hub_controller.facing=Vector2i.UP;ui.instant_mode=false;ui.busy=false
		await snap("%d-h24-closed"%width)
		ui.hub_controller.action("holy_sword")
		await snap("%d-h24-opening"%width)
		ui.hub_controller.treasure.process(.3);await snap("%d-h24-sparkles"%width)
		ui.hub_controller.treasure.process(1.7);await snap("%d-h24-open"%width)
		if width==320:
			# Capture the same live draw path at20fps, synchronized to the2s cue.
			var box=ui.hub_controller.objects.filter(func(o):return o.action=="holy_sword")[0]
			ui.hub_controller.treasure.start(box)
			for frame in range(41):
				if frame>0:ui.hub_controller.treasure.process(.05)
				ui.notice_time=maxf(0.0,4.0-frame*.05)
				await snap("frame-%03d"%frame,false)
		ui.hub_controller.enter_room("H26",false,false);await process_frame
		ui.game.hub_position=Vector2i(3,5);ui.hub_controller.facing=Vector2i.UP
		await snap("%d-h26-closed"%width)
		ui.hub_controller.action("holy_bow");ui.hub_controller.treasure.process(.25)
		await snap("%d-h26-opening"%width)
		ui.hub_controller.treasure.process(1.75);await snap("%d-h26-open"%width)
		ui.queue_free();viewport.queue_free();await process_frame
	var f=FileAccess.open(OUT+"render-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"shots":shots,"errors":errors},"  "));f.close()
	print("TREASURE_RENDER ",shots.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
