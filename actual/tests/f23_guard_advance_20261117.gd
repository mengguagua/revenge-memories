extends SceneTree
const State=preload("res://core/game_state.gd")
const IDS=["F23_boss","F23_e9","F23_e10"]
const OUT="/private/tmp/f23-guard-advance-20261117/"
var checks=[]
var errors=[]
var observations=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func fixture(stage:int=203):
	var g=State.new();g.save_path=OUT+"unused.json";g.slot_directory=OUT+"slots"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true;g.begin_chapter_two()
	g.world_node=int(g.stages[stage].node);g.start_battle(stage);g.story_events.clear();return g
func distance(a:Vector2i,b:Vector2i)->int:return absi(a.x-b.x)+absi(a.y-b.y)
func nearest(g,u:Dictionary,cell:Vector2i)->int:
	var best=999
	for target in g.living("player"):best=mini(best,distance(cell,g.pos(target)))
	return best
func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	for id in IDS:
		var g=fixture();var u=g.find_unit(id);var start=g.pos(u);var original=u.duplicate(true)
		var first=g.ai_action(u)
		check(first.destination==start and str(first.target).is_empty(),id+" holds on turn one before being attacked")
		g.turn=2;var second=g.ai_action(u)
		check(second.destination!=start,id+" leaves authored post on turn two without being attacked")
		check(g.reachable(u).costs.has(second.destination) and g.can_stop(u,second.destination) and not g.path_to(u,second.destination).is_empty(),id+" advance obeys normal movement, occupancy and terrain")
		check(nearest(g,u,second.destination)<nearest(g,u,start),id+" closes distance to a real player target")
		check(u==original,id+" planning preserves attributes, HP, position, action and original alert flag")
		observations.append({"id":id,"turn":2,"from":u.position.duplicate(),"to":[second.destination.x,second.destination.y],"target":second.target})
		u.acted=true;var spent=g.ai_action(u)
		check(spent.destination==start and str(spent.target).is_empty(),id+" cannot gain another action after acting")
		u.acted=false;u.hp=0;var fallen=g.ai_action(u)
		check(fallen.destination==start and str(fallen.target).is_empty(),id+" cannot act after defeat")
		# Keep the authored terrain, class, weapon and stats; place one real party
		# member within walking range to exercise movement plus combat resolution.
		g=fixture();u=g.find_unit(id);var target=g.find_unit("eileen");g.units=[u,target]
		var target_cell=Vector2i(-1,-1)
		for cell in g.reachable(u,true).costs:
			if distance(g.pos(u),cell)==3 and g.can_stop(target,cell) and g.movement_cost(target,cell)<255:
				target_cell=cell;break
		check(target_cell!=Vector2i(-1,-1),id+" has legal nearby combat fixture")
		if target_cell==Vector2i(-1,-1):continue
		target.position=[target_cell.x,target_cell.y];g.turn=2;g.phase="enemy"
		var attack=g.ai_action(u)
		check(attack.target==target.id and attack.destination!=g.pos(u),id+" moves and initiates an in-range attack on turn two")
		check(g.select_unit(id) and g.move_selected(attack.destination),id+" movement executes through the normal engine")
		var exchange=g.plan_combat(id,target.id)
		check(not exchange.is_empty(),id+" ordinary combat plan accepts the chosen attack")
		for event in exchange.get("events",[]):g.commit_strike(event)
		g.finish_exchange(exchange)
		check(u.acted,id+" spends exactly the ordinary action after combat")
	var saved=fixture();saved.turn=2;saved.save_path=OUT+"checkpoint.json"
	check(saved.save_game(),"turn-two checkpoint without new alert fields saves")
	var loaded=State.new();loaded.save_path=saved.save_path
	check(loaded.load_game(),"existing-style turn-two checkpoint loads")
	for id in IDS:
		check(loaded.ai_action(loaded.find_unit(id))==saved.ai_action(saved.find_unit(id)),id+" resumed decision uses saved turn without repositioning or extra flags")
	check(loaded.Rewind.commit(loaded) and loaded.turn==1,"rewind returns to genuine turn-one state")
	for id in IDS:
		var u=loaded.find_unit(id);var action=loaded.ai_action(u)
		check(action.destination==loaded.pos(u) and str(action.target).is_empty(),id+" rewinding restores first-turn guard behavior")
	check(saved.retry_battle() and saved.turn==1,"retry restarts at turn one")
	for id in IDS:
		var u=saved.find_unit(id);check(saved.ai_action(u).destination==saved.pos(u),id+" retry restores initial guard behavior")
	var other=fixture(202);other.turn=2;var commander=other.find_unit("F22_boss");var hold=other.ai_action(commander)
	check(hold.destination==other.pos(commander) and str(hold.target).is_empty(),"unrelated F22 commander retains its boarding-trigger guard duty")
	var report={"checks":checks.size(),"errors":errors,"passed":errors.is_empty(),"observations":observations,"scope":"F23 boss and both bonewalkers: turn boundary, actual movement/attacks, action/death gates, save/load/retry/rewind and unrelated-stage guard"}
	var f=FileAccess.open(OUT+"logic.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
	print("F23_GUARD_ADVANCE ",JSON.stringify(report));quit(0 if errors.is_empty() else 1)
