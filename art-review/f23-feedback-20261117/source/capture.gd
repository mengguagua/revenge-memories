extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const Faces=preload("res://core/portrait_library.gd")
const L=preload("res://core/late_dialogue.gd")
const DEST="/private/tmp/f23-feedback-20261117/"
const SOURCE="res://../art-review/f23-feedback-20261117/source/"
class ReviewState extends "res://core/game_state.gd":
	func save_game()->bool:return true
var ui
var phone
var screen
var profile="pc"
var jobs=[]
var errors=[]
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
	Engine.max_fps=60;create_timer(90).timeout.connect(func():quit(3));call_deferred("run")
func setup():
	screen=SubViewport.new();screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen);phone=null
	if profile=="mobile":
		screen.size=Vector2i(2556,1179);phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(177,0,2202,1116);phone.journal_directory_override=DEST+"slots";screen.add_child(phone);await process_frame
		phone.set_process(false);phone.game_ui.queue_free();await process_frame
	else:
		screen.size=Vector2i(1704,960);screen.size_2d_override=Vector2i(426,240);screen.size_2d_override_stretch=true
	ui=load("res://core/main.gd").new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.set_meta("phone",profile=="mobile");ui.game.slot_directory=DEST+"slots";ui.game.save_path=DEST+"unused.json"
	if phone!=null:phone.game_ui=ui;phone.game_view.add_child(ui);phone._layout()
	else:screen.add_child(ui)
	await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true;ui.audio.stop_all()
func state(before:bool):
	var g=ReviewState.new();g.save_path=DEST+"unused.json";g.slot_directory=DEST+"slots";g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true;g.begin_chapter_two();g.world_node=int(g.stages[203].node);g.start_battle(203);g.story_events.clear()
	var face=Faces.unit(g,g.find_unit("F23_e9"));ui.textures.erase(face.path)
	if before:
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SOURCE+"before-F23.json"));g.battle_data=data
		for u in g.units:
			var prior=data.enemies.filter(func(e):return e.id==u.id)
			if not prior.is_empty():u.merge(prior[0].duplicate(true),true)
		g.units.append(data.npc_units.filter(func(u):return u.id=="fishers")[0].duplicate(true))
		ui.textures[face.path]=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(SOURCE+"before-class-17-portrait.png")))
	ui.game=g;ui.view="battle";ui.ui_mode="inspect";ui._clear_menu();ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui.held_direction=Vector2i.ZERO;ui.status_id=""
	g.cursor=Vector2i(8,21);ui._focus_battle(g.cursor,true)
func snap(name:String):
	if phone!=null:phone._sync_controls();phone.queue_redraw()
	ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
	var img=screen.get_texture().get_image();img.save_png(DEST+name+".png")
	var issues=ui.layout_errors.duplicate()
	if phone!=null:issues.append_array(phone.layout_errors)
	if not issues.is_empty():errors.append({"file":name,"issues":issues})
	jobs.append({"file":name,"size":[img.get_width(),img.get_height()],"issues":issues})
func dialogue(before:bool,talk:bool):
	var lines=[]
	if before:
		var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SOURCE+"before-dialogue_ch2_tail.json"))
		lines=d.sections.F23["首次靠近持弓的渔民 · 对话" if talk else "开场与入场说明"][0].lines
	else:lines=Story.rows("F23","首次靠近" if talk else "开场")
	ui.plot_pages=L.pages(ui.game,L.narrative(lines));ui.plot_index=0 if talk else 1;ui.plot_return="battle";ui.plot_callback="";ui.plot_persistent=false;ui.view="plot";ui._reflow_plot();ui.dialogue_reveal=10000
func capture_set(before:bool):
	state(before);var prefix=profile+("-before" if before else "-after")
	await snap(prefix+"-camp")
	dialogue(before,false);await snap(prefix+"-opening")
	ui.view="battle";dialogue(before,true);await snap(prefix+"-talk")
	ui.view="battle";ui.ui_mode="status"
	for id in ["F23_e9","F23_boss","F23_e1"]:
		ui.status_id=id;ui.game.cursor=State.pos(ui.game.find_unit(id));ui._focus_battle(ui.game.cursor,true)
		await snap(prefix+"-"+id)
func run():
	DirAccess.make_dir_recursive_absolute(DEST)
	for p in ["pc","mobile"]:
		profile=p;await setup();await capture_set(true);await capture_set(false);screen.queue_free();await process_frame
	var report={"frames":jobs,"errors":errors,"guarded_background":true,"before":"Same runtime UI with saved pre-change stage data, dialogue and portrait; no player save modified."}
	var f=FileAccess.open(DEST+"visual.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("F23_VISUAL frames=",jobs.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
