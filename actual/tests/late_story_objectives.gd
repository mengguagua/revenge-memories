extends SceneTree
## Branches that a single route through the campaign cannot cover.
const State = preload("res://core/game_state.gd")
const Dialogue = preload("res://core/late_battle_dialogue.gd")
const DEPLOYMENTS = "res://reports/full-playtest-20261023/ch%d/current/current-%s-deployment.json"
var failures: Array[String] = []
var count := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failures.append(label)
		push_error(label)

func fixture(code: String, chapter: int):
	var g = State.new()
	g.save_path = DEPLOYMENTS % [chapter, code]
	check(g.load_game(), code+" loads a pre-redesign deployment")
	g.save_path = OS.get_temp_dir().path_join("rm-story-objectives-"+code+".json")
	check(g.retry_battle(), code+" starts from saved preparations")
	return g

func object_for(g, id: String) -> Dictionary:
	for obj in g.battle_data.objects:
		if obj.id == id:
			return obj
	return {}

func approach(g, id: String, actor_id: String = "") -> Dictionary:
	var actor = g.find_unit(g.leader_id() if actor_id.is_empty() else actor_id)
	var obj = object_for(g,id)
	var cell = obj.get("approach",obj.get("approaches",[obj.position])[0])
	actor.position = cell.duplicate()
	actor.acted = false
	g.selected_id = actor.id
	return actor

func use(g, id: String, actor_id: String = "") -> void:
	approach(g,id,actor_id)
	check(g.interact(id), str(g.battle_data.code)+" accepts "+id)

func clear_commander(g) -> void:
	g.find_unit(g.battle_data.boss_id).hp = 0
	g.check_outcome()

func paths_and_old_saves() -> void:
	var g = fixture("F31",3)
	check(g.find_unit("dock_patients0").is_empty() and g.find_unit("dock_patients1").is_empty(),"retired patients stay off the board after load and retry")
	use(g,"ship_lock"); use(g,"mooring"); clear_commander(g)
	check(g.check_outcome().is_empty(),"F31 waits for Eileen herself")
	var hero = g.find_unit("eileen")
	check(g.movement_cost(hero,Vector2i(g.battle_data.exit[0],g.battle_data.exit[1]))<255,"Eileen can stand on the ship landing")
	hero.position=g.battle_data.exit.duplicate(); g.mark_wait(hero.id)
	check(g.check_outcome()=="victory","Eileen boards Martin's ship")
	g=fixture("S31",3)
	# The historical fixture lost Lena earlier. Also exercise the playable branch when she survived.
	g.roster.lena.dying=false;g.roster.lena.hp=g.roster.lena.max_hp
	check(g.start_battle(g.stage_id),"S31 deploys Lena with the surviving army")
	var lena=g.find_unit("lena")
	check(not lena.is_empty(),"healthy Lena can act on her personal route")
	if not lena.is_empty():
		var soldier=g.living("enemy").filter(func(u):return not u.get("objective_boss",false) and int(u.class_id)==6)[0]
		lena.position=[int(soldier.position[0]),int(soldier.position[1])+1];lena.acted=false;g.selected_id=lena.id
		check(g.interact("old_unit:"+str(soldier.id)),"Lena gets testimony from her former soldier")
		check(g.check_outcome().is_empty(),"oral testimony alone leaves the stolen seal in use")
		use(g,"family_w")
		check(g.check_outcome()=="victory" and g.complete_battle() and g.flags.s31_evidence=="witness","witness plus seal permits withdrawal with commander alive")
	g=fixture("F33",3);approach(g,"regulation_record")
	check(not g.interact("regulation_record") and not g.find_unit("eileen").acted,"disconnected meter gives no reading and costs no action")
	use(g,"workers_gate");use(g,"control_array");use(g,"regulation_record");clear_commander(g)
	check(g.check_outcome()=="victory","readings obtained without an escort count")

func snow_grain() -> void:
	var g=fixture("M41",4)
	approach(g,"south_gate")
	check(not g.interact("south_gate"),"south road cannot distribute sealed grain")
	use(g,"rest_station");clear_commander(g)
	var flag: Array=object_for(g,"rest_station").position
	g.find_unit("hunapu").position=flag.duplicate()
	g.next_phase()
	check(g.flags.quest.get("grain_guard","")=="hunapu" and g.battle_outcome.is_empty(),"guard must hold the entire enemy phase")
	check(g.save_game(),"guard on duty saves mid-phase")
	var loaded=State.new();loaded.save_path=g.save_path
	check(loaded.load_game(),"mid-phase guard reloads")
	g.find_unit("hunapu").position=[flag[0]-1,flag[1]];g.next_phase()
	check(g.battle_outcome.is_empty(),"a displaced guard does not finish the count")
	loaded.next_phase()
	check(loaded.battle_outcome=="victory" and loaded.complete_battle() and loaded.flags.snow_grain=="store","same guard holds through reload and the village keeps grain in store")

func signals_and_chart() -> void:
	var g=fixture("F43",4)
	g.turn=3;g.phase="enemy";g.ChapterFour.after_phase(g);check(not g.flags.quest.summon_wave,"third enemy phase leaves time for foot soldiers");g.phase="player"
	use(g,"dry_2");use(g,"dry_1");g.phase="enemy";g.turn=4;g.ChapterFour.after_phase(g)
	check(not g.flags.quest.summon_wave and g.find_unit("F43_summon0").is_empty(),"extinguishing both beacons in either order prevents the wave")
	g=fixture("F43",4);use(g,"dry_1");g.phase="enemy";g.turn=4;g.ChapterFour.after_phase(g);g.ChapterFour.after_phase(g)
	check(g.units.filter(func(u):return str(u.id).begins_with("F43_summon")).size()==3,"one lit beacon permits exactly one wave")
	g.phase="player";clear_commander(g);check(g.battle_outcome.is_empty(),"defeating the summoner does not signal the cargo boat")
	use(g,"dry_3");check(g.battle_outcome=="victory","signal and commander allow progress even with an optional beacon lit")
	g=fixture("S42",4)
	var helper=g.living("player").filter(func(u):return g.party.has(u.id) and u.id!="eileen")[0]
	approach(g,"clinic_note",helper.id);check(not g.interact("clinic_note"),"the signed log must travel with Eileen")
	approach(g,"landing");check(not g.interact("landing"),"reef cannot be checked before reading the log")
	use(g,"clinic_note");clear_commander(g);check(g.battle_outcome.is_empty(),"reef must actually be checked on shore")
	use(g,"landing");check(g.battle_outcome=="victory","chart corrected at the landing")

func royal_order() -> void:
	for wards in [0,2]:
		var g=fixture("M51",5)
		approach(g,"port_order");check(not g.interact("port_order"),"Raymond still holds the seal")
		for i in range(wards):
			use(g,"ward_"+str(i+1))
			var wounded=g.find_unit("royal_wounded"+str(i))
			wounded.position=g.battle_data.exit.duplicate();g.mark_wait(wounded.id)
		clear_commander(g)
		check(g.battle_outcome.is_empty(),"Raymond's surrender leaves the port order in force")
		var other=g.living("player").filter(func(u):return g.party.has(u.id) and u.id!="hunapu")[0]
		approach(g,"port_order",other.id);check(not g.interact("port_order"),"only Hunapu can issue the order")
		use(g,"port_order");check(g.complete_battle(),"port order settles the main battle")
		check(g.Accessories.eligible(g,53)==(wards==2),"shield uses actual evacuations: "+str(wards))
		check(g.save_game() and g.load_game() and g.Accessories.eligible(g,53)==(wards==2),"shield result survives reload")

func run() -> void:
	paths_and_old_saves();snow_grain();signals_and_chart();royal_order()
	print("LATE_STORY_OBJECTIVES ",count," checks, failures ",failures)
	quit(0 if failures.is_empty() else 1)
