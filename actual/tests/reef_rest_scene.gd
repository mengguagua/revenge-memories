extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const Comic=preload("res://core/reef_rest_scene.gd")
const OUT="/private/tmp/revenge-f23-h24-integration/"
var errors=[]
var checks=[]
var ui
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append({"label":label,"passed":ok})
	if not ok:errors.append(label);push_error(label)
func canonical(value):return JSON.parse_string(JSON.stringify(value))
func fixture():
	var g=State.new();g.save_path=OUT+"comic-save.json";g.slot_directory=OUT+"comic-slots"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
	assert(g.begin_chapter_two());g.world_node=int(g.stages[203].node);assert(g.start_battle(203))
	for u in g.living("enemy"):u.hp=0
	assert(g.check_outcome()=="victory" and g.complete_battle())
	g.story_events.clear();return g
func present(g):
	ui.game=g;ui.plot_pages.clear()
	for page in Story.resolve(g,"F23-END"):ui.plot_pages.append_array(ui._paginate_plot(page))
	ui.plot_index=ui.plot_pages.find_custom(func(p):return p.get("reef_rest",false))
	ui.plot_return="battle";ui.plot_callback="";ui.plot_finished=false;ui.plot_persistent=true
	ui.instant_mode=false;ui.dialogue_reveal=10000;ui.view="plot"
	g.flags.active_plot={"pages":ui.plot_pages.duplicate(true),"index":ui.plot_index,"return":"battle","callback":""}
	ui.reef_rest_scene.reset()
func advance():ui.dialogue_reveal=10000;ui._advance_plot()
func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	var g=fixture()
	ui=load("res://scenes/main.tscn").instantiate();ui.game=g;root.add_child(ui)
	await process_frame;ui.set_process(false);ui.audio.stop_all();present(g)
	for file in Comic.PICTURES:
		var image=Image.load_from_file(ProjectSettings.globalize_path(Comic.ROOT+file))
		check(image!=null and image.get_size()==Vector2i(256,128),"native comic asset loads: "+file)
	var first=ui.plot_index
	check(first>=0 and ui.reef_rest_scene.phase()=="handoff","first authored line shows the cup handoff")
	check(ui._speaker_portrait("米蕾").is_empty(),"comic does not duplicate the character in an incompatible small portrait")
	var before_units=canonical(g.units);var before_roster=canonical(g.roster);var before_items=canonical(g.convoy)
	ui.reef_rest_scene.process(60)
	check(ui.plot_index==first and ui.reef_rest_scene.phase()=="handoff","pictures wait for confirmation rather than a timer")
	ui.dialogue_reveal=0;ui._advance_plot()
	check(ui.plot_index==first and ui.dialogue_reveal==str(ui.plot_pages[first].text).length(),"first confirmation finishes the current sentence")
	advance()
	check(ui.reef_rest_scene.phase()=="hold" and not ui.reef_rest_scene.silent(),"Eileen's reply appears with the pause picture")
	ui.reef_rest_scene.process(60)
	check(ui.reef_rest_scene.phase()=="hold","the pause picture never auto-skips while reading")
	var hold_index=ui.plot_index;advance()
	check(ui.plot_index==hold_index and ui.reef_rest_scene.phase()=="drink" and ui.reef_rest_scene.silent(),"confirmation after the reply presents the silent sip")
	check(g.save_game(),"silent comic panel saves")
	var saved=State.new();saved.save_path=g.save_path
	check(saved.load_game(),"silent comic panel loads")
	ui.game=saved;ui._resume_plot();ui.reef_rest_scene.sync()
	check(ui.plot_index==hold_index and ui.reef_rest_scene.silent(),"resume retains the exact silent panel")
	ui._advance_plot()
	check(ui.reef_rest_scene.phase()=="together" and str(ui.plot_pages[ui.plot_index].speaker)=="米蕾","one confirmation after resume returns to Mireille's next line")
	check(not saved.flags.active_plot.has("reef_rest_sip_index"),"leaving the silent panel clears its checkpoint marker")
	advance()
	check(ui.reef_rest_scene.phase()=="together" and str(ui.plot_pages[ui.plot_index].text)=="嗯。","Eileen's last reply remains on the companionship picture")
	advance()
	check(not ui.reef_rest_scene.applies() and not ui._speaker_portrait("罗恩").is_empty(),"next conversation restores the ordinary map and portrait")
	check(canonical(saved.units)==before_units and canonical(saved.roster)==before_roster and canonical(saved.convoy)==before_items,"comic and reload preserve HP, positions, equipment and rewards")
	present(g);g.flags.active_plot.reef_rest_sip_index=-1
	check(not g.save_game(),"negative comic checkpoint is rejected")
	g.flags.active_plot.reef_rest_sip_index=ui.plot_pages.size()
	check(not g.save_game(),"out-of-range comic checkpoint is rejected")
	g.flags.active_plot.erase("reef_rest_sip_index")
	for page in ui.plot_pages:page.erase("reef_rest_frame")
	g.flags.active_plot.pages=ui.plot_pages;g.flags.active_plot.reef_rest_time=2.7
	check(g.save_game(),"old animation checkpoint remains loadable")
	var legacy=State.new();legacy.save_path=g.save_path
	check(legacy.load_game(),"previous timed-animation checkpoint actually loads after the comic update")
	check(ui.reef_rest_scene.phase()=="handoff","legacy text-only tags infer the proper first picture")
	g=fixture();g.find_unit("mireille").hp=0;g.roster.mireille.hp=0
	var ending=Story.resolve(g,"F23-END")
	check(not ending.any(func(p):return p.get("reef_rest",false) or p.speaker=="米蕾"),"absent Mireille skips the private comic")
	check(not ending.any(func(p):return p.speaker=="渔村长者"),"the elder's treasure cue belongs to H24 arrival, not the battle ending")
	var report={"checks":checks,"errors":errors,"passed":errors.is_empty()}
	var f=FileAccess.open(OUT+"comic-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
	print("REEF_REST_COMIC checks=",checks.size()," errors=",errors)
	ui.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)
