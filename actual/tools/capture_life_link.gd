extends SceneTree
## Native rendering and interaction checks; no user journal or visible window.
const OUT="res://reports/life-link-20261114/"
var checks=[]
var errors=[]
var captures=[]
var vp
var ui
var shell
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
	call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func frame():
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
func fixture():
	ui.set_process(false);ui.audio.stop_all();ui.game.new_game();ui.game.mode="world"
	ui.game.save_path="/private/tmp/life-link-capture/save.json";ui.game.slot_directory="/private/tmp/life-link-capture/slots"
	for id in ["hunapu","daan","otto","lance","fula","lena"]:
		if not ui.game.characters.has(id):continue
		if not ui.game.roster.has(id):ui.game.roster[id]=ui.game._initial_character(id)
		if not ui.game.party.has(id):ui.game.party.append(id)
		for route in ui.game.parties:
			if route!="alm":ui.game.parties[route].erase(id)
	ui.game.parties.alm=ui.game.party.duplicate();ui.game.world_node=2;ui.game.story_events.clear();ui.view="world";ui.busy=false;ui._clear_menu()
	var node=ui.world.nodes["2"];ui.world_actor=Vector2(node.position[0],node.position[1])*16
func capture(name:String):
	ui.queue_redraw();await frame()
	var img=vp.get_texture().get_image();img.save_png(OUT+name+".png")
	check(ui.layout_errors.is_empty(),name+": text and HP stay in content-safe regions "+str(ui.layout_errors))
	var audit=ui.life_link_screen.audit.duplicate(true) if ui.life_link_screen.active() else ui.presentation_audit.duplicate(true)
	captures.append({"name":name,"pixels":[img.get_width(),img.get_height()],"native":ui.get_viewport_rect().size,"audit":audit,"text":ui.text_checks.duplicate(true),"health":ui.health_checks.duplicate(true),"layout_errors":ui.layout_errors.duplicate()})
func tap(id:String):
	var screen=ui.life_link_screen
	for c in screen.layout():
		if c.id==id:
			var local=c.rect.get_center()+ui._canvas_offset()
			if is_instance_valid(shell):
				var touch=shell.game_rect.position+local*shell.pixel_scale;shell._finger(7,touch,true);shell._finger(7,touch,false)
			else:ui._mouse_accept(local)
			return
	check(false,"missing control "+id)
func world_flow(profile:String):
	ui._open_system_menu();check(ui.view=="memory_settings",profile+": original world settings opens")
	check(ui.story_memories.two_columns(),profile+": settings keeps two columns");await capture(profile+"-settings")
	var rows=ui.story_memories.settings_items()
	for i in range(rows.size()):
		if rows[i][2]=="life_link":ui._mouse_accept(ui.story_memories.settings_button(i).get_center()+ui._canvas_offset());break
	check(ui.view=="life_link_settings",profile+": link entry exists only inside settings")
	await capture(profile+"-disabled");tap("choose");check(ui.view=="life_link_settings",profile+": disabled role-link button ignores taps")
	tap("on");check(not ui.game.LifeLink.config(ui.game).enabled,profile+": enabling is staged until pair confirmation")
	tap("choose");tap("unit:hunapu");tap("unit:daan");await capture(profile+"-picker")
	tap("next");check(ui.life_link_screen.page==1 and ui.life_link_screen.chosen==["hunapu","daan"],profile+": paging retains both selected companions")
	await capture(profile+"-picker-page2");tap("prev");check(ui.life_link_screen.page==0,profile+": paging returns to first four companions")
	tap("back");check(not ui.game.LifeLink.config(ui.game).enabled,profile+": picker return discards unconfirmed selection")
	tap("choose");tap("unit:hunapu");tap("unit:daan");tap("confirm")
	check(ui.view=="life_link_settings" and ui.game.LifeLink.config(ui.game).pair==["hunapu","daan"],profile+": one confirmation persists enabled pair without second prompt")
	await capture(profile+"-enabled");ui._cancel();ui._cancel();check(ui.view=="world",profile+": returning restores original world view")
	await capture(profile+"-world")
func battle_fixture():
	check(ui.game.start_battle(101),"native battle starts with configured pair");ui.game.story_events.clear();ui.view="battle";ui.ui_mode="status";ui.status_id="hunapu"
	var a=ui.game.find_unit("hunapu");var b=ui.game.find_unit("daan");a.max_hp=31;a.hp=31;b.max_hp=31;b.hp=31
	a.position=[6,13];b.position=[8,13];var enemy=ui.game.living("enemy")[0];enemy.position=[6,12]
	ui.game.cursor=ui.game.pos(a);ui._focus_battle(ui.game.cursor,true)
func combat_fixture():
	var a=ui.game.find_unit("hunapu");var e=ui.game.living("enemy")[0]
	ui.combat=ui.game.plan_combat(str(e.id),"hunapu");ui.combat_hp={};ui.combat_fades={};ui.combat_poses={};ui.combat_offsets={};ui.combat_message="";ui.combat_shake=0
	for id in [str(e.id),"hunapu"]:
		ui.combat_poses[id]=int(ui._battle_sprite(ui.game.find_unit(id)).sequences.idle[0]);ui.combat_offsets[id]=Vector2.ZERO;ui.combat_hp[id]=int(ui.game.find_unit(id).hp);ui.combat_fades[id]=1.0
	ui.view="combat";ui.battle_animation.reset();ui.busy=true
func battle_flow(profile:String):
	battle_fixture();await capture(profile+"-detail-hunapu")
	ui._mouse_accept(Vector2(40,110)+ui._canvas_offset());check(ui.status_id=="daan",profile+": linked portrait detail opens partner")
	await capture(profile+"-detail-daan");ui._mouse_accept(Vector2(40,110)+ui._canvas_offset());check(ui.status_id=="hunapu",profile+": partner detail reciprocally navigates back")
	ui._cancel();check(ui.view=="battle" and ui.ui_mode=="inspect",profile+": closing detail returns to map without link prompt")
	combat_fixture();await capture(profile+"-combat-before")
	var target=ui.game.find_unit("hunapu");var peer=ui.game.find_unit("daan");var shadow={};var receipt=ui.game.LifeLink.split(ui.game,target,10,shadow)
	var event={"attacker":str(ui.combat.attacker),"defender":"hunapu","hit":true,"critical":false,"damage":5,"hp_before":31,"hp_after":26,"life_link":receipt,"source_hp_before":int(ui.game.find_unit(str(ui.combat.attacker)).hp),"source_hp_after":int(ui.game.find_unit(str(ui.combat.attacker)).hp)}
	ui.instant_mode=true;await ui._contact(event);ui.instant_mode=false
	check(target.hp==26 and peer.hp==26 and ui.combat_hp.hunapu==26 and ui.combat_hp.daan==26,profile+": real contact commits both HP once and animates both to same endpoint")
	await capture(profile+"-combat-after")
	# The same HP tick drives both native gauges, including the two-row 31 HP case.
	ui.combat_life_link=receipt.duplicate();ui.combat_life_link.target="hunapu";ui.combat_life_link.target_before=31;ui.combat_life_link.target_after=26
	for hp in range(31,25,-1):
		ui.combat_hp.hunapu=hp;ui._sync_life_link_hp("hunapu",hp)
		check(ui.combat_hp.daan==hp,profile+": shared HP is synchronized at tick "+str(hp))
	ui.combat_hp.hunapu=29;ui._sync_life_link_hp("hunapu",29);await capture(profile+"-combat-contact")
	# Preserve linked feedback during the existing hero critical cinema too.
	var foe=ui.game.find_unit(str(ui.combat.attacker));ui.combat=ui.game.plan_combat("hunapu",str(foe.id))
	var critical={"attacker":"hunapu","defender":str(foe.id),"hit":true,"critical":true,"hp_before":int(foe.hp),"hp_after":maxi(1,int(foe.hp)-5),"damage":5,"weapon_index":0,"distance":1}
	check(ui.battle_animation.cinema.prepare(critical),profile+": original hero critical program remains available")
	ui.battle_animation.cinema.elapsed=float(ui.battle_animation.cinema.spec.hit)+.12
	await capture(profile+"-critical-hud");ui.battle_animation.cinema.reset()
	# Full source animation pipeline, with a receipt from the actual randomized planner.
	target.hp=31;peer.hp=31;foe.strength=18;foe.skill=30;ui.game.rng_state=1;foe.acted=false
	for seed in range(128):
		ui.game.rng_state=seed;ui.combat=ui.game.plan_combat(str(foe.id),"hunapu")
		var hits=ui.combat.get("events",[]).filter(func(e):return not e.get("life_link",{}).is_empty())
		if hits.is_empty():continue
		ui.battle_animation.reset();ui.instant_mode=true;await ui._animate_strike(hits[0]);ui.instant_mode=false
		check(ui.battle_animation.contact_calls==1 and int(peer.hp)==int(hits[0].life_link.hp_after) and int(ui.combat_hp.daan)==int(peer.hp),profile+": original attack animation commits one linked receipt and finishes both native gauges")
		break
	ui.busy=false
func run():
	DirAccess.make_dir_recursive_absolute(OUT);DirAccess.make_dir_recursive_absolute("/private/tmp/life-link-capture")
	vp=SubViewport.new();vp.size=Vector2i(426,240);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path="/private/tmp/life-link-capture/start.json";ui.game.slot_directory="/private/tmp/life-link-capture/slots";vp.add_child(ui);await frame();fixture()
	await world_flow("pc");await battle_flow("pc")
	# Minimum native width retains complete labels and the same fixed combat HUD.
	for width in [256,326]:
		vp.size=Vector2i(width,240);ui.busy=false;fixture();ui.life_link_screen.open();tap("on");await capture("native-%d-modal"%width);tap("choose");await capture("native-%d-picker"%width)
		ui.life_link_screen.cancel();ui.life_link_screen.cancel();ui.story_memories.open_settings();await capture("native-%d-settings"%width)
	ui.queue_free();vp.queue_free();await process_frame
	for profile in ["wide","compact"]:
		vp=SubViewport.new();vp.size=Vector2i(2556,1179) if profile=="wide" else Vector2i(1334,750);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
		shell=load("res://scenes/phone.tscn").instantiate();shell.journal_directory_override="/private/tmp/life-link-capture/phone-slots";shell.safe_area_override=Rect2(177,0,2202,1116) if profile=="wide" else Rect2(0,0,1334,750);vp.add_child(shell);await frame();shell.set_process(false);ui=shell.game_ui;fixture();shell._layout()
		await world_flow(profile);await battle_flow(profile)
		check(shell.layout_errors.is_empty(),profile+": phone controls have no overlap")
		shell.queue_free();vp.queue_free();await process_frame
	var f=FileAccess.open(OUT+"native-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":errors.is_empty(),"background_guard":true,"checks":checks,"errors":errors,"captures":captures},"  "));f.close()
	print("LIFE_LINK_NATIVE ",checks.size()," ",errors);quit(0 if errors.is_empty() else 1)
