extends SceneTree
const State=preload("res://core/game_state.gd")
const Map=preload("res://core/map_skills.gd")
const Rules=preload("res://core/combat_rules.gd")
const Items=preload("res://core/item_rules.gd")
const Status=preload("res://core/map_skill_status.gd")
var checks=[]
var errors=[]
var ui
var timings=[]
var audio_errors=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func fixture(wall:bool=false):
	var g=State.new();g.save_path="/private/tmp/revenge-profession-map-20261118/checkpoint.json";g.new_game()
	g.stage_id=105;g.battle_data=g.stages[105].duplicate(true);g.world_node=int(g.battle_data.node);g.chapter=1;g.route="alm";g.mode="battle";g.phase="player";g.turn=3
	g.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false};g.story_events=[]
	for y in range(3,int(g.battle_data.map.height)-3):
		for x in range(3,int(g.battle_data.map.width)-3):g.battle_data.map.tiles[y*int(g.battle_data.map.width)+x]=208
	var actor=g._initial_character("otto" if wall else "roan");actor.class_id=22 if wall else 20;actor.side="player";actor.position=[15,20] if wall else [8,20];actor.hp=40;actor.max_hp=40;actor.strength=22 if wall else 16;actor.defence=18 if wall else 10;actor.move=4 if wall else 8;actor.item_id=2 if wall else 22;actor.acted=false;actor.no_experience=true;actor.level=10;Map.clear(actor)
	g.units=[actor];g.selected_id=str(actor.id);g.cursor=Vector2i(15,20);g.move_origin=g.pos(actor)
	var positions=[[16,20],[16,19],[15,19],[17,21],[17,20]] if wall else [[15,20],[15,19],[16,20],[15,21],[14,20],[16,21]]
	for i in range(positions.size()):
		var enemy=g.battle_data.enemies.filter(func(u):return int(u.class_id)==6)[0].duplicate(true);enemy.id="map_target_"+str(i);enemy.name_zh="测试敌兵";enemy.side="enemy";enemy.position=positions[i];enemy.hp=38;enemy.max_hp=38;enemy.strength=30;enemy.speed=0;enemy.defence=[8,6,16,10,18,8][i];enemy.item_id=0;enemy.class_id=6;enemy.acted=false;enemy.erase("story_invulnerable");g.units.append(enemy)
	var ally=g._initial_character("hunapu");ally.side="player";ally.position=[14,20] if wall else [10,20];ally.hp=int(ally.max_hp);ally.acted=false;g.units.append(ally)
	return g
func domain():
	for wall in [false,true]:
		var g=fixture(wall);var a=g.units[0];var center=Vector2i(15,20)
		check(Map.eligible(a),"eligible class "+str(a.class_id));var original=g.units.duplicate(true);var rng=g.rng_state
		var p=Map.preview(g,a.id,center)
		check(p.valid and g.units==original and g.rng_state==rng,"pure forecast "+str(wall))
		check(p.cells.size()==(9 if wall else 5),"confirmed shape "+str(wall))
		if not wall:
			check(p.cells.has(Vector2i(16,20)),"outer arm reaches8")
			check(not p.cells.has(Vector2i(16,21)),"diagonal excluded")
			check(not Map.preview(g,a.id,Vector2i(16,20)).valid,"center beyond7 rejected")
			var ds=p.targets.map(func(h):return h.damage);a.item_id=0
			check(Map.preview(g,a.id,center).targets.map(func(h):return h.damage)==ds,"weapon might ignored")
		var count=0
		for tier in range(3):
			a.acted=false;g.battle_outcome="";g.selected_id=str(a.id)
			for u in g.units:
				if u.side=="enemy":u.hp=38
			var before=int(a.hp);var plan=Map.preview(g,a.id,center);var hp_ally=int(g.find_unit("hunapu").hp)
			var receipt=Map.apply(g,a.id,center);count+=1
			check(receipt.valid and a.map_uses==count and a.acted,"one use/action "+str(wall)+"/"+str(tier))
			check(int(a.hp)==before-([0,5,5] if wall else [0,4,5])[tier],"exact HP cost "+str(wall)+"/"+str(tier))
			check(int(g.find_unit("hunapu").hp)==hp_ally,"friendly safe "+str(wall)+"/"+str(tier))
			for hit in plan.targets:check(int(g.find_unit(hit.id).hp)==int(hit.hp_after),"one hit "+str(wall)+"/"+str(tier)+"/"+str(hit.id))
			var after=g.units.duplicate(true);check(not Map.apply(g,a.id,center).valid and after==g.units,"duplicate confirm refused "+str(wall)+"/"+str(tier))
		if wall:
			check(Status.remaining(a,"map_breach_until_turn",g.turn)==2,"breach2 turns")
		else:
			check(Status.remaining(a,"map_accuracy_until_turn",g.turn)==2,"inaccuracy2 turns")
			check(g.find_unit("map_target_0").has("map_arrow_armour_until_turn"),"centre only armour status")
			check(not g.find_unit("map_target_1").has("map_arrow_armour_until_turn"),"outer no armour status")
			check(int(g.find_unit("map_target_5").hp)==38,"outside safe")
		a.acted=false;check(not Map.apply(g,a.id,center).valid,"fourth use refused "+str(wall))
		var clean=a.duplicate(true);Map.clear(clean);check(not clean.has("map_uses") and not clean.has("map_accuracy_until_turn") and not clean.has("map_breach_until_turn"),"battle reset cleans status "+str(wall))
		g=fixture(wall);a=g.units[0];a.map_uses=1;a.hp=5 if wall else 4;original=g.units.duplicate(true)
		check(not Map.apply(g,a.id,center).valid and g.units==original,"cost cannot kill "+str(wall))
		g=fixture(wall);a=g.units[0];a.map_uses=1;a.hp=6 if wall else 5
		check(Map.apply(g,a.id,center).valid and int(a.hp)==1,"cost may leave1 "+str(wall))
	var g=fixture();var a=g.units[0];var e=g.find_unit("map_target_0");e.class_id=1;e.move=7
	Map.apply(g,a.id,Vector2i(15,20));check(Status.movement_penalty(e)==1 and Status.defence_penalty(e)==0 and Items.movement(e)==6,"mounted centre slows only")
	for cid in [3,5]:
		e={"side":"enemy","class_id":cid};check(not Status.mounted(e),"beast not a horse "+str(cid))
	for cid in [1,4,7,20]:check(Status.mounted({"side":"enemy","class_id":cid}),"enemy mounted class "+str(cid))
	for cid in [3,5]:check(Status.mounted({"side":"player","class_id":cid}),"friendly Pegasus mounted "+str(cid))
	g=fixture();a=g.units[0];e=g.find_unit("map_target_0");e.defence=1;e.item_id=48;e.map_arrow_armour_until_turn=6
	check(Rules.physical_defence(e,a)==3,"debuff applied after equipment")
	e.defence=0;e.item_id=0;check(Rules.physical_defence(e)==0,"effective defence floor0")
	a.map_uses=2;Map.apply(g,a.id,Vector2i(15,20));var baseline=a.duplicate(true);Status.clear(baseline)
	check(Rules.attack_stats(a,e,0).hit==maxi(0,int(Rules.attack_stats(baseline,e,0).hit)-15),"ordinary hit loses15 percentage points")
	g.turn+=1;Status.refresh(g);check(Status.remaining(a,"map_accuracy_until_turn",g.turn)==1,"self countdown1")
	g.turn+=1;Status.refresh(g);check(not a.has("map_accuracy_until_turn"),"self status expires")
func taunt():
	var g=fixture(true);var a=g.units[0];var center=g.pos(a)
	var seed=g.rng_state;var expected=[]
	for i in range(3):expected.append(g.random_bounded(100)<50)
	g.rng_state=seed
	var receipt=Map.apply(g,a.id,center)
	check(receipt.targets.size()==3,"diagonal in square, outside excluded")
	for i in range(3):check(bool(receipt.targets[i].taunted)==bool(expected[i]),"independent stored RNG roll "+str(i))
	var enemy=g.find_unit("map_target_0");enemy.map_taunt_target=str(a.id);enemy.map_taunt_until_turn=g.turn+1;enemy.strength=31;enemy.speed=0;enemy.position=[16,20];a.map_guard_until_turn=g.turn+1;a.hp=40
	var base=enemy.duplicate(true);Status.clear(base);var target=a.duplicate(true);Status.clear(target)
	var normal=Rules.attack_stats(base,target,0).damage
	check(Rules.attack_stats(enemy,a,0).damage==ceili(float(normal)/2),"odd incoming damage rounds up")
	check(not Rules.strike_sequence(enemy,a).has("defender"),"wall does not counter taunted attacker")
	check(Rules.strike_sequence(base,a).has("defender"),"untaunted attacker allows counter")
	check(not g.can_attack(enemy,g.find_unit("hunapu")),"other friend cannot be targeted")
	g.phase="enemy";g.battle_outcome="";var action=g.ai_action(enemy)
	check(str(action.target)==str(a.id) and action.destination==g.pos(enemy),"taunt AI attacks its bound wall")
	var plan=g.plan_combat(enemy.id,a.id)
	check(not plan.is_empty() and plan.events.all(func(ev):return ev.attacker==enemy.id),"planned exchange has no wall counter")
	for ev in plan.events:
		if ev.hit:check(int(ev.damage)==mini(int(ev.hp_before),int(Rules.strike_effect(enemy,a,true,bool(ev.critical)).damage)),"planned half damage "+str(ev.critical))
	enemy.position=[22,20];enemy.acted=false;action=g.ai_action(enemy)
	check(str(action.target) in ["",str(a.id)] and g.reachable(enemy).costs.has(action.destination),"forced movement uses legal graph")
	a.position=[32,20];action=g.ai_action(enemy);check(str(action.target)=="","cannot attack another ally when wall unreachable this turn")
	g.turn+=1;Status.refresh(g);check(not enemy.has("map_taunt_target") and not a.has("map_guard_until_turn"),"taunt and guard expire next player start")
func combat_boundaries():
	var g=fixture(true);var a=g.units[0];var e=g.find_unit("map_target_0");a.hp=52;a.max_hp=52;a.map_guard_until_turn=g.turn+1;a.map_breach_until_turn=g.turn+2
	e.map_taunt_until_turn=g.turn+1;e.map_taunt_target=a.id;e.class_id=10;e.skill=100;e.strength=29;e.speed=0;e.item_id=0;e.position=[16,20];g.battle_outcome=""
	a.progression_traits={"22":"rear"}
	var event={};var raw=0
	for seed in range(255):
		g.rng_state=seed;var exchange=g.plan_combat(e.id,a.id)
		for ev in exchange.get("events",[]):
			if ev.hit and ev.critical:event=ev;break
		if not event.is_empty():break
	check(not event.is_empty(),"critical guarded exchange fixture")
	if not event.is_empty():
		var source=e.duplicate(true);var target=a.duplicate(true);source.weapon_index=int(event.weapon_index);target.trait_initiator=false;target.trait_rear_used=false
		raw=int(Rules.attack_stats(source,target,0).unfatigued_damage)*3
		var modified=g.Traits.damage(source,target,mini(120,raw),1)
		check(int(event.damage)==ceili(modified/2.0),"critical and flat trait applied before half, exactly once")
		check(event.map_guarded,"guard contact receipt is explicitly marked")
	var zero={"move":0,"item_id":0};check(Items.movement(zero)==0,"unaffected stationary units retain zero movement")
	zero.map_arrow_slow_until_turn=g.turn+3;check(Items.movement(zero)==1,"slow uses the confirmed minimum movement one")
	var original=a.duplicate(true);Status.clear(original)
	check(Rules.physical_defence(a)==maxi(0,Rules.physical_defence(original)-4),"third-use breach affects equipped DEF without mutating base")
	var magic=e.duplicate(true);magic.class_id=15;magic.weapon_index=24
	check(Rules.attack_stats(magic,a,0).defender_defence==Rules.attack_stats(magic,original,0).defender_defence,"physical penalties leave magic defence unchanged")
	for wall in [false,true]:
		g=fixture(wall);a=g.units[0];e=g.find_unit("map_target_0");g.units=[a,e];e.character_id=134;e.source_enemy_character_id=134;var rng=g.rng_state
		var protected=Map.apply(g,a.id,g.pos(e))
		check(protected.valid and protected.targets[0].blocked and int(e.hp)==38,"protected boss takes no MAP damage "+str(wall))
		check(Status.entries(g,e).is_empty() and rng==g.rng_state,"protected boss gets no taunt/debuff/roll "+str(wall))
		g=fixture(wall);a=g.units[0];e=g.find_unit("map_target_0");g.units=[a,e];g.turn=4;e.character_id=134;e.source_enemy_character_id=134
		check(not Map.preview(g,a.id,g.pos(e)).targets[0].blocked,"boss vulnerability phase respected "+str(wall))

func persistence():
	var g=State.new();g.save_path="/private/tmp/revenge-profession-map-20261118/save.json";g.new_game();g.world_node=3;g.start_battle(102);g.story_events.clear()
	var a=g.find_unit("hunapu");var e=g.find_unit("M12_boss")
	a.map_uses=3;a.map_guard_until_turn=g.turn+1;a.map_breach_until_turn=g.turn+2;a.map_accuracy_until_turn=g.turn+2
	e.map_taunt_target=a.id;e.map_taunt_until_turn=g.turn+1;Status.apply_arrow(e,g.turn)
	check(g.save_game(),"new MAP status checkpoint validates")
	var loaded=State.new();loaded.save_path=g.save_path
	check(loaded.load_game() and Map.used(loaded.find_unit(a.id))==3 and loaded.find_unit(e.id).get("map_taunt_target","")==a.id,"reload retains count and bound target")
	check(Status.entries(loaded,loaded.find_unit(a.id)).size()==3,"reload retains all concurrent statuses")
	for field in Status.EXPIRIES:
		for value in [-1,"bad",2147483648,1.5]:
			var bad=e.duplicate(true);bad[field]=value;check(not g.SaveValidation._unit(bad,true),"malformed expiry refused "+field+str(value))
	var bad=e.duplicate(true);bad.map_taunt_target=15;check(not g.SaveValidation._unit(bad,true),"malformed forced target refused")
	g.next_phase();check(g.phase=="enemy" and Status.guarded_pair(e,a),"taunt protects full cast enemy phase")
	g.next_phase();check(g.phase=="player" and not Status.guarded_pair(e,a) and not e.has("map_taunt_target"),"taunt and guard expire before next player action")
	check(Status.remaining(a,"map_breach_until_turn",g.turn)==1 and Status.remaining(e,"map_arrow_armour_until_turn",g.turn)==2,"phase countdowns use real player boundaries")
	g.next_phase();g.next_phase();check(Status.defence_penalty(a)==0 and Status.hit_penalty(a)==0 and Status.remaining(e,"map_arrow_armour_until_turn",g.turn)==1,"self penalties end after2, arrow lasts3")
	check(g.Rewind.commit(g) and g.turn==2 and Map.used(g.find_unit(a.id))==3 and Status.defence_penalty(g.find_unit(a.id))==4,"rewind restores previous cost/count/penalties")
	check(g.Rewind.commit(g) and g.turn==1 and Map.used(g.find_unit(a.id))==0 and Status.entries(g,g.find_unit(a.id)).is_empty(),"rewind before use clears new MAP state")
	check(loaded.retry_battle() and Map.used(loaded.find_unit(a.id))==0 and Status.entries(loaded,loaded.find_unit(a.id)).is_empty(),"retry starts a new allowance without penalties")
	a=g.find_unit(a.id);a.map_uses=3;a.map_breach_until_turn=g.turn+2;g.Inventory._persist_participants(g)
	check(not g.roster[a.id].has("map_uses") and not g.roster[a.id].has("map_breach_until_turn"),"battle status never leaks into permanent roster")
	g=fixture(true);a=g.units[0];e=g.find_unit("map_target_0");e.map_taunt_target=a.id;e.map_taunt_until_turn=g.turn+1;a.hp=0;Status.refresh(g)
	check(not e.has("map_taunt_target"),"caster death releases bound enemies")
	g=fixture();e=g.find_unit("map_target_0");Status.apply_arrow(e,g.turn);g.turn+=1;Status.apply_arrow(e,g.turn)
	check(Status.defence_penalty(e)==1 and Status.remaining(e,"map_arrow_armour_until_turn",g.turn)==3,"reapplication refreshes without stacking")
func interface():
	ui=load("res://scenes/main.tscn").instantiate();root.add_child(ui);await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
	ui.audio.playback_failed.connect(func(key,reason):audio_errors.append([key,reason]))
	for wall in [false,true]:
		ui.game=fixture(wall);ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui._clear_menu()
		ui._unit_action_menu();check(ui.menu_actions.has("map:choose"),"class MAP entry in action menu "+str(wall))
		ui._menu_action("map:choose","unit_action");check(ui.ui_mode=="map_target","class MAP targeting opens "+str(wall))
		var before=ui.game.units.duplicate(true);ui._cancel();check(before==ui.game.units and ui.ui_mode=="action","cancel is free "+str(wall))
		ui._clear_menu();var g=ui.game;var a=g.units[0];g.selected_id=a.id;g.cursor=Vector2i(15,20);ui._focus_battle(g.pos(a),true)
		var receipt=Map.apply(g,a.id,g.cursor);var p=ui.hero_map_animation;p.prepare(receipt)
		for t in [0.,.04,.33,.48,1.0,1.78,1.9,2.48,2.6]:p._step(t)
		check(p.audit.contacts.size()==receipt.targets.size(),"one timed visual contact per target "+str(wall))
		for cue in p.spec.sounds:
			var path=str(cue[1]);path=path if path.begins_with("res://") else p.Profession.ROOT+path
			var stream=load(path);check(stream is AudioStream and stream.get_length()>0,"sound resource loads "+path)
		if not wall:
			for offset in [Vector2i(7,0),Vector2i(-7,0),Vector2i(0,-7),Vector2i(0,7),Vector2i(1,0),Vector2i(3,-4)]:
				p.receipt.center=[g.pos(a).x+offset.x,g.pos(a).y+offset.y];p.Profession.prepare(p)
				var h={"position":p.receipt.center};var first=p.Profession.flight(p,h,.48);var last=p.Profession.flight(p,h,1.78)
				check(first.velocity.y<0 and last.velocity.y>0,"parabola leaves upward and falls into target "+str(offset))
				check(last.point.distance_to(Vector2(h.position[0],h.position[1])*16+Vector2(8,4)-ui.battle_camera)<.001,"parabola exact endpoint "+str(offset))
				check(p.profession_context.aim_error<=3,"bow direction matches initial velocity "+str(offset))
		p.reset();check(ui.map_actor_alpha.is_empty(),"actor visibility restored "+str(wall))
		ui.game=fixture(wall);g=ui.game;a=g.units[0];ui.instant_mode=false;ui.animation_speed=1.;g.cursor=Vector2i(15,20);g.selected_id=a.id
		var start=Time.get_ticks_usec();await ui._play_map_skill();var seconds=(Time.get_ticks_usec()-start)/1000000.;var expected=1.3 if wall else 2.6
		timings.append({"case":"bastion" if wall else "cross_rain","seconds":seconds})
		check(seconds>=expected-.03 and seconds<expected+.18,"real playback duration has no extra waits "+str(wall))
		check(not ui.busy and not ui.hero_map_animation.active and ui.map_actor_alpha.is_empty(),"playback returns control and restores actors "+str(wall))
		ui.instant_mode=true;ui.view="battle";ui.busy=false;ui._clear_menu();ui.game=fixture(wall);g=ui.game;a=g.units[0];a.map_breach_until_turn=g.turn+2;ui.ui_mode="status";ui.status_id=a.id;ui.map_status_detail_page=-1
		ui._accept();check(ui.map_status_detail_page==0,"confirm opens timed status inspection")
		ui._cancel();check(ui.map_status_detail_page==-1 and ui.ui_mode=="status","cancel returns from status explanation")
	check(audio_errors.is_empty(),"new MAP cues play without load/playback failures")
	ui.hero_map_animation.reset();ui.audio.stop_all()
	ui.story_intro.ui=null;ui.story_intro=null
	ui.equipment_screen.art.ui=null;ui.equipment_screen.art=null;ui.equipment_screen.ui=null;ui.equipment_screen=null
	ui.journey.art.ui=null;ui.journey.art=null;ui.journey.ui=null;ui.journey=null
	ui.life_link_screen.art.ui=null;ui.life_link_screen.art=null;ui.life_link_screen.ui=null;ui.life_link_screen=null
	ui.queue_free();ui=null;await process_frame;await process_frame
func run():
	DirAccess.make_dir_recursive_absolute("/private/tmp/revenge-profession-map-20261118")
	domain();taunt();combat_boundaries();persistence();await interface()
	var out=FileAccess.open("res://reports/profession-map-20261118/domain.json",FileAccess.WRITE);out.store_string(JSON.stringify({"passed":errors.is_empty(),"count":checks.size(),"checks":checks,"errors":errors,"timings":timings,"audio_errors":audio_errors},"  "));out.close()
	print("PROFESSION_MAP_DOMAIN ",checks.size()," errors=",errors.size());quit(0 if errors.is_empty() else 1)
