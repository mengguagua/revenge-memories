extends SceneTree

const State = preload("res://core/game_state.gd")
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

func verify_spring() -> void:
	setup_h25()
	var member: Dictionary = game.roster.eileen
	var before: int = game.Items.magic_defence(member)
	var servings: int = game.treatment_remaining()
	ui.hub_controller.action("resistance_spring")
	select("hub:east_spring_eileen")
	check(game.Items.magic_defence(member) == before + 1, "the resistance spring adds one personal magic defence")
	check(game.treatment_remaining() == servings and game.flags.get("lighthouse_spring_used", false), "attribute spring and treatment servings are independent")

func capture_badges() -> void:
	setup_h25()
	ui._clear_menu()
	ui.notice_time=0.0
	await shot("small-map")
	ui._open_system_menu()
	await shot("small-map-menu")
	check(not ui.presentation_audit.has("training_badge"),"hub menu never displays a training badge")
	select("new:camp")
	await shot("small-map-camp")
	check(not ui.presentation_audit.has("training_badge") and ui.menu_actions.has("training:open"),"hub keeps training accessible without a badge")
	ui._clear_menu()
	ui.view="world"
	game.mode="world"
	await shot("world-map")
	ui._open_system_menu()
	await shot("world-map-menu")
	check(ui.story_memories.audit.training_badge.has_area(),"available exercises mark the preparation button in world settings")
	ui.story_memories.selected=0
	ui._accept()
	await shot("world-map-camp")
	check(ui.presentation_audit.has("training_badge"),"available exercises mark the training button in the world menu")
	game.flags.training_counts={"2:celica":2}
	ui._clear_menu()
	ui._open_system_menu()
	await shot("world-map-exhausted")
	check(not ui.story_memories.audit.training_badge.has_area(),"exhausted exercises clear the world settings badge")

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
		for layer in scene.spec.layers.values():
			check(ResourceLoader.exists(scene.EFFECTS+str(layer.path)), "load effect layer "+str(layer.path))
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
		results.promotions.append({"key":key,"source":source,"destination":dest,"name":scene.after.name_zh,"motif":scene.spec.motif})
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
	await verify_spring()
	await capture_badges()
	if OS.get_environment("RM_FIXES_NO_MOVIES")!="1":await record_promotions()
	results.errors=errors
	var file=FileAccess.open(out+"/checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(results,"\t"))
	file.close()
	print("PLAYTEST_CAPTURE ",errors.size()," errors / ",results.checks.size()," checks")
	screen.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
