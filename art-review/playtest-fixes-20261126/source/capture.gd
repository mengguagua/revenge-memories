extends SceneTree

const State = preload("res://core/game_state.gd")
const Rules = preload("res://core/combat_rules.gd")
const Status = preload("res://core/equipment_comparison.gd")
const FPS = 20
const MOVIE_FRAMES = 71
const ROUTES = [
	["1", "otto", 14], ["2", "otto", 6], ["4", "lance", 1],
	["5", "shia", 3], ["6", "otto", 14], ["7", "lance", 4],
	["8", "otto", 14], ["9", "carlo", 8], ["10", "carlo", 9],
	["11", "lisa", 16], ["12", "otto", 14], ["13", "roan", 12],
	["15", "otto", 14], ["17", "fula", 18], ["19", "hervi", 15],
	["20", "roan", 13], ["22", "lord", 2],
	["dawn_warrior", "hunapu", 21], ["light_guide", "eileen", 11],
]
var out = OS.get_environment("RM_FIXES_CAPTURE")
var phone
var ui
var screen: SubViewport
var game
var errors: Array = []
var results: Dictionary = {"shots":[],"promotions":[],"checks":[]}

func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE") != "1" or out.is_empty():
		quit(2);return
	create_timer(290).timeout.connect(func():quit(3))
	call_deferred("run")

func check(value: bool, description: String):
	results.checks.append({"pass":value,"check":description})
	if not value:
		errors.append(description)
		push_error(description)

func frame() -> void:
	ui.queue_redraw()
	phone._sync_controls()
	phone.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func shot(name: String) -> void:
	await frame()
	check(ui.layout_errors.is_empty() and phone.layout_errors.is_empty(),name+" layout "+str(ui.layout_errors)+str(phone.layout_errors))
	screen.get_texture().get_image().save_png(out+"/"+name+".png")
	results.shots.append(name)

func select(action: String) -> void:
	var index: int = ui.menu_actions.find(action)
	check(index >= 0,"menu action "+action)
	if index < 0:return
	ui._move_menu_selection(index-ui.menu_selected)
	ui._accept()

func chapter_two() -> void:
	game.new_game()
	game.cleared_stages.append(105)
	game.flags.chapter1_complete = true
	check(game.begin_chapter_two(),"enter second chapter")

func add_member(id: String) -> void:
	if id not in game.party:
		game.roster[id]=game._initial_character(id)
		game.roster[id].route=game.route
		game.party.append(id)
		game.parties[game.route]=game.party.duplicate()

func setup_h25() -> void:
	chapter_two()
	game.cleared_stages.append(204)
	game.flags.islanders_settled = true
	game.flags.east_recruit_ready.shia = true
	add_member("lord");add_member("roan")
	game.Traits.choose(game.roster.lord,"2","hold")
	game.world_node = 21
	game.route_positions.celica = 21
	ui.hub_controller.enter_room("H25",false,false)
	ui.notice_time = 0.0

func capture_hub() -> void:
	setup_h25()
	ui.hub_controller._step_to(Vector2i(5,5))
	ui.hub_controller.facing = Vector2i.DOWN
	await shot("04-springs")
	ui._direction(Vector2i.LEFT)
	check(game.hub_position == Vector2i(4,5),"walk left from the treatment spring")
	await shot("05-walk-left")
	ui._direction(Vector2i.DOWN)
	ui.hub_controller.facing=Vector2i.LEFT
	await shot("04-resistance-spring")
	ui.hub_controller._step_to(Vector2i(3,5))
	ui.hub_controller.facing = Vector2i.UP
	ui._accept()
	check(ui.menu_items == ["职业进阶","离开"],"training platform opens two actionable choices")
	await shot("10-training-platform")
	select("hub:east_promotions")
	ui.field_notes.selected=3
	await shot("08-portraits")
	check(ui.field_notes.progression.art.icon_audit.size() == 3,"3 visible promotion portraits")
	var f = ui.field_notes
	game.roster.carlo.level = 7
	f.selected = f.entries.find(f.entries.filter(func(e):return e.id=="carlo" and e.target==9)[0])
	ui._accept()
	await shot("06-swordsman")
	ui._cancel()
	ui._cancel()
	ui.hub_controller._step_to(Vector2i(5,2))
	ui.hub_controller.facing = Vector2i.RIGHT
	ui._accept()
	ui.dialogue_reveal = 999.0
	await shot("09-lighthouse-knight")
	check(ui.plot_layout_audit.get("portrait_key") == "lighthouse_knight","dialogue uses the matching lighthouse knight portrait")
	while ui.view=="plot":
		ui.dialogue_reveal = 999.0
		ui._advance_plot()
	await process_frame
	ui.hub_controller.open_system_menu()
	select("new:camp")
	await shot("11-training-available")
	check(ui.presentation_audit.has("training_badge"),"badge visible with exercises available")
	game.flags.training_counts={"2:celica":2}
	ui._open_camp_menu()
	await shot("11-training-exhausted")
	check(not ui.presentation_audit.has("training_badge"),"badge absent at zero exercises")
	ui._clear_menu()
	game.convoy.celica.append(16)
	ui.equipment_screen.open(game.convoy.celica.find(16))
	ui.equipment_screen.selected = ui.equipment_screen.members.find("eileen")
	ui._accept()
	ui.equipment_screen.toggle_details()
	await shot("01-holy-sword")
	check(Status.description({"id":"eileen","item_id":16,"class_id":11,"side":"player"}).contains("恢复3生命"),"equipment description shows 3 HP")

func capture_battle() -> void:
	chapter_two()
	add_member("lord");add_member("roan")
	game.world_node = int(game.stages[204].node)
	game.route_positions.celica = game.world_node
	check(game.start_battle(204),"start real F24")
	game.story_events.clear()
	ui.view = "battle"
	ui.ui_mode = "inspect"
	ui.notice_time=0
	var eileen: Dictionary = game.find_unit("eileen")
	eileen.item_id = 16
	eileen.max_hp = 30
	eileen.hp = 11
	game.next_phase()
	check(int(eileen.hp) == 11,"holy sword does not heal on enemy phase")
	game.next_phase()
	check(int(eileen.hp) == 14,"holy sword heals 3 at player phase start")
	eileen.hp = 29
	game.next_phase()
	game.next_phase()
	check(int(eileen.hp) == 30,"holy sword respects HP cap")
	var lord: Dictionary = game.find_unit("lord")
	game.Traits.choose(lord,"2","hold")
	game.mark_wait("lord")
	check(game.Traits.hold_bonus(lord) == 2,"hold activates after a stationary wait")
	ui.ui_mode="status"
	ui.status_id="lord"
	await shot("02-hold-defence")
	check(ui.presentation_audit.get("status_hold_bonus") == 2,"active bonus drawn separately")
	var boss: Dictionary = game.find_unit("F24_boss")
	var roan: Dictionary = game.find_unit("roan")
	var p: Vector2i = game.pos(boss)
	roan.position = [p.x-2,p.y]
	var javelins: Array = []
	for seed in range(256):
		game.rng_state=seed
		ui.combat = game.plan_combat("roan","F24_boss")
		if ui.combat.is_empty():continue
		javelins=ui.combat.events.filter(func(e):return str(e.attacker)=="F24_boss" and int(e.weapon_index)==4 and e.hit)
		if not javelins.is_empty():break
	check(not javelins.is_empty(),"the F24 boss plans a successful ranged javelin counter")
	if javelins.is_empty():return
	var event: Dictionary = javelins[0]
	ui.view="combat"
	ui.ui_mode="inspect"
	ui.combat_hp={"F24_boss":int(boss.hp),"roan":int(roan.hp)}
	ui.combat_poses.clear();ui.combat_offsets.clear();ui.combat_fades.clear()
	ui.battle_animation.reset()
	ui.battle_animation.active_event=event
	var chosen: Dictionary=ui.battle_animation.selection(event)
	check(str(chosen.get("key","")).contains("enemy_javelin"),"reviewed heavy throw selected")
	var contact := int(chosen.variant.contact_tick)
	for moment in [["windup",12],["release",21],["flight",32],["approach",contact-1],["recovery",contact+6]]:
		ui.battle_animation.show_frame(event,int(moment[1]))
		await shot("03-javelin-"+str(moment[0]))
	var start: Vector2 = ui.battle_animation.origin(boss,ui.combat)
	var target: Vector2 = ui.battle_animation.origin(roan,ui.combat)
	var release: Array=chosen.variant.frames[21].effects[0].position
	var end: Array=chosen.variant.frames[contact-1].effects[0].position
	check(absf(release[0] - start.x - 19) <= 1 and absf(end[0]+25-target.x)<=1,"projectile advances from the boss's throwing hand to the actual target")
	check(chosen.variant.frames[contact].effects.is_empty() and int(chosen.variant.frames[contact+6].frame)==16,"one projectile runs through contact then the boss returns to idle")
	ui.battle_animation.reset()
	await ui.battle_animation.play(event)
	check(ui.battle_animation.contact_calls==1 and int(roan.hp)==int(event.hp_after),"real javelin applies planned damage once")
	await shot("03-javelin-hit")
	ui.battle_animation.reset()
	ui.busy=false
	ui.view="hub"

func _promote(row: Array) -> bool:
	var east: bool = row[1] in ["shia","carlo","lisa","roan","lord","eileen"]
	if actor_story(row):
		game.save_path="res://reports/chapter3/play/round1final-chapter-end.json"
		check(game.load_game(),"load chapter three completion as story fixture")
		game.save_path=out+"/fixture.json"
		check(game.begin_chapter_four(),"enter fourth chapter for story promotion")
		if east:check(game.switch_route(),"switch to Eileen for story promotion")
		ui.hub_controller.enter_room("H48" if east else "H43",false,false)
	elif east:setup_h25()
	else:
		game.new_game()
		ui.hub_controller.enter_room("H04",false,false)
	add_member(str(row[1]))
	var actor: Dictionary = game._initial_character(str(row[1]))
	actor.class_id = int(row[2])
	actor.class = game.catalog.classes[str(row[2])].key
	actor.level = 20
	actor.route = game.route
	game.roster[row[1]] = actor
	ui.view = "hub"
	if str(row[0]) in ["dawn_warrior","light_guide"]:
		game.flags.erase("chapter4_promoted_"+str(row[1]))
		game.flags.obs_steps_ready=true
		ui.hub_controller.action("fourth_island_verify" if east else "fourth_tower_shutdown")
		var pages := 0
		while ui.view=="plot" and pages<32:
			ui.dialogue_reveal=999.0
			ui._advance_plot()
			pages+=1
		check(pages>0,"story promotion follows normal story pages")
		await process_frame
	else:
		var f = ui.field_notes
		f.open_promotions()
		for n in range(f.entries.size()):
			if f.entries[n].id == row[1] and f.entries[n].target == int(row[0]):
				f.selected=n
				break
		ui._accept()
		if f.mode!="preview" or not f.record.get("valid",false):return false
		ui._accept()
		if f.mode=="traits":
			ui._accept()
		ui._direction(Vector2i.LEFT)
		ui._accept()
		if ui.view!="promotion":print("PROMOTION_NOT_STARTED ",row," ",f.mode," ",f.message)
	return ui.view=="promotion"

func record_promotions() -> void:
	for row in ROUTES:
		var key := str(row[0])
		var calls: Array = []
		var listener := func(cue):calls.append(cue)
		ui.audio.jingle_started.connect(listener)
		var started := await _promote(row)
		ui.audio.jingle_started.disconnect(listener)
		check(started,"real commit starts promotion "+key)
		if not started:continue
		var scene = ui.promotion_ceremony
		check(calls == ["rm_promotion_"+key],"dedicated audio starts for "+key)
		var dest: String = scene.profession(scene.after)
		var source: String = scene.profession(scene.before)
		var output: String = out+"/movies/"+key
		DirAccess.make_dir_recursive_absolute(output)
		for i in range(MOVIE_FRAMES):
			scene.elapsed = i / float(FPS)
			await frame()
			if not ui.layout_errors.is_empty() or not phone.layout_errors.is_empty():
				check(false,"promotion "+key+" layout frame "+str(i)+" "+str(ui.layout_errors)+str(phone.layout_errors))
			if OS.get_environment("RM_FIXES_STILLS_ONLY")!="1" or i in [0,27,63]:
				screen.get_texture().get_image().save_png(output+"/%03d.png"%i)
		scene.process(.1)
		check(ui.view == ("hub" if actor_story(row) else "field_notes"),"promotion "+key+" returns to the originating view")
		results.promotions.append({"key":key,"source":source,"destination":dest,"name":scene.after.name_zh})
		print("CAPTURED promotion ", key, " ", dest)

func actor_story(row: Array) -> bool:
	return str(row[0]) in ["dawn_warrior","light_guide"]

func run():
	screen=SubViewport.new()
	screen.size=Vector2i(1278,590)
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	phone=load("res://scenes/phone.tscn").instantiate()
	phone.safe_area_override=Rect2(88,0,1102,558)
	phone.journal_directory_override=out+"/slots"
	screen.add_child(phone)
	await process_frame
	ui=phone.game_ui
	ui.set_process(false);ui.set_physics_process(false)
	ui.instant_mode=true
	game=ui.game
	game.save_path=out+"/fixture.json"
	await capture_hub()
	await capture_battle()
	if OS.get_environment("RM_FIXES_NO_MOVIES")!="1":await record_promotions()
	results.errors=errors
	var file=FileAccess.open(out+"/checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(results,"\t"))
	file.close()
	print("PLAYTEST_CAPTURE ",errors.size()," errors / ",results.checks.size()," checks")
	screen.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
