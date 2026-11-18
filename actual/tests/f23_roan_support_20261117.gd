extends SceneTree
const State=preload("res://core/game_state.gd")
const Support=preload("res://core/reef_roan_support.gd")
const Faces=preload("res://core/portrait_library.gd")
const OUT="/private/tmp/f23-roan-support-20261117/"
var checks=[]
var errors=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func fixture(stage:int=203):
	var g=State.new();g.save_path=OUT+"unused.json";g.slot_directory=OUT+"slots";g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true;g.begin_chapter_two();g.world_node=int(g.stages[stage].node);g.start_battle(stage);g.story_events.clear();return g
func cover_fixture():
	var g=fixture();var roan=g.find_unit("roan");var a=g.find_unit("eileen");var b=g.find_unit("lisa");var enemy=g.find_unit("F23_e1")
	a.position=[12,13];b.position=[11,13];roan.position=[12,16];enemy.position=[12,11];enemy.move=0;enemy.defence=1;g.units=[a,b,roan,enemy];g.turn=2;return g
func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	var g=fixture();var portrait=Faces.entry("roan")
	for mode in ["battle","hub"]:
		g.mode=mode
		for name in ["持弓的人","持弓的渔民","罗恩"]:check(Faces.speaker(g,name).path==portrait.path,"Roan portrait for "+mode+" / "+name)
	g.mode="battle";check(Faces.unit(g,g.find_unit("roan")).path==portrait.path,"unit and alias portraits agree")
	var monster=g.find_unit("F23_e1");var actor_before=monster.duplicate(true)
	check(g.Rules.weapon_index(monster)==0 and g.Rules.weapon_name(monster)=="爪击","unarmed enemy revenant keeps original attack ID and displays claw")
	check(g.Rules.weapon_name(g.Rules.default_counter(monster,1))=="爪击","counter HUD also displays claw")
	check(g.Rules.weapon_name(g.find_unit("F23_e9"))=="普通剑","skeletal sword remains a sword")
	var priestess=monster.duplicate(true);priestess.side="player";check(g.Rules.weapon_name(priestess)=="普通剑","allied priestess and source-ID copies do not become claws")
	check(monster==actor_before,"naming does not mutate enemy stats or equipment")
	var roan=g.find_unit("roan");var start=g.pos(roan);var rng=g.rng_state;var original=roan.duplicate(true)
	var turn1=g.ai_action(roan);check(turn1.destination==start and str(turn1.target).is_empty(),"turn one keeps actual beach post")
	g.turn=2;var turn2=g.ai_action(roan)
	check(turn2.destination!=start and str(turn2.target).is_empty() and turn2.reason=="roan_follow","turn two begins following formation")
	check(g.reachable(roan).costs.has(turn2.destination) and g.can_stop(roan,turn2.destination),"follow uses a legal unoccupied cell within normal movement")
	var formation=g.living("player").filter(func(u):return g.party.has(str(u.id)) and not u.get("neutral",false) and not u.get("temporary",false))
	var anchor=Support.rear_anchor(g,formation,g.living("enemy"))
	check(Support.distance(turn2.destination,anchor)<Support.distance(start,anchor),"follow closes distance to rear anchor")
	check(roan==original and g.rng_state==rng,"AI selection preserves stats, action and RNG")
	g=cover_fixture();roan=g.find_unit("roan");var attack=g.ai_action(roan)
	check(attack.get("reason","")=="roan_rear_support" and attack.target=="F23_e1","rear position can volunteer a normal bow attack")
	var front_distance=Support.distance(g.pos(g.find_unit("eileen")),g.pos(g.find_unit("F23_e1")))
	check(Support.distance(attack.destination,g.pos(g.find_unit("F23_e1")))>front_distance,"archer cannot overtake formal frontline to shoot")
	check(g.Rules.can_attack(roan,Support.distance(attack.destination,g.pos(g.find_unit("F23_e1")))),"support target is within actual bow range")
	var gathered=g.ai_action(roan,true);check(str(gathered.target).is_empty(),"gather request does not volunteer an attack")
	roan.max_hp=24;roan.hp=12
	check(g.ai_action(roan).get("reason","")!="roan_retreat","exactly half HP still supports")
	roan.hp=11;roan.position=[12,14];var retreat=g.ai_action(roan)
	check(retreat.reason=="roan_retreat" and str(retreat.target).is_empty(),"below half HP suppresses active attacks")
	check(Support.distance(retreat.destination,Vector2i(6,21))<Support.distance(g.pos(roan),Vector2i(6,21)),"wounded archer moves back toward the landing")
	check(g.RefugeeTactics.evaluate(g,roan,retreat.destination).incoming<=g.RefugeeTactics.evaluate(g,roan,g.pos(roan)).incoming,"retreat does not increase forecast incoming damage")
	roan.hp=12;check(g.ai_action(roan).get("reason","")!="roan_retreat","healing to half resumes support")
	roan.acted=true;check(str(g.ai_action(roan).target).is_empty() and g.ai_action(roan).destination==g.pos(roan),"spent archer cannot gain an extra action")
	roan.acted=false;roan.hp=0;check(g.ai_action(roan).destination==g.pos(roan),"fallen archer cannot move")
	g=fixture(204);var shia=g.find_unit("shia");g.turn=2;check(g.ai_action(shia).destination==g.pos(shia),"Shia's unrelated guard duty remains stationary")
	g=fixture();g.turn=2;g.find_unit("roan").position=[9,20];g.save_path=OUT+"checkpoint.json"
	check(g.save_game(),"turn-two support checkpoint saves")
	var loaded=State.new();loaded.save_path=g.save_path;check(loaded.load_game(),"existing battle resumes under new AI")
	check(loaded.pos(loaded.find_unit("roan"))==g.pos(g.find_unit("roan")) and loaded.find_unit("roan").hp==g.find_unit("roan").hp,"loading retains actual Roan position and HP")
	check(loaded.ai_action(loaded.find_unit("roan"))==g.ai_action(g.find_unit("roan")),"resumed support decision derives from saved turn and formation")
	check(loaded.Rewind.commit(loaded) and loaded.turn==1 and loaded.ai_action(loaded.find_unit("roan")).destination==loaded.pos(loaded.find_unit("roan")),"rewind to turn one restores holding behavior")
	check(loaded.retry_battle() and loaded.turn==1 and not loaded.party.has("roan"),"retry retains original recruitment and first-turn behavior")
	var ui=load("res://scenes/main.tscn").instantiate();ui.game=fixture();root.add_child(ui);await process_frame;ui.set_process(false)
	monster=ui.game.find_unit("F23_e1");var target=ui.game.find_unit("eileen");target.position=[int(monster.position[0])-1,int(monster.position[1])]
	var exchange=ui.game.plan_combat(str(monster.id),str(target.id));check(not exchange.is_empty(),"actual claw combat plans normally")
	var event=exchange.events.filter(func(e):return e.attacker==monster.id)[0];var selected=ui.battle_animation.selection(event)
	check(selected.key.contains("professions-class-11-enemy-battle") and ui.game.Rules.weapon_name(monster,int(event.weapon_index))=="爪击","actual reviewed unarmed animation uses corrected HUD name")
	var report={"checks":checks.size(),"errors":errors,"scope":"Roan portrait aliases, claw/counter labels with original combat profile, turn-two safe rear support, HP threshold, legal movement, saved battle and rewind/retry"}
	var f=FileAccess.open(OUT+"logic.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("F23_ROAN_SUPPORT ",JSON.stringify(report));quit(0 if errors.is_empty() else 1)
