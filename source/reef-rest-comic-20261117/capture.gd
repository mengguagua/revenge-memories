extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const Battle=preload("res://core/late_battle_dialogue.gd")
const OUT="/private/tmp/revenge-f23-h24-integration/"
var viewport
var ui
var jobs=[]
var errors=[]
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
	call_deferred("run")
func state():
	var g=State.new();g.slot_directory=OUT+"slots";g.save_path=OUT+"capture-save.json"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
	assert(g.begin_chapter_two());g.world_node=int(g.stages[203].node);assert(g.start_battle(203))
	for u in g.living("enemy"):u.hp=0
	Story.recognize(g,"roan")
	assert(g.check_outcome()=="victory" and g.complete_battle())
	g.story_events.clear()
	return g
func snap(label):
	ui.queue_redraw()
	for i in range(3):await process_frame
	await RenderingServer.frame_post_draw
	assert(viewport.get_texture().get_image().save_png(OUT+label+".png")==OK)
	jobs.append({"name":label,"scene":ui.reef_rest_scene.audit.duplicate(true),"layout_errors":ui.layout_errors.duplicate()})
	if not ui.layout_errors.is_empty():errors.append(label)
func show_rest():
	var pages=Battle.resolve(ui.game,[],"F23-END")
	ui.plot_pages.clear()
	for page in pages:ui.plot_pages.append_array(ui._paginate_plot(page))
	ui.plot_index=ui.plot_pages.find_custom(func(p):return p.get("reef_rest",false))
	assert(ui.plot_index>=0)
	ui.view="plot";ui.plot_return="battle";ui.plot_callback="";ui.plot_finished=false
	ui.plot_persistent=true;ui.dialogue_reveal=10000;ui.instant_mode=false;ui.busy=true
	ui.game.flags.active_plot={"pages":ui.plot_pages,"index":ui.plot_index,"return":"battle","callback":"","memory_context":{}}
func run():
	for width in [426,320]:
		viewport=SubViewport.new();viewport.size=Vector2i(width*3,240*3)
		viewport.size_2d_override=Vector2i(width,240);viewport.size_2d_override_stretch=true
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
		ui=load("res://scenes/main.tscn").instantiate();ui.game.slot_directory=OUT+"slots"
		viewport.add_child(ui);await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.audio.stop_all()
		ui.game=state();show_rest()
		for n in range(4):
			ui.dialogue_reveal=10000
			await snap("comic-%d-%02d"%[width,n+1])
			ui.dialogue_reveal=10000;ui._advance_plot()
		assert(ui.reef_rest_scene.phase()=="together")
		ui.dialogue_reveal=10000
		await snap("comic-%d-05"%width)
		ui.queue_free();viewport.queue_free();await process_frame
	var f=FileAccess.open(OUT+"comic-capture.json",FileAccess.WRITE);f.store_string(JSON.stringify({"jobs":jobs,"errors":errors},"  "));f.close()
	print("REEF_COMIC_CAPTURE ",jobs.size()," errors=",errors)
	quit(0 if errors.is_empty() else 1)
