extends SceneTree
const State=preload("res://core/game_state.gd")
const SOURCE="res://reports/chapter3-redesign-20261022/play/continuous-verified/continuous-verified-F32-deployment.json"
const OUT="/Users/gcc/gaocc/project/revenge-memories/officialWebsite/source/phantom-20261113/"
const FRAMES="/private/tmp/website-phantom-pc-frames/"
var ui
var vp
var recording=false
var clock=0.0
var frame=0
var rank_id=1
var errors=[]
var records=[]
var shots=[]
var cues=[]
var spotted={}
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
	call_deferred("run")
func picture(path:String):
	ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	for e in ui.layout_errors:
		if not errors.has(str(e)):errors.append(str(e))
	vp.get_texture().get_image().save_png(path)
func still(key:String):
	await picture(OUT+key+".png");shots.append({"id":key,"pixels":[1278,720]})
func record_wait(seconds:float):
	var fx=ui.map_effects
	if fx._active:
		var tick=roundi((fx._review_time+.08)*fx.FPS)
		var family="phantom-charge" if tick==0 else "phantom-resolve" if tick==18 else ""
		var key=str(fx._cell)+family
		if not family.is_empty() and not spotted.has(key):
			spotted[key]=true;cues.append({"key":family,"at":clock,"gain":.67 if tick==0 else .88,"path":fx.ReviewFx.data().audio.get(family,"")})
	clock+=seconds
	while frame<floori(clock*30+.00001):
		ui.elapsed=frame/30.
		await picture(FRAMES+"rank-"+str(rank_id)+"/frame-%04d.png"%frame)
		if fx._active and fx._review_time>=.2 and not spotted.has("impact"):
			spotted.impact=true;await still("rank-"+str(rank_id)+"-summoning")
		frame+=1
func run():
	DirAccess.make_dir_recursive_absolute(OUT);DirAccess.make_dir_recursive_absolute(FRAMES)
	var source_hash=FileAccess.get_sha256(SOURCE)
	vp=SubViewport.new();vp.size=Vector2i(1278,720);vp.size_2d_override=Vector2i(426,240);vp.size_2d_override_stretch=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	ui=load("res://scenes/main.tscn").instantiate();ui.set_script(load("/Users/gcc/gaocc/project/revenge-memories/officialWebsite/tools/phantom_capture_ui.gd"));ui.website_recorder=self;vp.add_child(ui);await process_frame
	ui.set_process(false);ui.set_physics_process(false);ui.audio.stop_all()
	var professions=[]
	for progress in [0,6,12]:
		ui.battle_animation.reset();ui.map_effects.reset();ui.game=State.new();ui.game.save_path=SOURCE
		if not ui.game.load_game():errors.append("Checkpoint load failed");break
		ui.game.save_path="/private/tmp/website-phantom-journal.json";ui.game.slot_directory="/private/tmp/website-phantom-slots"
		if not ui.game.retry_battle():errors.append("Checkpoint retry failed");break
		var g=ui.game;var caster=g.find_unit("mireille")
		g.story_events.clear();g.flags.erase("active_plot");g.flags.phantom_training={"mireille":progress};g.flags.phantom_maps={}
		g.selected_id=caster.id;g.cursor=g.pos(caster);caster.acted=false
		ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.batch_running=false;ui.instant_mode=false;ui.phase_time=0;ui.notice_time=0;ui._clear_menu();ui.layout_errors.clear()
		ui._focus_battle(g.cursor,true);ui._menu_action("magic","unit")
		for i in range(ui.menu_actions.size()):
			if ui.menu_actions[i]=="spell:45":ui.menu_selected=i
		rank_id=g.Phantoms.rank(g,caster);await still("rank-"+str(rank_id)+"-spell")
		ui._clear_menu();ui.busy=true;clock=0;frame=0;cues=[];spotted={}
		DirAccess.make_dir_recursive_absolute(FRAMES+"rank-"+str(rank_id))
		recording=true;await record_wait(.6)
		var hp=int(caster.hp);var result=g.use_support(caster.id,45)
		if result.is_empty():errors.append("Native spell rejected rank "+str(rank_id));break
		await ui._map_spell_feedback(caster,result)
		ui.ui_mode="inspect";ui.busy=true;ui._focus_battle(g.pos(caster),true)
		await record_wait(1.2);recording=false
		await still("rank-"+str(rank_id)+"-formation")
		var summoned=result.spawned.map(func(id):return g.find_unit(id))
		if summoned.size()!=rank_id*2 or int(caster.hp)!=hp-10 or not summoned.all(func(u):return u.acted and not u.controllable):errors.append("Spell invariants failed rank "+str(rank_id))
		records.append({"rank":rank_id,"frames":frame,"seconds":frame/30.,"count":summoned.size(),"classes":summoned.map(func(u):return u.class_id),"hp_before":hp,"hp_after":caster.hp,"newborn_wait":summoned.all(func(u):return u.acted),"audio":cues.duplicate(true),"stage":"F32","progress_fixture":progress,"spell_info":ui.SpellInfo.describe(g,caster,45)})
		if rank_id==3:
			for cid in g.Phantoms.pool(3):
				var phantom=g.Phantoms.body(g,caster,cid);phantom.id="portrait-preview";phantom.position=caster.position.duplicate();phantom.phantom_slot=0
				var face=ui._unit_portrait(phantom)
				professions.append({"class_id":cid,"name_zh":str(g.catalog.classes[str(cid)].name_zh),"portrait":face.get("path",""),"minimum_rank":1 if g.Phantoms.BASIC.has(cid) else 2 if g.Phantoms.ADVANCED.has(cid) else 3})
		print("PHANTOM_PC_CAPTURE rank=",rank_id," frames=",frame," count=",summoned.size()," cues=",cues.size())
	if source_hash!=FileAccess.get_sha256(SOURCE):errors.append("Source checkpoint changed")
	var report={"passed":errors.is_empty(),"errors":errors,"background_guard":true,"source_unchanged":source_hash==FileAccess.get_sha256(SOURCE),"viewport":[1278,720],"records":records,"shots":shots,"professions":professions,"scope":"Fresh production PC viewport; genuine learned-spell F32 checkpoint; isolated rank-progress fixtures. Native spell cast and native map feedback with deterministic 30fps wait adapter. No game source changes or user saves."}
	var f=FileAccess.open(OUT+"capture.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
	print("PHANTOM_PC_ERRORS ",errors);ui.audio.stop_all();ui.queue_free();await process_frame;vp.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)
