extends "../../source/capture.gd"
const REVIEW_OUT="/private/tmp/f23-roan-support-20261117/"
func shot(name:String):
	if phone!=null:phone._sync_controls();phone.queue_redraw()
	ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
	var img=screen.get_texture().get_image();img.save_png(REVIEW_OUT+name+".png")
	var issues=ui.layout_errors.duplicate()
	if phone!=null:issues.append_array(phone.layout_errors)
	if not issues.is_empty():errors.append({"file":name,"issues":issues})
	var roan=ui.game.find_unit("roan")
	jobs.append({"file":name,"size":[img.get_width(),img.get_height()],"issues":issues,"turn":ui.game.turn,"roan":{"position":roan.position,"hp":roan.hp,"max_hp":roan.max_hp},"portrait":ui.plot_layout_audit.get("portrait_key","") if ui.view=="plot" else "","combat_weapon":ui.game.Rules.weapon_name(ui.game.find_unit("F23_e1")) if ui.view=="combat" else ""})
func ready_map():
	ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.phase_time=0;ui.notice_time=0;ui._clear_menu();var u=ui.game.find_unit("roan");ui.game.cursor=State.pos(u);ui._focus_battle(ui.game.cursor,true)
func support():
	state(false);var g=ui.game;var roan=g.find_unit("roan")
	var pages=Story.resolve(g,"F23-BEGIN");var at=-1
	for i in range(pages.size()):
		if pages[i].speaker=="持弓的人":at=i;break
	if at<0:errors.append("missing actual Roan alias page");return
	ui.plot_pages=pages;ui.plot_index=at;ui.plot_return="battle";ui.plot_persistent=false;ui.view="plot";ui._reflow_plot();ui.dialogue_reveal=10000
	await shot(profile+"-portrait")
	Story.recognize(g,"roan");ready_map();await ui._run_ai_unit(roan);ready_map();await shot(profile+"-turn1")
	g.turn=2;roan.acted=false;await ui._run_ai_unit(roan);ready_map();await shot(profile+"-turn2")
	g.turn=3;roan.acted=false;roan.hp=11;ready_map();await shot(profile+"-retreat-before")
	await ui._run_ai_unit(roan);ready_map();await shot(profile+"-retreat-after")
func claws():
	state(false);var enemy=ui.game.find_unit("F23_e1");var player=ui.game.find_unit("eileen")
	for d in ui.game.DIRECTIONS:
		var cell=State.pos(enemy)+d
		if ui.game.in_bounds(cell) and ui.game.unit_at(cell).is_empty() and ui.game.movement_cost(player,cell)<255:player.position=[cell.x,cell.y];break
	ui.instant_mode=false;ui.animation_speed=.8;ui.call_deferred("_play_combat",str(player.id),str(enemy.id))
	var deadline=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if ui.view=="combat" and str(ui.battle_animation.active_event.get("attacker",""))==enemy.id and ui.battle_animation.active_tick>=8:
			await shot(profile+"-claw")
			# Let the ordinary exchange finish before releasing this viewport.
			while ui.view=="combat" and Time.get_ticks_msec()<deadline:await process_frame
			return
	errors.append("actual revenant counter animation did not run")
func run():
	DirAccess.make_dir_recursive_absolute(REVIEW_OUT)
	for p in ["pc","mobile"]:
		profile=p;await setup();await support();await claws();screen.queue_free();await process_frame
	var f=FileAccess.open(REVIEW_OUT+"visual.json",FileAccess.WRITE);f.store_string(JSON.stringify({"frames":jobs,"errors":errors,"background_guard":true,"scope":"Actual PC/mobile dialogue portrait, original unarmed counter animation and normal AI-unit executor. Turn and wound fixtures are controlled review states, not a natural battle playthrough."},"  "));f.close();print("ROAN_VISUAL frames=",jobs.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
