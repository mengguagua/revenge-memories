extends SceneTree
## Isolated scenario checks from the last turn before each original map.
## Move units directly for event fixtures and test actual pathfinding separately.
const State = preload("res://core/game_state.gd")
var failures := []
var count := 0
var temp := "/private/tmp/rm-gates-tests-" + str(OS.get_process_id()) + "/"

func check(value: bool, label: String) -> void:
	count += 1
	if not value:
		failures.append(label)
		push_error(label)

func _initialize():
	DirAccess.make_dir_recursive_absolute(temp)
	call_deferred("run")

func setup(id: int, old := false):
	var g=State.new()
	var code="S41" if id==411 else "J53"
	var path="res://reports/chapter%d/play/round2-%s-%s.json"%[4 if id==411 else 5,code,"deployment" if old else "before-entry"]
	g.save_path=path
	check(g.load_game(), "load historical "+path)
	g.save_path=temp+code+".json"
	if not old:
		check(g.start_battle(id), "start current "+code)
	return g

func words(g) -> String:
	var result=""
	for event in g.story_events:
		for page in event.pages: result+=page.text
	return result

func act(g, id:String, who: String="hunapu", delta:=Vector2i.ZERO) -> bool:
	for o in g.battle_data.objects:
		if o.id != id:continue
		var p=o.get("approach",o.position)
		var u=g.find_unit(who)
		u.position=[int(p[0])+delta.x,int(p[1])+delta.y]
		u.acted=false
		g.selected_id=who
		var success=g.interact(id)
		if not success:g.selected_id=""
		return success
	return false

func next_turn(g):
	g.story_events.clear()
	g.next_phase()
	g.next_phase()

func settle(g):
	g.story_events.clear()
	g.find_unit(g.battle_data.boss_id).hp=0
	check(g.check_outcome()=="victory","can settle "+g.battle_data.code)
	check(g.complete_battle(),"did settle "+g.battle_data.code)

func read_back(g):
	check(g.save_game(), "save "+g.battle_data.code)
	var copy=State.new()
	copy.save_path=g.save_path
	check(copy.load_game(),"resume "+g.battle_data.code)
	return copy

func bows(g) -> int:
	return g.convoy.alm.filter(func(item): return int(item)==22).size()

func check_reward(g, before:int, earned:bool):
	var expected=before+int(earned)
	check(bows(g)==expected and words(g).contains("银弓")==earned, "silver bow and receipt at settlement")
	g.mode="world"
	g.story_events.clear()
	var resumed=read_back(g)
	check(bows(resumed)==expected, "world reload respects original register result")
	resumed.Equipment.reconcile(resumed)
	resumed.Equipment.award_clear(resumed,411)
	check(bows(resumed)==expected and not words(resumed).contains("银弓"),"no later grant or duplicate receipt")
	check(resumed.flags.equipment_clear_rewards.get("411",false)==earned,"reward marker matches register")

func old_rewards():
	var g=State.new()
	g.save_path="res://reports/chapter4/play/round2-S41-victory.json"
	check(g.load_game(),"load historical S41 victory")
	g.save_path=temp+"old_reward.json"
	g.mode="world"
	g.story_events.clear()
	var original=bows(g)
	check(original>0 and g.flags.S41_register_saved,"old victory had a bow and intact book")
	g.flags.erase("S41_register_saved")
	g=read_back(g)
	check(bows(g)==original,"never confiscate existing equipment from old saves")
	g.flags.equipment_clear_rewards.erase("411")
	g=read_back(g)
	check(bows(g)==original,"clear alone cannot prove an intact book")
	g.flags.S41_register_saved=false
	g=read_back(g)
	check(bows(g)==original,"old burned branch does not receive a bow")
	# Simulate a confirmed win from before the silver bow was delivered.
	g.convoy.alm.remove_at(g.convoy.alm.find_custom(func(item): return int(item)==22))
	g.flags.S41_register_saved=true
	g=read_back(g)
	check(bows(g)==original and g.flags.equipment_clear_rewards.get("411",false),"old confirmed register still receives missing reward")
	g=read_back(g)
	check(bows(g)==original,"old confirmed reward is idempotent")

func registers():
	var g=setup(411)
	check(words(g).contains("老人"),"new opening explains the passing cart")
	check(g.interaction_hint(Vector2i(9,16)).get("available",false),"cart on village road")
	var walker=g.find_unit("hunapu")
	var routes=g.reachable(walker,true).costs
	check(routes.has(Vector2i(9,17)) and routes.has(Vector2i(18,13)), "from deployment both testimony and register are reachable")
	check(g.movement_cost(walker,Vector2i(3,16))==1 and g.battle_data.visual_ground[16][3]=="p","cart follows a road, not a tree")
	next_turn(g)
	check(g.interaction_hint(Vector2i(7,16)).get("available",false),"cart advanced on next turn")
	g=read_back(g)
	check(g.interaction_hint(Vector2i(7,16)).get("available",false),"cart placement persisted")
	check(g.Rewind.commit(g),"rewind cart")
	check(g.interaction_hint(Vector2i(9,16)).get("available",false),"cart position follows restored turn")
	for i in range(5):next_turn(g)
	check(words(g).contains("出村") and not act(g,"witness_cart"),"no late witness")
	g.find_unit(g.battle_data.boss_id).hp=0
	check(g.check_outcome().is_empty(),"boss alone insufficient when book intact")
	check(act(g,"black_register"),"obtain book even after missing cart")
	var before=bows(g)
	settle(g)
	check(g.flags.S41_register_saved and not g.Accessories.eligible(g,55),"book alone insufficient for ring")
	check_reward(g,before,true)
	for scenario in ["witness","burned","both","burned_no_witness"]:
		g=setup(411)
		g.story_events.clear()
		if scenario!="burned_no_witness":
			check(act(g,"witness_cart","hunapu",Vector2i.DOWN),"ask from adjacent tile")
			check(words(g).contains("没当班") and g.story_events.back().pages.front().focus_cell==[9,16],"witness has limited testimony and focus")
			check(not act(g,"witness_cart"), "cart cannot be questioned twice")
			g=read_back(g)
			check(g.flags.quest.objects.witness_cart,"heard fact persists")
		if scenario.begins_with("burned"):
			g.flags.quest.record_lost=true
			check(not act(g,"black_register"),"destroyed register may not be collected")
		elif scenario=="both":
			check(act(g,"black_register"),"book can follow witness")
		check(act(g,"refuge_court"),"refuge may be confirmed independently")
		var status="".join(g.ChapterFour.status(g))
		check(status.contains("胜利后可到避难院领取")== (scenario=="both"),"accurate ring progress "+scenario)
		check(g.check_outcome().is_empty(),"leader must still fall")
		before=bows(g)
		settle(g)
		check(g.flags.S41_register_saved==(scenario=="both"),"book remains distinct "+scenario)
		check(g.flags.S41_register_burned==scenario.begins_with("burned"),"burning tracked "+scenario)
		check(g.flags.S41_witness_heard==(scenario!="burned_no_witness"), "witness tracked "+scenario)
		check(g.Accessories.eligible(g,55)==(scenario=="both"),"ring eligibility "+scenario)
		check(words(g).contains("名册烧了")==scenario.begins_with("burned"), "truthful burning line "+scenario)
		check_reward(g,before,scenario=="both")
	g=setup(411,true)
	check(not act(g,"witness_cart"),"legacy battle has no witness")
	check(not "".join(g.battle_data.tactical_notes).contains("老人"),"old S41 tips")
	check(g.battle_data.logic_grid[16][3]=="f","original trees in old battle")
	check(g.retry_battle() and not words(g).contains("问老人"),"old retry keeps old instructions")

func gates():
	for side in ["west","east"]:
		var g=setup(533)
		var another="east" if side=="west" else "west"
		var start="court_"+side
		var landing="court_inside_"+another
		var actor="hunapu" if side=="west" else "eileen"
		var other="eileen" if side=="west" else "hunapu"
		var crossing=Vector2i(31 if side=="west" else 6,13)
		check(words(g).contains("侧门"),"new opening explains gate relays")
		var approach=Vector2i(9 if side=="west" else 29,14)
		var path=g.reachable(g.find_unit(actor),true).costs
		check(path.has(approach),"outer switch reachable from actual deployment "+side)
		check(not path.has(Vector2i(crossing.x,12)),"inner lever inaccessible at start "+side)
		var flyer=g.find_unit(actor).duplicate(true)
		flyer.class_id=3
		check(not g.reachable(flyer,true).costs.has(Vector2i(17,12)),"no bypass over gate "+side)
		for x in range(1,37):
			check(g.movement_cost(g.find_unit(actor),Vector2i(x,13))==255,"wall across "+str(x))
		check(not act(g,landing,other),"closed inner lever cannot be used")
		check(act(g,start,actor),"first switch "+side)
		check(g.story_events.back().pages.front().focus_cell[0] in [5,31],"camera on opposite wing")
		check(g.movement_cost(g.find_unit(other),crossing)==1 and g.movement_cost(g.find_unit(actor),Vector2i(17,13))==255,"only opposite side open")
		check(not act(g,"court_inside_"+side,actor),"cannot use unopened side lever")
		g.find_unit(actor).position=[approach.x,approach.y]
		g.find_unit(other).position=[crossing.x,14]
		check(g.reachable(g.find_unit(other),true).costs.has(Vector2i(crossing.x,12)),"reachable through open side")
		g=read_back(g)
		check(g.movement_cost(g.find_unit(other),crossing)==1,"side door restored")
		check(g.check_outcome().is_empty(),"game not over at side door")
		check(act(g,landing,other),"inside lever "+another)
		check(g.movement_cost(g.find_unit(actor),Vector2i(17,13))==1 and g.story_events.back().pages.front().focus_cell==[17,13],"middle door open and focused")
		check(g.check_outcome().is_empty(),"commander still active")
		check(g.reachable(g.find_unit(actor),true).costs.has(Vector2i(18,10)),"open path to commander "+side)
		g=read_back(g)
		check(g.movement_cost(g.find_unit(actor), Vector2i(18,13))==1,"middle door restored")
		settle(g)
		check(g.flags.final_access,"leads to J54")
	var g=setup(533)
	var prop_count=g.battle_data.art_props.size()
	check(act(g,"court_west"),"open before rewind")
	next_turn(g)
	check(g.Rewind.commit(g),"rewind current courtyard")
	check(g.movement_cost(g.find_unit("eileen"),Vector2i(31,13))==255 and not g.interaction_hint(Vector2i(31,12)).get("available",false),"rewind closes door and removes inner lever")
	check(g.battle_data.art_props.size()==prop_count,"no duplicate gate graphics")
	check(act(g,"court_west") and act(g,"court_east","eileen"),"both outer levers work")
	g.find_unit(g.battle_data.boss_id).hp=0
	check(g.check_outcome().is_empty(),"two outer switches no longer replace the middle lever")
	check(g.retry_battle(),"current retry")
	check(g.movement_cost(g.find_unit("hunapu"),Vector2i(6,13))==255,"retry resets gates")
	g=setup(533,true)
	check(g.battle_data.objects.size()==2 and not words(g).contains("拉开中门"),"old court keeps two objectives")
	check(not "".join(g.battle_data.tactical_notes).contains("门"),"old J53 tips")
	check(act(g,"court_west") and act(g,"court_east","eileen"), "old flags still reachable")
	settle(g)

func run():
	registers()
	old_rewards()
	gates()
	print("WITNESS_GATES ",count," checks, errors ",failures)
	quit(0 if failures.is_empty() else 1)
