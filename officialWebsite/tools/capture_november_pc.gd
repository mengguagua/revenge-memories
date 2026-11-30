extends SceneTree
## Current production PC renderer, isolated deterministic presentation fixtures.
const OUT="/Users/gcc/gaocc/project/revenge-memories/officialWebsite/source/november-20261118/"
const FRAMES="/private/tmp/website-november-pc-frames/"
const State=preload("res://core/game_state.gd")
var ui
var vp
var errors=[]
var shots=[]
var movies=[]
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
	call_deferred("run")
func fresh(code:String):
	ui.battle_animation.reset();ui.game=State.new();ui.game.new_game()
	ui.game.save_path="/private/tmp/website-november-journal.json";ui.game.slot_directory="/private/tmp/website-november-slots"
	for id in ui.game.stages:
		if str(ui.game.stages[id].get("code",""))==code:
			ui.game.stage_id=int(id);ui.game.battle_data=ui.game.stages[id].duplicate(true);break
	ui.game.chapter=int(ui.game.stage_id/100);ui.game.mode="battle"
	ui.game.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false}
	ui.game.ChapterTwo.initialize(ui.game)
	if ui.game.chapter==4:ui.game.ChapterFour.initialize(ui.game)
	ui.game.units=[]
	for e in ui.game.battle_data.get("enemies",[]):
		var unit=e.duplicate(true);unit.side="enemy";ui.game.Mechanical.prepare(unit);ui.game.units.append(unit)
	ui.game.story_events.clear();ui.game.flags.erase("active_plot");ui.game.battle_outcome=""
	ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.instant_mode=true;ui.notice_time=0;ui.phase_time=0;ui._clear_menu()
	ui.combat.clear();ui.combat_poses.clear();ui.combat_hp.clear();ui.combat_offsets.clear();ui.combat_fades.clear();ui.layout_errors.clear()
	ui.combat_hit_time=0;ui.combat_hit_id="";ui.combat_shake=0
func picture(path:String):
	ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	for e in ui.layout_errors:
		if not errors.has(str(e)):errors.append(str(e))
	vp.get_texture().get_image().save_png(path)
func still(key:String):
	await picture(OUT+key+".png");shots.append({"id":key,"pixels":[1278,720],"layout_errors":ui.layout_errors.duplicate()})
func setup_combat(hero:Dictionary,target:Dictionary,weapon:int,distance:int,enemy_attacks:bool=false)->Dictionary:
	hero.side="player";hero.position=[4,4];hero.hp=60;hero.max_hp=60;hero.no_experience=true
	target.side="enemy";target.position=[4+distance,4];target.hp=60;target.max_hp=60;target.no_experience=true
	ui.game.units=[hero,target]
	var actor=target if enemy_attacks else hero;var defender=hero if enemy_attacks else target
	if not enemy_attacks:actor.weapon_index=weapon
	ui.combat={"attacker":actor.id,"defender":defender.id,"distance":distance,"initiative_side":"enemy" if enemy_attacks else "player"}
	ui.view="combat";ui.busy=true;ui.combat_message=""
	for u in ui.game.units:
		ui.combat_hp[u.id]=60;ui.combat_poses[u.id]=int(ui.battle_animation.sprite(u).sequences.idle[0]);ui.combat_offsets[u.id]=Vector2.ZERO;ui.combat_fades[u.id]=1.0
	var context=ui.game.Rules.attack_context(actor,distance)
	var stats=ui.game.Rules.attack_stats(context,defender,ui.game.terrain_avoid(ui.game.pos(defender)))
	var damage=int(stats.damage);var cost=int(stats.hp_cost)
	ui.combat.stats={actor.id:stats};ui.combat_hp[actor.id]=60-cost
	return {"attacker":actor.id,"defender":defender.id,"weapon_index":weapon,"distance":distance,"hit":true,"critical":false,"damage":damage,"hp_before":60,"hp_after":60-damage,"source_hp_before":60,"source_hp_after":60-cost,"hp_cost":cost}
func record_attack(key:String,event:Dictionary,movie:String,offset:int)->int:
	var anim=ui.battle_animation;var chosen=anim.selection(event)
	if chosen.kind!="source":errors.append("Missing native sequence "+key);return 0
	var variant:Dictionary=chosen.variant;var fps=float(variant.get("native_fps",60.0988));var hit=float(variant.contact_tick)/fps
	anim.active_event=event.duplicate(false)
	anim.xsxb.prepare(actor_for(event),event,chosen)
	var recipe=anim.ReviewFx.puppet_plan(str(chosen.puppet_fx),variant) if chosen.has("puppet_fx") else anim.ReviewFx.battle_plan(str(chosen.key),event)
	var actor=ui.game.find_unit(event.attacker);var target=ui.game.find_unit(event.defender)
	recipe=anim.xsxb.filtered_recipe(recipe)
	anim.review_fx.prepare(recipe,event,anim.origin(actor,ui.combat),anim.origin(target,ui.combat))
	var duration=maxf(float(variant.frames.size())/fps,hit+float(recipe.get("end",0)))+.15
	var count=ceili(duration*30);var folder=FRAMES+movie+"/";DirAccess.make_dir_recursive_absolute(folder)
	var contacted=false;var snap_done=false;var arc_frames=0
	for frame in range(count):
		var time=frame/30.;ui.elapsed=time;ui.combat_hit_time=maxf(0,.5-(time-hit)) if contacted else 0
		var tick=mini(variant.frames.size()-1,floori(time*fps))
		anim.show_frame(event,tick)
		if not contacted and time>=hit:
			contacted=true;await anim._contact(event);anim.review_fx.contact();anim._review_contact(event)
		if time<hit:anim.review_fx.source_tick(tick,int(variant.contact_tick))
		else:
			anim.review_fx.seek(time-hit,false)
			var graphic=anim.sprite(target);var reaction={}
			if ui.game.Mechanical.is_puppet(target):reaction=anim.MechanicalArt.reaction(target,"hit",anim.origin(target,ui.combat),anim._left(target,ui.combat))
			else:
				var reaction_key=str(graphic.get("reviewed_reactions",{}).get("hit",""))
				if not reaction_key.is_empty():reaction=anim.Reviewed.variant(reaction_key)
			if not reaction.is_empty():
				var rt=floori((time-hit)*float(reaction.native_fps))
				anim._reaction_actor=str(target.id) if rt<reaction.frames.size() else ""
				anim._reaction_frame=reaction.frames[rt] if rt<reaction.frames.size() else {}
		ui.instant_mode=false
		anim.xsxb.refresh()
		if anim.xsxb.registration.any(func(item):return not item.is_empty()):arc_frames+=1
		await picture(folder+"frame-%04d.png"%(offset+frame))
		if not snap_done and (arc_frames==3 if anim.xsxb.enabled else time>=hit+.13):
			snap_done=true;await still(key+"-impact")
		ui.instant_mode=true
	var audio=[]
	for cue in recipe.get("audio",[]):
		audio.append({"path":anim.ReviewFx.data().audio.get(cue.key,""),"at":offset/30.+hit+float(cue.time),"gain":float(cue.gain),"duration":float(cue.duration)})
	movies.append({"id":key,"movie":movie,"frames":count,"offset":offset,"seconds":count/30.,"hit":hit,"contact_count":anim.contact_calls,"target_hp":target.hp,"expected_hp":event.hp_after,"damage":event.damage,"native_sequence":chosen.key,"slash_profile":anim.xsxb.profile,"visible_arc_frames":arc_frames,"audio":audio})
	print("LATEST_ATTACK ",key," frames=",count," contacts=",anim.contact_calls)
	return count
func actor_for(event:Dictionary)->Dictionary:return ui.game.find_unit(str(event.attacker))
func run():
	DirAccess.make_dir_recursive_absolute(OUT);DirAccess.make_dir_recursive_absolute(FRAMES)
	vp=SubViewport.new();vp.size=Vector2i(1278,720);vp.size_2d_override=Vector2i(426,240);vp.size_2d_override_stretch=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	ui=load("res://scenes/main.tscn").instantiate();vp.add_child(ui);await process_frame
	ui.set_process(false);ui.set_physics_process(false);ui.audio.stop_all()
	await capture_memory()
	await capture_link()
	await capture_promotion()
	await capture_healing()
	var offsets={"attack":0,"slash":0}
	for job in [["bow","hunapu",1,2,"attack"],["fire","eileen",23,2,"attack"],["thunder","eileen",24,2,"attack"],["dawn","hunapu",0,1,"slash"],["light","eileen",0,1,"slash"],["silver","german",0,1,"slash"]]:
		fresh("M11")
		var hero=ui.game.characters[job[1]].duplicate(true)
		if job[0] in ["bow","dawn","light"]:ui.game.HeroProfessions.apply(hero)
		if job[0]=="bow":hero.item_id=22
		if job[0]=="silver":hero.class_id=10;hero.item_id=0
		var target={}
		for battle in ui.game.stages.values():
			for e in battle.get("enemies",[]):
				if int(e.class_id)==1:target=e.duplicate(true);break
			if not target.is_empty():break
		var movie=str(job[4]);var event=setup_combat(hero,target,job[2],job[3])
		offsets[movie]+=await record_attack(movie+"-"+job[0],event,movie,offsets[movie])
		if movie=="slash" and int(movies.back().visible_arc_frames)==0:errors.append("No visible sword trail "+job[0])
		write_report()
	write_report()
	print("NOVEMBER_CAPTURE ",shots.size()," stills ",movies.size()," segments; errors=",errors)
	ui.audio.stop_all();ui.queue_free();await process_frame;vp.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)

func write_report():
	var f=FileAccess.open(OUT+"capture.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"passed":errors.is_empty(),"errors":errors,"background_guard":true,"shots":shots,"movies":movies}, "  "))

func capture_memory():
	var source="res://reports/full-playtest-20261023/ch5/current/current-ending-complete.json"
	var source_hash=FileAccess.get_sha256(source)
	ui.game.save_path=source
	if not ui.game.load_game():errors.append("Memory checkpoint failed");return
	ui.game.save_path="/private/tmp/website-november-journal.json";ui.game.slot_directory="/private/tmp/website-november-slots"
	ui.view="world";ui.busy=false;ui._clear_menu();ui.layout_errors.clear()
	var m=ui.story_memories
	m.open_reader()
	var rules=preload("res://core/story_memory_rules.gd")
	var entries=rules.data().stories.filter(func(entry):return entry.code=="D00" and entry.category=="main" and rules.unlocked(ui.game,entry))
	if entries.is_empty():errors.append("Prologue memory unavailable");return
	m.entry=entries[0];m.category="main";m.page=0;m.resume_anchor=-1;m.last_bounds=Rect2();m.reflow()
	await still("memory-reader")
	var folder=FRAMES+"memory/";DirAccess.make_dir_recursive_absolute(folder)
	for frame in range(101):
		if frame==30:
			m.turn(1)
			if m.turn_left<=0:errors.append("No native book page turn")
		elif frame>30:m.process(1./30.)
		await picture(folder+"frame-%04d.png"%frame)
	m.open_catalog();m.catalog_index=0;m.catalog_offset=0;m.change_chapter(0)
	await still("memory-catalog")
	if source_hash!=FileAccess.get_sha256(source):errors.append("Changed memory source checkpoint")
	movies.append({"id":"memory","movie":"memory","frames":101,"offset":0,"audio":[]})

func capture_link():
	ui.game.new_game();ui.game.save_path="/private/tmp/website-november-journal.json";ui.game.mode="world";ui.game.world_node=2
	ui.view="world";ui.busy=false;ui._clear_menu();ui.layout_errors.clear()
	for id in ["hunapu","daan","otto","fula"]:
		if not ui.game.roster.has(id):ui.game.roster[id]=ui.game._initial_character(id)
		if not ui.game.party.has(id):ui.game.party.append(id)
		for route in ui.game.parties:
			if route!="alm":ui.game.parties[route].erase(id)
	ui.game.parties.alm=ui.game.party.duplicate()
	if not ui.game.LifeLink.configure(ui.game,["hunapu","daan"]):errors.append("Life Link configuration failed");return
	ui.life_link_screen.open();await still("life-link-setup")
	if not ui.game.start_battle(101):errors.append("Life Link battle fixture failed");return
	ui.game.story_events.clear()
	var target=ui.game.find_unit("hunapu");var partner=ui.game.find_unit("daan");var enemy=ui.game.living("enemy")[0]
	target.hp=31;target.max_hp=31;partner.hp=31;partner.max_hp=31
	target.position=[6,13];partner.position=[8,13];enemy.position=[6,12]
	ui.combat=ui.game.plan_combat(str(enemy.id),str(target.id));ui.view="combat";ui.busy=true;ui.instant_mode=true
	ui.combat_hp.clear();ui.combat_fades.clear();ui.combat_poses.clear();ui.combat_offsets.clear();ui.combat_message="";ui.battle_animation.reset()
	for u in [enemy,target]:
		ui.combat_poses[u.id]=ui.battle_animation.sprite(u).sequences.idle[0];ui.combat_offsets[u.id]=Vector2.ZERO;ui.combat_hp[u.id]=u.hp;ui.combat_fades[u.id]=1.0
	var link=ui.game.LifeLink.split(ui.game,target,10,{})
	if int(link.get("damage",0))!=5:errors.append("Expected five shared damage");return
	await ui._contact({"attacker":str(enemy.id),"defender":str(target.id),"hit":true,"critical":false,"damage":5,"hp_before":31,"hp_after":26,"life_link":link,"source_hp_before":enemy.hp,"source_hp_after":enemy.hp})
	if int(target.hp)!=26 or int(partner.hp)!=26:errors.append("Life Link HP mismatch")
	ui.combat_hit_time=0;await still("life-link-combat")

func capture_promotion():
	ui.game.new_game();ui.game.mode="world";ui.view="world";ui.busy=false;ui.game.story_events.clear();ui.layout_errors.clear()
	ui.game.roster.otto=ui.game._initial_character("otto");ui.game.roster.otto.level=7
	var notes=ui.field_notes;notes.return_view="world";notes.open_promotions();notes.return_view="world"
	notes.selected=notes.entries.find({"id":"otto","target":2})
	notes._detail();await still("promotion-preview")
	notes.accept();await still("promotion-traits")

func capture_healing():
	var folder=FRAMES+"healing/";DirAccess.make_dir_recursive_absolute(folder)
	var offset=0
	for job in [["healer","fula","hunapu","M12",[9,15],[15,13],Vector2i(12,14)],["saint","celine","eileen","F41",[7,16],[15,14],Vector2i(11,15)]]:
		fresh(job[3])
		var caster=ui.game._initial_character(job[1]);caster.side="player";caster.position=job[4];caster.acted=false;caster.no_experience=true
		var target=ui.game._initial_character(job[2]);target.side="player";target.position=job[5];target.hp=3
		var enemy=ui.game.units[0];enemy.position=[16,13]
		ui.game.units=[caster,target,enemy];ui.game.party=[caster.id,target.id];ui.game.phase="player";ui.game.turn=3;ui.game.selected_id=caster.id;ui.game.cursor=ui.game.pos(target);ui.game.move_origin=ui.game.pos(caster)
		ui._focus_battle(job[6],true);ui.ui_mode="map_target";ui._refresh_map_forecast()
		await still("healing-"+job[0]+"-range")
		var receipt=ui.game.MapSkills.apply(ui.game,str(caster.id),ui.game.pos(target))
		if not receipt.valid or not receipt.get("support",false) or str(receipt.key)!=job[0]:errors.append("Healing MAP fixture: "+str(receipt));continue
		ui.busy=true;ui.ui_mode="whole_capture";ui.hero_map_animation.prepare(receipt)
		var length=ui.hero_map_animation.duration()
		var count=ceili((length+.55)*30)
		for frame in range(count):
			ui.elapsed=frame/30.
			ui.hero_map_animation._step(minf(length-.01,ui.elapsed))
			await picture(folder+"frame-%04d.png"%(offset+frame))
			if frame==19:await still("healing-"+job[0]+"-impact")
		var audio=[]
		for cue in ui.hero_map_animation.audit.sounds:
			var path=ui.battle_animation.ReviewFx.data().audio.get(cue.key,"")
			if not path.is_empty():audio.append({"path":path,"at":offset/30.+float(cue.time),"gain":.88})
		ui.hero_map_animation.reset()
		movies.append({"id":job[0],"movie":"healing","frames":count,"offset":offset,"healed":receipt.targets[0].heal,"reach":receipt.reach,"strong_body_turns":receipt.targets[0].strong_body_after,"audio":audio})
		offset+=count
