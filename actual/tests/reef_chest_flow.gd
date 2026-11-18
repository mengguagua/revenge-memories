extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const OUT="/private/tmp/reef-chest-20261117/"
var ui
var checks=[]
var errors=[]
var jingles=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append({"label":label,"passed":ok})
	if not ok:errors.append(label);push_error(label)
func fixture():
	var g=State.new();g.save_path=OUT+"flow.json";g.slot_directory=OUT+"slots"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
	assert(g.begin_chapter_two());g.world_node=int(g.stages[203].node);assert(g.start_battle(203))
	for enemy in g.living("enemy"):enemy.hp=0
	assert(g.check_outcome()=="victory" and g.complete_battle());g.story_events.clear()
	return g
func count_item(g,id:int)->int:
	var total=0
	for actor in g.roster.values():
		if int(actor.get("item_id",0))==id:total+=1
	for bag in g.convoy.values():
		for item in bag:
			if int(item)==id:total+=1
	return total
func finish_dialogue():
	for n in range(30):
		if ui.view!="plot":return
		ui.dialogue_reveal=10000;ui._advance_plot();await process_frame
	check(false,"dialogue returns control")
func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	var g=fixture();var ending=Story.resolve(g,"F23-END")
	var history=ending.find_custom(func(p):return p.text=="艾琳诉说了一路的经历……")
	var comic=ending.find_custom(func(p):return p.get("reef_rest",false))
	check(history>=0 and comic>history,"Roan hears the journey before the comic starts")
	check(not ending.any(func(p):return p.speaker=="渔村长者"),"victory no longer delivers the H24 welcome")
	ui=load("res://scenes/main.tscn").instantiate();ui.game=g;root.add_child(ui)
	await process_frame;ui.set_process(false);ui.audio.stop_all();ui.instant_mode=true;ui.busy=false
	ui.audio.jingle_started.connect(func(key):jingles.append(key))
	ui.hub_controller.enter_room("H24",false,false);await process_frame
	check(ui.view=="plot" and ui.plot_pages[0].speaker=="渔村长者","first H24 entry automatically starts the elder's sentence")
	check(not g.flags.get("ch2_reef_welcome",false) and not g.flags.get("F23_holy_sword_taken",false),"starting the welcome neither marks it read nor awards the sword")
	check(g.save_game(),"unfinished welcome saves")
	var loaded=State.new();loaded.save_path=g.save_path
	check(loaded.load_game() and loaded.flags.active_plot.callback=="ch2:reef_welcome","welcome completion callback survives reload")
	ui.game=loaded;g=loaded;ui.hub_controller.enter_room("H24",true,false);ui._resume_plot()
	await finish_dialogue();await process_frame
	check(g.flags.get("ch2_reef_welcome",false) and not g.flags.has("active_plot"),"finishing the resumed sentence marks the welcome once")
	ui.hub_controller.enter_room("H24",false,false);await process_frame
	check(ui.view=="hub","second H24 entry does not repeat the welcome")
	var chest=ui.hub_controller.objects.filter(func(o):return o.action=="holy_sword")[0]
	check(not ui.hub_controller.treasure.opened(chest),"unclaimed sword chest is closed")
	var count=count_item(g,16);ui.instant_mode=false;ui.busy=false
	ui.hub_controller.action("holy_sword")
	check(g.flags.get("F23_holy_sword_taken",false) and count_item(g,16)==count+1,"opening awards exactly one holy sword")
	check(ui.hub_controller.treasure.opened(chest) and ui.busy,"successful receipt opens the box and holds input for the presentation")
	check(jingles==["rm_jingle_treasure"],"opening plays the treasure cue once")
	check(is_equal_approx(ui.audio._jingle_player.stream.get_length(),2.0),"treasure music contains exactly two seconds of audio")
	var checkpoint=State.new();checkpoint.save_path=g.save_path
	check(checkpoint.load_game() and checkpoint.flags.get("F23_holy_sword_taken",false) and count_item(checkpoint,16)==count+1,"mid-effect save already contains both the item and the opened flag")
	ui.hub_controller.treasure.process(1.5)
	check(ui.busy and not ui.hub_controller.treasure.active.is_empty(),"presentation is still active before two seconds")
	ui.hub_controller.treasure.process(.5)
	check(not ui.busy and ui.hub_controller.treasure.active.is_empty(),"presentation ends and restores control at two seconds")
	ui.hub_controller.action("holy_sword")
	check(count_item(g,16)==count+1 and jingles.size()==1,"reopening an empty chest awards nothing and does not replay the jingle")
	await create_timer(2.15).timeout
	check(not ui.audio._jingle_active and not ui.audio._music_player.stream_paused,"normal background music resumes after the treasure cue")
	# An old H24 save may have taken the sword before the new arrival dialogue.
	g.flags.erase("ch2_reef_welcome");ui.hub_controller.enter_room("H24",false,false);await process_frame
	check(ui.view=="hub" and g.flags.get("ch2_reef_welcome",false),"already-claimed old save never says that the empty box contains a sword")
	ui.hub_controller.enter_room("H26",false,false);await process_frame
	var bow=ui.hub_controller.objects.filter(func(o):return o.action=="holy_bow")[0]
	check(not ui.hub_controller.treasure.opened(bow),"military-port equipment chest also starts closed")
	count=count_item(g,21);ui.hub_controller.action("holy_bow")
	check(count_item(g,21)==count+1 and ui.hub_controller.treasure.opened(bow) and jingles.size()==2,"military-port bow uses the same successful opening and music")
	ui.hub_controller.treasure.process(2)
	# A full party and convoy must keep the box closed and silent.
	g.flags.erase("F25_holy_bow_taken");g.convoy.celica.assign(Array(range(40)).map(func(_i):return 2))
	for id in g.party:g.roster[id].item_id=2
	count=count_item(g,21);ui.hub_controller.action("holy_bow")
	check(not g.flags.get("F25_holy_bow_taken",false) and not ui.hub_controller.treasure.opened(bow),"full inventory keeps the chest closed and claim available")
	check(count_item(g,21)==count and jingles.size()==2 and ui.hub_controller.treasure.active.is_empty(),"failed receipt creates no reward, effect or music")
	var report={"checks":checks,"errors":errors,"passed":errors.is_empty()}
	var f=FileAccess.open(OUT+"checks.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
	print("REEF_CHEST_FLOW checks=",checks.size()," errors=",errors)
	ui.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)
