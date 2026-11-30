extends SceneTree
## Directed fixtures, production gameplay and production renderer; no device installation.
const OUT="/Users/gcc/gaocc/project/revenge-memories/art-review/profession-map-integration-20261118/"
const Map=preload("res://core/map_skills.gd")
const Status=preload("res://core/map_skill_status.gd")
var vp
var phone
var ui
var errors=[]
var audits=[]
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
	call_deferred("run")
func picture(name:String,frames:int=2):
	ui.queue_redraw();phone._sync_controls();phone.queue_redraw()
	for n in range(frames):await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OUT+"source/"+name+".png")
	for e in ui.layout_errors+phone.layout_errors:
		if not errors.has(str(e)):errors.append(str(e))
func fixture(wall:bool=false,mounted:bool=false):
	ui.hero_map_animation.reset();ui.map_status_detail_page=-1;ui._clear_menu();ui.audio.stop_all()
	var g=ui.game;g.new_game();g.save_path="/private/tmp/revenge-profession-map-capture/unused.json";g.stage_id=105;g.world_node=int(g.stages[105].node);g.battle_data=g.stages[105].duplicate(true);g.chapter=1;g.route="alm";g.mode="battle";g.phase="player";g.turn=3;g.rng_state=17
	g.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false};g.story_events.clear();g.battle_outcome=""
	var a=g._initial_character("otto" if wall else "roan");a.class_id=22 if wall else 20;a.side="player";a.position=[16,21] if wall else [9,21];a.hp=40;a.max_hp=40;a.strength=22 if wall else 16;a.defence=18 if wall else 10;a.item_id=2 if wall else 22;a.acted=false;a.no_experience=true;Map.clear(a)
	var offsets=[Vector2i(0,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(-1,0),Vector2i(2,1)] if wall else [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i(1,1)]
	var units=[a];var template=g.battle_data.enemies.filter(func(u):return int(u.class_id)==6)[0]
	for i in range(offsets.size()):
		var e=template.duplicate(true);e.id="capture_enemy_"+str(i);e.name_zh="演示敌兵";e.side="enemy";e.acted=false;e.position=[16+offsets[i].x,21+offsets[i].y];e.hp=38;e.max_hp=38;e.strength=31;e.defence=[8,6,16,10,18,8][i];e.item_id=0;e.class_id=1 if i==0 and mounted else 6;e.no_experience=true;units.append(e)
	var friend=g._initial_character("hunapu");friend.side="player";friend.position=[16,22] if wall else [10,21];friend.acted=false;units.append(friend)
	g.units=units;g.party=[a.id,friend.id];g.selected_id=a.id;g.cursor=Vector2i(16,21);g.move_origin=g.pos(a)
	ui.view="battle";ui.ui_mode="whole_capture";ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui.elapsed=0;ui.instant_mode=true;ui._focus_battle(Vector2i(13,21),true)
	return a
func run():
	DirAccess.make_dir_recursive_absolute("/private/tmp/revenge-profession-map-capture/slots")
	vp=SubViewport.new();vp.size=Vector2i(1280,592);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(89,0,1102,558);phone.journal_directory_override="/private/tmp/revenge-profession-map-capture/slots";vp.add_child(phone);await process_frame
	ui=phone.game_ui;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
	for wall in [true,false]:
		var key="bastion" if wall else "cross_rain";var a=fixture(wall);var g=ui.game
		ui._unit_action_menu();await picture(key+"-menu");ui._choose_map_skill();g.cursor=g.pos(a) if wall else Vector2i(16,21);ui._refresh_map_forecast();await picture(key+"-forecast")
		a.map_uses=2;ui._refresh_map_forecast();await picture(key+"-cost3");ui._clear_menu();ui.ui_mode="whole_capture"
		var receipt=Map.apply(g,a.id,g.cursor,Vector2i.RIGHT);assert(receipt.valid);ui.hero_map_animation.prepare(receipt)
		var frames=roundi(ui.hero_map_animation.duration()*30)
		for i in range(frames+1):
			ui.hero_map_animation._step(i/30.);await picture(key+"-"+str(i).pad_zeros(3),1)
		audits.append(ui.hero_map_animation.audit.duplicate(true));ui.hero_map_animation.reset();ui.ui_mode="status";ui.status_id=a.id;await picture(key+"-self-status")
		ui.map_status_detail_page=0;await picture(key+"-self-details");ui.map_status_detail_page=-1
		var target=g.units.filter(func(u):return u.side=="enemy" and Status.entries(g,u).size()>0)[0];ui.status_id=target.id;await picture(key+"-enemy-status");ui.map_status_detail_page=0;await picture(key+"-enemy-details");ui.map_status_detail_page=-1
		ui.ui_mode="whole_capture";await picture(key+"-after-map")
		if wall:
			g.battle_outcome="";target.position=[16,20];var attack=g.plan_combat(target.id,a.id)
			if not attack.is_empty():
				ui.combat=attack;ui.view="combat";ui.battle_animation._map_guard={"started":Time.get_ticks_usec(),"at":ui.battle_animation.origin(a,attack)+Vector2(-16,-27),"flip":false};ui.combat_message="镇阵减伤 · 不反击";await picture("bastion-guard-contact")
	var a=fixture(false,true);var g=ui.game;var receipt=Map.apply(g,a.id,Vector2i(16,21));ui.hero_map_animation.prepare(receipt);ui.hero_map_animation._step(2.05);await picture("cross-rain-mounted-impact");ui.hero_map_animation.reset();ui.ui_mode="status";ui.status_id=g.units[1].id;await picture("cross-rain-slow-status");ui.map_status_detail_page=0;await picture("cross-rain-slow-details");ui.map_status_detail_page=-1
	# Opposite, steep and short legal aim directions use the same production ballistic function.
	for delta in [Vector2i(-7,0),Vector2i(0,-7),Vector2i(0,7),Vector2i(1,0)]:
		a=fixture(false);g=ui.game;a.position=[int(g.battle_data.map.width)/2,int(g.battle_data.map.height)/2];var center=g.pos(a)+delta;g.units[1].position=[center.x,center.y];g.units=g.units.filter(func(u):return u.id==a.id or u.id==g.units[1].id)
		receipt=Map.apply(g,a.id,center);assert(receipt.valid);ui._focus_battle(g.pos(a)+delta/2,true);ui.hero_map_animation.prepare(receipt);ui.hero_map_animation._step(.45);await picture("aim-"+str(delta.x)+"-"+str(delta.y));ui.hero_map_animation.reset()
	# Narrower phone capture verifies the status/forecast content-safe regions.
	vp.size=Vector2i(844,390);phone.safe_area_override=Rect2(47,0,750,369);await process_frame
	a=fixture(false);a.map_uses=2;ui._choose_map_skill();g.cursor=Vector2i(16,21);ui._refresh_map_forecast();await picture("phone-cross-cost3")
	ui._clear_menu();receipt=Map.apply(g,a.id,g.cursor);ui.ui_mode="status";ui.status_id=g.units[1].id;await picture("phone-centre-status");ui.map_status_detail_page=0;await picture("phone-centre-details")
	var f=FileAccess.open(OUT+"source/verification.json",FileAccess.WRITE);f.store_string(JSON.stringify({"source":"Godot production code, guarded offscreen desktop viewport; directed enemy stat fixtures, not iPhone capture","errors":errors,"animation_audits":audits,"dimensions":[[1280,592],[844,390]],"timing_owner":"presentation only, each receipt committed once before render"},"  "));f.close()
	ui.hero_map_animation.reset();ui.audio.stop_all();phone.queue_free();await process_frame;vp.queue_free();await process_frame
	print("PROFESSION_MAP_CAPTURE errors=",errors);quit(0 if errors.is_empty() else 1)
