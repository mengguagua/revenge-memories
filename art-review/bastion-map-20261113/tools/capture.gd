extends SceneTree
## Design-only directed fixtures, current game terrain and accepted class-22 maps.
const OUT="/Users/gcc/gaocc/project/revenge-memories/art-review/bastion-map-20261113/"
const Progression=preload("res://core/unit_progression.gd")
const Items=preload("res://core/item_rules.gd")
const Rules=preload("res://core/combat_rules.gd")
var vp
var phone
var ui
var errors=[]
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
	call_deferred("run")
func picture(name:String):
	ui.queue_redraw();phone._sync_controls();phone.queue_redraw()
	for n in range(3):await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OUT+"source/"+name+".png")
	for e in ui.layout_errors+phone.layout_errors:
		if not errors.has(str(e)):errors.append(str(e))
func run():
	DirAccess.make_dir_recursive_absolute("/private/tmp/revenge-bastion-map-20261113/slots")
	vp=SubViewport.new();vp.size=Vector2i(1280,592);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(89,0,1102,558);phone.journal_directory_override="/private/tmp/revenge-bastion-map-20261113/slots";vp.add_child(phone);await process_frame
	ui=phone.game_ui;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
	var g=ui.game;g.new_game();g.save_path="/private/tmp/revenge-bastion-map-20261113/unused.json"
	g.stage_id=105;g.world_node=int(g.stages[105].node);g.battle_data=g.stages[105].duplicate(true);g.chapter=1;g.route="alm";g.mode="battle"
	g.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false};g.ChapterTwo.initialize(g);g.story_events.clear()
	var actor=g._initial_character("otto");actor.level=7
	var first=Progression.promote(actor,2);assert(first.valid);actor=first.unit;actor.level=10
	var last=Progression.promote(actor,22);assert(last.valid);actor=last.unit;actor.side="player";actor.acted=false;actor.item_id=2
	var friend=g._initial_character("hunapu");friend.side="player";friend.acted=false
	var preferred=Vector2i(16,22);var center=preferred;var best=INF
	for y in range(5,int(g.battle_data.map.height)-6):
		for x in range(5,int(g.battle_data.map.width)-6):
			var candidate=Vector2i(x,y);var valid=true
			for dy in range(-2,3):
				for dx in range(-2,4):
					if g.movement_cost(actor,candidate+Vector2i(dx,dy))!=1:valid=false
			if valid and candidate.distance_squared_to(preferred)<best:best=candidate.distance_squared_to(preferred);center=candidate
	var offsets=[Vector2i(0,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(-1,0),Vector2i(2,1)]
	actor.position=[center.x,center.y];friend.position=[center.x,center.y+1]
	var units=[actor,friend];var template=g.battle_data.enemies.filter(func(u):return int(u.class_id)==6)[0]
	for i in range(offsets.size()):
		var enemy=template.duplicate(true);enemy.id="design_enemy_"+str(i);enemy.side="enemy";enemy.acted=false;enemy.position=[center.x+offsets[i].x,center.y+offsets[i].y];enemy.item_id=0
		# A labelled numerical stress fixture makes halving readable even against
		# a promoted high-DEF tank. These are not proposed campaign enemy buffs.
		enemy.strength=int(actor.defence)+12;enemy.defence=[13,16,15,18,13][i];enemy.hp=38;enemy.max_hp=38;enemy.class_id=6;enemy.name_zh="演示敌兵";units.append(enemy)
	g.units=units;g.party=[actor.id,friend.id];g.phase="player";g.turn=3;g.selected_id="";g.cursor=center
	ui.view="battle";ui.ui_mode="whole_capture";ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui.elapsed=0.;ui._clear_menu();ui._focus_battle(center,true)
	await picture("runtime")
	var cast_sprite=ui._map_unit_sprite(actor).duplicate(true);var center_screen=ui._battle_cell_screen(center)
	var stats=ui.StatusStats.stats(actor);var members=[]
	for unit in units:
		var cell=ui._battle_cell_screen(g.pos(unit));members.append({"unit":unit.duplicate(true),"cell":[cell.x,cell.y],"sprite":ui._map_unit_sprite(unit).duplicate(true)})
	var job={"stage":105,"code":g.battle_data.code,"name":g.battle_data.name_zh,"members":members,"center":[center.x,center.y],"center_cell":[center_screen.x,center_screen.y],"stats":stats,"weapon":Items.weapon_profile(actor,Rules.weapon_index(actor)),"actor_sprite":cast_sprite,"canvas_offset":[ui._canvas_offset().x,ui._canvas_offset().y],"game_rect":[phone.game_rect.position.x,phone.game_rect.position.y,phone.game_rect.size.x,phone.game_rect.size.y],"pixel_scale":phone.pixel_scale,"guard":true,"errors":errors,"scope":"Art design only. Unchanged current game terrain and map bodies, promoted Otto via actual promotion minima. Enemy stats explicitly directed for readable halving, not campaign balance. No new skill logic, AI, save writes or phone install."}
	ui.ui_mode="inspect";await picture("detail-current")
	ui.ui_mode="whole_capture";g.units=[];await picture("terrain")
	var f=FileAccess.open(OUT+"source/runtime.json",FileAccess.WRITE);f.store_string(JSON.stringify(job,"  "));f.close()
	ui.audio.stop_all();ui.story_intro.ui=null;ui.story_intro=null
	ui.equipment_screen.art.ui=null;ui.equipment_screen.art=null;ui.equipment_screen.ui=null;ui.equipment_screen=null
	ui.journey.art.ui=null;ui.journey.art=null;ui.journey.ui=null;ui.journey=null
	phone.queue_free();await process_frame;vp.queue_free();await process_frame
	print("BASTION_DESIGN_CAPTURE ",center," stats=",stats," errors=",errors);quit(0 if errors.is_empty() else 1)
