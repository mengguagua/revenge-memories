extends SceneTree
## Review harness only. The production controller runs in memory; no game assets change.
class ObservedGame extends "res://core/game_state.gd":
	var commits := 0
	func commit_strike(event: Dictionary) -> void:
		commits += 1
		super.commit_strike(event)

const BASE := "/Users/gcc/gaocc/project/revenge-memories/art-review/character-expansion-20261018/xsxb-slash-20261114/"
var ui; var phone; var vp
var clean_ui; var clean_phone; var clean_vp
var actor_vp; var actor_canvas
var playing := false
var errors := []

class Foreground extends Node2D:
	var ui
	func _draw():
		if ui == null or ui.combat.is_empty(): return
		var a = ui.battle_animation
		var actor = ui.game.find_unit(str(ui.combat.attacker))
		var target = ui.game.find_unit(str(ui.combat.defender))
		var actors = [target,actor] if a._left(target,ui.combat) else [actor,target]
		for u in actors:
			var id := str(u.id)
			var g = a.sprite(u)
			var reacting: bool = id == a._reaction_actor and not a._reaction_frame.is_empty()
			var f = a._reaction_frame if reacting else {}
			var frame := int(f.get("frame",ui.combat_poses.get(id,g.sequences.idle[0])))
			var pose_flip := bool(f.get("flip",a.flips.get(id,g.get("idle_flip",false))))
			var flip: bool = a.Innate.horizontal_flip(g,a._left(u,ui.combat),pose_flip) if a.Rules.Body.is_body(u) else a._left(u,ui.combat) != pose_flip
			var at = a.origin(u,ui.combat)+a._actor_offset(id)-a._vec(g.anchor)
			if flip and frame<int(g.get("source_oam_frame_count",0)): at+=a._vec(g.get("oam_flip_origin_offset",[0,0]))
			var region = a.clipped_region(g,frame,at,flip)
			if region.is_empty(): continue
			var dest: Rect2 = region.destination
			if flip: dest.size.x = -dest.size.x
			var shade := float(f.get("tint",a.pose_tint.get(id,1.0)))
			var alpha := float(f.get("alpha",a.target_alpha.get(id,1.0)*a.pose_alpha.get(id,1.0)))*float(ui.combat_fades.get(id,1.0))
			var tint := Color(shade,shade,shade,alpha)
			if str(ui.combat_hit_id)==id and float(ui.combat_hit_time)>0 and int(ui.elapsed*30.0)%2==0: tint=Color(.35,.35,.35,alpha)
			draw_texture_rect_region(ui._tex(str(g.path)),dest,region.source,tint)

func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1": quit(1); return
	call_deferred("run")

func sync_candidate():
	clean_ui.game = ui.game
	for field in ["view","ui_mode","busy","elapsed","phase_time","notice_time","combat","combat_hp","combat_fades","combat_offsets","combat_hit_id","combat_hit_time","combat_message","combat_shake"]:
		clean_ui.set(field,ui.get(field))
	clean_ui.combat_poses = ui.combat_poses.duplicate()
	# Poses 8 and 9 differ ONLY by 1552 pink arc pixels in the 4x source.
	if int(clean_ui.combat_poses.get("hunapu",-1))==8: clean_ui.combat_poses.hunapu=9
	var a=ui.battle_animation; var b=clean_ui.battle_animation
	for field in ["flips","effects","target_alpha","pose_alpha","pose_tint","active_variant","active_tick","active_event","_reaction_actor","_reaction_frame","_review_trail"]: b.set(field,a.get(field))
	var src=a.review_fx; var dst=b.review_fx
	for field in ["clock","contacted","_actor","_target","_mirrored","_did_damage","_extra","_floating_damage","_damage_at"]: dst.set(field,src.get(field))
	dst.plan=src.plan.duplicate(true)
	if dst.plan.has("layers"):
		dst.plan.layers=dst.plan.layers.filter(func(c): return str(c.effect)!="slash")
	phone._sync_controls(); clean_phone._sync_controls()
	ui.queue_redraw(); phone.queue_redraw(); clean_ui.queue_redraw(); clean_phone.queue_redraw(); actor_canvas.queue_redraw()

func strike(event):
	playing=true
	await ui.battle_animation.play(event)
	playing=false

func run():
	Engine.max_fps=60
	for i in range(2):
		var viewport=SubViewport.new(); viewport.size=Vector2i(1184,480); viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.add_child(viewport)
		var shell=load("res://scenes/phone.tscn").instantiate(); shell.safe_area_override=Rect2(0,0,1184,480)
		shell.journal_directory_override="/private/tmp/xsxb-slash-preview-"+str(OS.get_process_id())+"/slots-"+str(i); viewport.add_child(shell)
		if i==0: vp=viewport; phone=shell
		else: clean_vp=viewport; clean_phone=shell
	actor_vp=SubViewport.new(); actor_vp.size=Vector2i(256,128); actor_vp.transparent_bg=true; actor_vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.add_child(actor_vp)
	actor_canvas=Foreground.new(); actor_canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; actor_vp.add_child(actor_canvas)
	await process_frame
	ui=phone.game_ui; clean_ui=clean_phone.game_ui; actor_canvas.ui=clean_ui
	for item in [ui,clean_ui]: item.set_process(false); item.set_physics_process(false); item.audio.stop_all()
	phone.set_process(false); clean_phone.set_process(false)
	ui.game=ObservedGame.new(); ui.game.save_path="/private/tmp/xsxb-slash-never-save.json"; ui.game.slot_directory="/private/tmp/xsxb-slash-never-save-slots"; ui.game.new_game()
	ui.game.stage_id=101; ui.game.battle_data=ui.game.stages[101].duplicate(true); ui.game.mode="battle"
	var job=JSON.parse_string(FileAccess.get_file_as_string(BASE+"source/fixture.json"))
	ui.game.units=[job.actor.duplicate(true),job.target.duplicate(true)]; ui.game.story_events.clear(); ui.game.flags.erase("active_plot")
	ui.view="combat"; ui.ui_mode="inspect"; ui.busy=true; ui.batch_running=false; ui.instant_mode=false; ui.animation_speed=1.0; ui.touch_fast_forward=false
	ui.phase_time=0; ui.notice_time=0; ui._clear_menu(); ui.combat=job.exchange.duplicate(true)
	ui.combat_poses.clear(); ui.combat_offsets.clear(); ui.combat_hp.clear(); ui.combat_fades.clear(); ui.combat_hit_time=0; ui.combat_message=""; ui.elapsed=0
	for unit in ui.game.units:
		var id=str(unit.id); var graphic=ui.battle_animation.sprite(unit)
		ui.combat_poses[id]=int(graphic.sequences.idle[0]); ui.combat_offsets[id]=Vector2.ZERO; ui.combat_hp[id]=int(unit.hp); ui.combat_fades[id]=1.0
	var chosen=ui.battle_animation.selection(job.event)
	if str(chosen.key)!=str(job.program): errors.append("Current program differs from fixture")
	var rows=[]; var start=Time.get_ticks_usec(); var previous=start; var first_contact=-1.0
	var paths=[]
	for name in ["current","clean","foreground"]:
		DirAccess.make_dir_recursive_absolute(BASE+"source/capture/"+name)
	strike(job.event)
	while playing or (first_contact>=0 and float(Time.get_ticks_usec()-start)/1e6 < first_contact+.65):
		await process_frame
		var now=Time.get_ticks_usec(); var dt=float(now-previous)/1e6; previous=now
		ui._process(dt)
		sync_candidate()
		await RenderingServer.frame_post_draw
		var t=float(Time.get_ticks_usec()-start)/1e6
		if ui.battle_animation.contact_calls>0 and first_contact<0: first_contact=t
		var row={"time":t,"tick":ui.battle_animation.active_tick,"pose":int(ui.combat_poses.hunapu),"contact":ui.battle_animation.contact_calls>0,"hp":ui.combat_hp.duplicate(),"fx_clock":ui.battle_animation.review_fx.clock,"offset":[ui.combat_offsets.hunapu.x,ui.combat_offsets.hunapu.y]}
		for i in range(3):
			var image=[vp,clean_vp,actor_vp][i].get_texture().get_image()
			if i<2: image.resize(592,240,Image.INTERPOLATE_NEAREST)
			image.save_png(BASE+"source/capture/"+["current","clean","foreground"][i]+"/%04d.png"%rows.size())
		rows.append(row)
		if t>9: errors.append("Capture timeout"); break
	if ui.battle_animation.contact_calls!=1 or ui.game.commits!=1: errors.append("Expected one contact and one commit")
	for e in ui.layout_errors+phone.layout_errors+clean_ui.layout_errors+clean_phone.layout_errors:
		if not errors.has(str(e)): errors.append(str(e))
	var canvas=ui._canvas_offset()+phone.game_rect.position/2.0
	var report={"passed":errors.is_empty(),"errors":errors,"guard":true,"source":"Current production Godot phone renderer and battle_animation.play; not an iPhone recording","program":chosen.key,"native_fps":chosen.variant.native_fps,"contact_tick":chosen.variant.contact_tick,"contact_time":first_contact,"contacts":ui.battle_animation.contact_calls,"commits":ui.game.commits,"actual_target_hp":ui.game.find_unit(str(job.event.defender)).hp,"battle_rect":[canvas.x,canvas.y,256,128],"view_size":[592,240],"frames":rows}
	var file=FileAccess.open(BASE+"source/capture.json",FileAccess.WRITE); file.store_string(JSON.stringify(report,"  ")); file.close()
	print("SLASH_CAPTURE ",JSON.stringify({"passed":report.passed,"errors":errors,"frames":rows.size(),"contact":first_contact,"battle_rect":report.battle_rect}))
	ui.audio.stop_all(); clean_ui.audio.stop_all(); phone.queue_free(); clean_phone.queue_free(); actor_canvas.queue_free(); await process_frame
	vp.queue_free(); clean_vp.queue_free(); actor_vp.queue_free(); await process_frame
	quit(0 if errors.is_empty() else 1)
