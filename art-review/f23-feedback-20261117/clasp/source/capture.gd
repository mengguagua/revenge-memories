extends "../../source/capture.gd"
const CLASP_OUT="/private/tmp/reef-clasp-20261117/"
func shot(name:String):
	if phone!=null:phone._sync_controls();phone.queue_redraw()
	ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
	var img=screen.get_texture().get_image();img.save_png(CLASP_OUT+name+".png")
	var issues=ui.layout_errors.duplicate()
	if phone!=null:issues.append_array(phone.layout_errors)
	if not issues.is_empty():errors.append({"file":name,"issues":issues})
	var u=ui.game.find_unit("F23_e4");var art=ui._map_unit_sprite(u)
	jobs.append({"file":name,"size":[img.get_width(),img.get_height()],"issues":issues,"unit":{"id":u.id,"level":u.level,"hp":u.hp,"max_hp":u.max_hp,"position":u.position},"map_frame":ui._native_map_pose(art),"map_source":art.path,"tile_origin":art.tile_origin,"anchor":art.anchor})
func run():
	DirAccess.make_dir_recursive_absolute(CLASP_OUT)
	for p in ["pc","mobile"]:
		profile=p;await setup();state(false);var u=ui.game.find_unit("F23_e4")
		ui.game.cursor=State.pos(u);ui._focus_battle(ui.game.cursor,true);ui.elapsed=0
		ui.ui_mode="whole_capture"
		await shot(profile+"-map")
		ui.ui_mode="status";ui.status_id=u.id
		await shot(profile+"-status")
		ui.ui_mode="whole_capture";u.acted=true
		await shot(profile+"-spent")
		u.acted=false;ui.moving_id=u.id;ui.moving_position=Vector2(State.pos(u))*16;ui.moving_direction=Vector2i.DOWN;ui.moving_frame=0
		await shot(profile+"-walk")
		screen.queue_free();await process_frame
	var f=FileAccess.open(CLASP_OUT+"visual.json",FileAccess.WRITE);f.store_string(JSON.stringify({"frames":jobs,"errors":errors,"background_guard":true,"scope":"Native PC/mobile F23 original (13,10) placement; ready, spent, moving and status screen. Isolated review state."},"  "));f.close();print("CLASP_VISUAL frames=",jobs.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
