extends SceneTree
## Phase boundaries, saved rescue actors, and the native ship's usable paths.
const State=preload("res://core/game_state.gd")
const Turns=preload("res://core/battle_turns.gd")
const ENTRY="res://reports/full-assessment-20261025/campaign-final-r4/ch2/chain-F22-deployment.json"
var count:=0
var failures:Array=[]
var ui
var sounds:Array=[]

func check(ok: bool,label: String) -> void:
	count+=1
	if not ok:failures.append(label);push_error(label)

func fresh():
	var g=State.new();g.save_path=ENTRY
	check(g.load_game(),"F22 checkpoint loads")
	g.save_path="/private/tmp/battle-turns-recovery-test.json";g.story_events.clear()
	return g

func terrain(g,unit: Dictionary,tile: int=218) -> void:
	var p=g.pos(unit);g.battle_data.map.tiles[p.y*int(g.battle_data.map.width)+p.x]=tile

func boundaries() -> void:
	check(Turns.label(29)=="第29回合" and not Turns.urgent(29),"turn 29 is ordinary")
	check(Turns.label(30)=="剩余10回合" and Turns.urgent(30),"turn 30 warns with ten remaining")
	check(Turns.label(39)=="剩余1回合" and Turns.label(40)=="剩余0回合","final countdown follows requested turn-30 convention")
	var g=fresh();g.phase="enemy";g.turn=29;g.next_phase()
	check(g.turn==30 and g.phase=="player" and g.battle_outcome.is_empty(),"entering turn 30 remains playable")
	g=fresh();g.turn=40;g.phase="player";g.next_phase()
	check(g.turn==40 and g.phase=="enemy" and g.battle_outcome.is_empty(),"both phases of turn 40 are available")
	var actor=g.find_unit("eileen");actor.hp=int(actor.max_hp)-8;terrain(g,actor)
	var hp=int(actor.hp);g.next_phase()
	check(g.turn==41 and g.battle_outcome=="defeat" and str(g.flags.quest.failed_reason).contains("40"),"turn 41 loses with reason")
	check(actor.hp==hp and g.phase_recoveries.is_empty(),"no healing or phase receipt after time expires")
	g=fresh();g.turn=40;g.battle_outcome="victory";g.next_phase()
	check(g.turn==40 and g.battle_outcome=="victory","turn-40 victory cannot become a timeout")
	for chapter in range(1,6):
		g=fresh();g.chapter=chapter;g.stage_id=chapter*100+1;g.turn=41
		check(g.check_outcome()=="defeat","shared timeout precedes chapter-specific objectives "+str(chapter))
	g=fresh();g.turn=29;g.Rewind.reset(g);g.phase="enemy";g.next_phase()
	check(g.save_game() and g.load_game() and g.turn==30,"countdown survives save/reload")
	check(g.Rewind.commit(g) and g.turn==29 and g.Rewind.remaining(g)==1,"rewinding restores deadline turn and consumes one use")

func healing() -> void:
	var g=fresh();var actor=g.find_unit("eileen");var enemy=g.find_unit("F22_e0")
	actor.hp=int(actor.max_hp)-3;terrain(g,actor)
	g.phase="enemy";g.next_phase()
	check(actor.hp==actor.max_hp and g.phase_recoveries.size()==1 and g.phase_recoveries[0].heal==3,"actual capped terrain gain creates one receipt")
	g.next_phase();check(g.phase_recoveries.is_empty(),"incoming enemy phase does not replay ally receipt")
	g.next_phase();check(g.phase_recoveries.is_empty(),"full HP creates no recovery receipt")
	actor.hp=0;g.phase="enemy";g.battle_outcome="";g._advance_phase()
	check(actor.hp==0 and g.phase_recoveries.is_empty(),"terrain never revives fallen actors")
	g=fresh();actor=g.find_unit("eileen");actor.hp=int(actor.max_hp)-9;terrain(g,actor,0)
	g.phase="enemy";g.next_phase()
	check(actor.hp==int(actor.max_hp)-9 and g.phase_recoveries.is_empty(),"ordinary terrain does not heal or animate")
	enemy=g.units.filter(func(u):return u.side=="enemy")[0];enemy.hp=int(enemy.max_hp)-7;terrain(g,enemy)
	g.next_phase();check(enemy.hp==int(enemy.max_hp)-2 and g.phase_recoveries.size()==1 and g.phase_recoveries[0].id==enemy.id,"enemy recovery belongs to enemy phase")

func saved_prisoners() -> void:
	var g=fresh();var canonical=State.read_json("res://data/stages/F22.json")
	for actor in canonical.npc_units:
		if str(actor.id).begins_with("prisoners_"):check(actor.strength==4 and actor.speed==4,"authored captive stats "+actor.id)
	var lord=g.find_unit("lord").duplicate(true)
	for actors in [g.units,g.battle_start_snapshot.units]:
		for actor in actors:
			if not str(actor.id).begins_with("prisoners_"):continue
			actor.erase("rescue_stats_revision");actor.strength=9;actor.speed=4
			actor.hp=0 if actor.id=="prisoners_2" else 7;actor.acted=true
	g.Rewind.reset(g)
	for start in g.battle_rewind.starts:
		for actor in start.units:actor.acted=false
	check(g.save_game(),"legacy captive fixture saves")
	var h=State.new();h.save_path=g.save_path;var loaded=h.load_game();check(loaded,"legacy captive fixture reloads")
	if not loaded:return
	for actors in [h.units,h.battle_start_snapshot.units]+h.battle_rewind.starts.map(func(s):return s.units):
		for actor in actors:
			if str(actor.id).begins_with("prisoners_"):
				check(actor.strength==4 and actor.speed==4 and actor.hp==(0 if actor.id=="prisoners_2" else 7),"migration preserves wounds/death "+actor.id)
	check(h.find_unit("prisoners_0").acted and not h.battle_rewind.starts[0].units.filter(func(u):return u.id=="prisoners_0")[0].acted,"migration preserves independent timeline action flags")
	check(h.find_unit("lord")==lord,"Lord's full state remains unchanged")
	check(h.save_game() and h.load_game() and h.find_unit("prisoners_0").strength==4,"migration is idempotent after save roundtrip")
	check(h.retry_battle() and h.find_unit("prisoners_0").strength==4,"retry retains new rescue stats")

func walkable_paths() -> void:
	var g=fresh();g.flags.east_recruit_ready={"lord":true};ui.game=g;ui.hub_controller.enter_room("H23",false,false)
	var hub=ui.hub_controller;var start=g.hub_position;var queue=[start];var seen={start:true}
	while not queue.is_empty():
		var p:Vector2i=queue.pop_front()
		for d in g.DIRECTIONS:
			var n=p+d
			if not seen.has(n) and hub.east_walkable(n):seen[n]=true;queue.append(n)
	check(seen.has(Vector2i(6,8)),"ship's south exit remains reachable")
	for object in hub.objects:
		var approachable=false
		for p in seen:
			for d in g.DIRECTIONS:
				if hub.object_occupies(object,p+d):approachable=true
		check(approachable,"ship actor/object approachable: "+str(object.name))
	var object=hub.objects.filter(func(o):return o.action=="lord")[0]
	var actual=ui._party_hub_sprite(object,{})
	var expected=ui.PartySprites.Reviewed.metadata().maps["2_ally"]["tactical-idle"]
	check(actual.path==expected.path,"Lord uses peaceful heavy infantry identity")
	g.hub_position=Vector2i(0,0);hub.enter_room("H23",true,false)
	check(hub.east_walkable(g.hub_position) and g.hub_position==start,"obsolete saved water cell moves safely to spawn")
	g.flags.east_recruit_ready={};hub.enter_room("H23",false,false)
	check(not hub.objects.any(func(o):return o.action=="lord"),"absent Lord does not appear")

func interface() -> void:
	var g=fresh();ui.game=g;ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.batch_running=false;g.turn=30
	ui._open_system_menu();var index=ui.menu_actions.find("end_turn")
	check(ui.menu_items[index]=="结束回合（剩余10回合）" and ui._menu_item_color(index)==Color("ff8d88"),"battle menu countdown is red")
	ui._clear_menu();var actor=g.find_unit("eileen");actor.hp=int(actor.max_hp)-4;terrain(g,actor);g.phase="enemy";g.next_phase()
	var hp=int(actor.hp);var camera=ui.battle_camera;var sound_count=sounds.size();var ticks=ui.map_effects.ticks_played
	ui.instant_mode=false;ui.audio.set_sfx_enabled(true)
	await ui._play_phase_recoveries()
	ui.instant_mode=true
	check(actor.hp==hp and g.phase_recoveries.is_empty(),"feedback consumes receipt without another HP gain")
	check(ui.map_effects.ticks_played>ticks and sounds.size()>sound_count,"terrain recovery plays map effect and healing sound")
	check(ui.ui_mode=="inspect" and ui.battle_camera==camera,"feedback restores camera and inspection mode")
	ticks=ui.map_effects.ticks_played;await ui._play_phase_recoveries()
	check(ui.map_effects.ticks_played==ticks,"second presentation drain is silent")
	g.phase_recoveries=[{"id":"eileen","heal":1}];ui.audio.set_sfx_enabled(false);ui.instant_mode=false
	var muted=sounds.size();await ui._play_phase_recoveries();ui.instant_mode=true
	check(sounds.size()==muted,"terrain animation respects muted sound preference")

func _initialize() -> void:call_deferred("run")
func run() -> void:
	boundaries();healing();saved_prisoners()
	ui=load("res://scenes/main.tscn").instantiate();root.add_child(ui);await process_frame
	ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
	ui.audio.sfx_played.connect(func(key):sounds.append(key))
	walkable_paths();await interface()
	ui.audio.stop_all();ui.queue_free();await process_frame
	print("BATTLE_TURNS_RECOVERY ",count," checks; failures=",failures)
	quit(0 if failures.is_empty() else 1)
