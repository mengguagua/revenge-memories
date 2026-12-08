extends SceneTree
const State=preload("res://core/game_state.gd")
var failures: Array[String]=[]
var checks=0

func _initialize() -> void:
	call_deferred("run")

func check(passed: bool, description: String) -> void:
	checks+=1
	if not passed:failures.append(description)

func fixture() -> State:
	var g=State.new()
	g.new_game()
	g.cleared_stages.append(105)
	g.flags.chapter1_complete=true
	check(g.begin_chapter_two(),"chapter two entry")
	g.world_node=int(g.stages[205].node)
	check(g.start_battle(205),"infiltration entry")
	g.story_events.clear()
	return g

func run() -> void:
	var g=fixture()
	var rules=g.F25Infiltration
	var guard=g.find_unit("F25_e2")
	check(rules.enabled(g) and not rules.alerted(g) and g.living("enemy").size()==6,"six opening enemies in calm patrol")
	check(rules.sight_cells(g,guard).has(Vector2i(21,18)) and not rules.sight_cells(g,guard).has(Vector2i(21,14)),"direction and range")
	check(not rules._clear_sight(g,Vector2i(16,14),Vector2i(16,18)),"rooftop obstructs sight")
	var watch=g.ai_action(guard)
	check(watch.destination==Vector2i(21,16) and watch.target=="","calm soldier patrols instead of chasing")
	guard.position=[21,16];g.observe_f25_path(guard,[Vector2i(21,15),Vector2i(21,16)],false)
	check(not rules.alerted(g),"starting positions stay unobserved after the first patrol")
	check(g.ai_action(guard).destination==Vector2i(22,16),"patrol keeps walking after its JSON coordinates become integers")
	var hero=g.find_unit("eileen")
	hero.position=[21,20]
	g.select_unit("eileen")
	check(g.move_selected(Vector2i(21,18)),"game accepts a move through watched ground")
	g.cancel_move()
	check(not rules.alerted(g) and g.pos(hero)==Vector2i(21,20),"cancel rolls back tentative movement and exposure")
	g.select_unit("eileen");g.move_selected(Vector2i(21,18));g.mark_wait("eileen")
	check(rules.alerted(g),"committed movement into the cone sets the alarm")
	check(g.flags.quest.f25_contact==[21,18],"the patrol reports the square where it spotted the party")
	check(g.ai_action(guard).target=="eileen","the guard attacks after the alarm")
	check(not rules.search_targets(g,g.find_unit("F25_e8")).has("eileen"),"a distant soldier follows the report without targeting a hidden opponent")
	check(g.story_events.count(g.story_events[0])==1 and g.story_events[0].key=="F25-ALARM","the alarm announces the pursuit once")

	g=fixture()
	hero=g.find_unit("eileen")
	hero.position=[22,14];guard=g.find_unit("F25_e2")
	g.observe_f25_path(guard,[Vector2i(22,15),Vector2i(22,16)],false)
	check(not rules.alerted(g),"a patrol facing away does not see a nearby ally")
	guard.position=[22,15]
	g.observe_f25_path(guard,[Vector2i(22,16),Vector2i(22,15)],false)
	check(rules.alerted(g),"a guard can spot a stationary ally when turning")

	g=fixture()
	guard=g.find_unit("F25_e2")
	g.commit_strike({"attacker":"eileen","defender":guard.id,"hit":false,"damage":0,"hp_after":guard.hp})
	check(rules.alerted(g),"a missed deliberate attack still raises the alarm")

	g=fixture()
	var expected_classes={2:[2,2],4:[2,2,13],6:[2,2,13,3,3],8:[2,2,13,3,3,9,9],10:[2,2,13,3,3,9,9,26,26]}
	var plan=rules.reinforcement_plan(g.battle_data)
	var planned_cells={}
	for order in plan:
		var cell=Vector2i(order.position[0],order.position[1])
		check(not planned_cells.has(cell) and g.in_bounds(cell) and g.movement_cost({"class_id":6},cell)<255,"reinforcement has a unique and reachable start "+str(cell))
		planned_cells[cell]=true
	for turn in range(1,13):
		var previous=int(g.flags.quest.f25_spawned)
		g.next_phase()
		var arrivals=g.living("enemy").filter(func(u):return str(u.id).begins_with("F25_watch_") and int(str(u.id).trim_prefix("F25_watch_"))>previous)
		check(arrivals.map(func(u):return int(u.class_id))==expected_classes.get(turn,[]),"fixed classes and headcount on turn "+str(turn))
		for index in range(arrivals.size()):
			check(arrivals[index].position==plan[previous+index].position,"preferred arrival marker matches actual position")
		g.next_phase()
	check(g.living("enemy").size()==32 and g.enemy_slot_limit()==32 and rules.next_turn(g)==-1,"all waves can deploy without casualties and stop after turn 10")
	var sword=g.find_unit("F25_watch_16")
	check(int(sword.class_id)==9 and int(sword.item_id)==0 and int(sword.speed)==6 and int(sword.level)==9 and not sword.get("objective_boss",false),"reinforcement swordfighter inherits Pesa's stats without his sword or boss marker")
	var titan=g.find_unit("F25_watch_26")
	check(int(titan.class_id)==26 and int(titan.level)==10 and int(titan.strength)==13 and g.Mechanical.part_hp(titan)==16,"last titan enters with its own protective core")
	g.save_path=OS.get_temp_dir().path_join("rm-f25-infiltration-%d.json" % OS.get_process_id())
	check(g.save_game(),"late wave is saveable")
	var restored=State.new();restored.save_path=g.save_path
	check(restored.load_game() and restored.living("enemy").size()==32 and int(restored.find_unit("F25_watch_26").enemy_slot)==31,"save reload preserves all 32 enemy slots")
	check(restored.retry_battle() and not rules.alerted(restored) and restored.flags.quest.f25_wave==0,"retry clears the alarm and waves")
	DirAccess.remove_absolute(g.save_path)

	g=fixture()
	# Temporary test blockers let us isolate the reserve behavior from enemy AI.
	var blockers=[]
	for gate in g.battle_data.infiltration.entrances:
		for cell in gate.cells:
			var blocker={"id":"blocked"+str(blockers.size()),"side":"neutral","hp":1,"position":cell}
			blockers.append(blocker)
			g.units.append(blocker)
	g.turn=2;g.phase="enemy";rules.on_enemy_phase(g)
	check(g.flags.quest.f25_waiting==2 and g.flags.quest.f25_spawned==0,"blocked routes hold a wave in reserve")
	g.units=g.units.filter(func(u):return not blockers.has(u))
	g.turn=4;rules.on_enemy_phase(g)
	check(g.flags.quest.f25_waiting==0 and int(g.find_unit("F25_watch_1").class_id)==2 and int(g.find_unit("F25_watch_5").class_id)==13,"delayed waves retain order and profession when admitted")

	g=fixture()
	hero=g.find_unit("eileen")
	hero.position=g.battle_data.exit.duplicate()
	g.select_unit("eileen")
	check(not g.interact(rules.DEPARTURE),"departure requires evidence and Pesa")
	g.find_unit("F25_boss").hp=0
	hero.position=[20,7];g.select_unit("eileen")
	check(g.interact("myth_box") and g.check_outcome().is_empty(),"loot alone does not end the battle")
	hero.position=g.battle_data.exit.duplicate();hero.acted=false;g.select_unit("eileen")
	check(g.interact(rules.DEPARTURE) and g.check_outcome()=="victory" and g.living("enemy").size()>0,"victory with enemies still in pursuit")
	check(g.complete_battle() and not g.flags.ch2_harbor_pilot_alive and g.living("enemy").size()>0,"extraction leaves the guard standing and jail optional")
	var legacy=g.SaveValidation.campaign_stage(g,205,"0.12.4-f25-city")
	check(legacy.tactical_review_version=="0.12.4-f25-city" and not legacy.has("infiltration"),"old city can continue its original battle")
	test_prison_escape()

	for failure in failures:push_error(failure)
	print("F25_INFILTRATION checks=",checks," failures=",failures)
	quit(0 if failures.is_empty() else 1)

func test_prison_escape() -> void:
	var g := fixture()
	var rules = g.F25Infiltration
	var opener := g.find_unit("carlo")
	opener.position=[26,22]
	g.select_unit("carlo")
	check(g.interact(rules.PRISON_GATE),"any available ally can open the prison")
	check(g.story_events.size()==1 and g.story_events[0].key=="CH2-TALK:sailors1" and g.story_events[0].callback=="ch2:met:sailors1","opening the prison queues the pilot conversation immediately")
	check(not g.flags.quest.get("f25_pilot_testimony",false),"opening the gate does not count as reading the testimony")
	check(g.flags.quest.f25_prison_open_turn==1 and rules.pending_escape(g).is_empty(),"prisoners wait on the opening turn")
	for id in rules.PRISONERS:
		var actor := g.find_unit(id)
		check(not actor.locked and g.ai_action(actor).destination==g.pos(actor),"released prisoner waits before the next turn: "+id)
	g.save_path=OS.get_temp_dir().path_join("rm-f25-prison-%d.json" % OS.get_process_id())
	check(g.save_game(),"new prison schedule can be saved")
	var restored := State.new()
	restored.save_path=g.save_path
	check(restored.load_game() and restored.story_events.size()==1 and rules.pending_escape(restored).is_empty(),"reloading retains opening dialogue and the wait")
	g=restored
	g.story_events.clear()
	g.next_phase()
	check(rules.pending_escape(g).is_empty(),"prisoners wait through the intervening enemy phase")
	g.next_phase()
	check(g.turn==2 and rules.pending_escape(g).size()==2,"both prisoners are ready at the start of the next player turn")
	for step in range(10):
		var movers: Array = rules.pending_escape(g)
		if movers.is_empty():break
		for actor in movers:
			var action := g.ai_action(actor)
			check(action.target=="" and g.can_stop(actor,action.destination),"escape uses a legal destination and avoids attacking")
			if step==0:check(action.destination!=g.pos(actor),"both prisoners take a first step on turn two")
			actor.position=[action.destination.x,action.destination.y]
			g.mark_wait(actor.id)
		check(rules.pending_escape(g).is_empty(),"prisoners are scheduled once per turn")
		g.next_phase()
		g.next_phase()
	check(rules.PRISONERS.all(func(id):return g.flags.quest.evacuated.has(id)),"both prisoners reach the south landing")
	DirAccess.remove_absolute(g.save_path)

	g=fixture()
	g.ChapterTwo.interact(g,rules.PRISON_GATE)
	g.story_events.clear()
	g.flags.erase("seen_CH2-TALK:sailors1")
	g.flags.quest.erase("f25_prison_open_turn")
	g._restore_battle_geometry()
	g._restore_battle_geometry()
	check(g.story_events.size()==1 and rules.pending_escape(g).is_empty(),"previously opened saves get one dialogue and a new departure schedule")

	g=fixture()
	g.find_unit("sailors1").hp=0
	g.ChapterTwo.interact(g,rules.PRISON_GATE)
	check(g.story_events.is_empty(),"a dead pilot cannot speak")
	g.next_phase()
	g.next_phase()
	check(rules.pending_escape(g).size()==1 and rules.pending_escape(g)[0].id=="sailors0","the other prisoner can still flee")
