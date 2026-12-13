extends SceneTree
const FX=preload("res://core/xsxb_slash.gd")
const Programs=preload("res://core/animation_programs.gd")
const Reviewed=preload("res://core/reviewed_animations.gd")
const Review=preload("res://core/reviewed_battle_fx.gd")
var checks=0
var errors=[]
func check(value:bool,message:String):
	checks+=1
	if not value:errors.append(message)
func _initialize():call_deferred("run")
func run():
	var jobs=JSON.parse_string(FileAccess.get_file_as_string("res://../art-review/character-expansion-20261018/xsxb-integrated-20261114/source/fixtures.json"))
	var owner=Control.new();var fx=FX.new(owner)
	for job in jobs:
		var expected="blue" if str(job.actor.id)=="hunapu" else "red" if str(job.actor.id)=="eileen" else "silver"
		var selected={"kind":"critical_cinema" if job.family=="cinema" else "source","key":job.program}
		if selected.kind=="source":selected.variant=Programs.variant("reviewed",str(job.program))
		if job.family=="cinema":
			check(FX.profile_for(job.actor,job.event,selected).is_empty(),"cinematic critical excluded "+str(job.id))
			check(not fx.prepare(job.actor,job.event,selected),"cinematic critical cannot enable XSXB "+str(job.id))
			var original:Dictionary=Review.data().cinema[str(job.program)]
			check(fx.filtered_recipe(original)==original,"complete original critical recipe preserved "+str(job.id))
			continue
		check(FX.profile_for(job.actor,job.event,selected)==expected,"profile "+str(job.id))
		check(fx.prepare(job.actor,job.event,selected),"prepare "+str(job.id))
		check(fx.onsets.size()==2 and float(fx.onsets[0])<float(fx.onsets[1]),"two phases "+str(job.id))
		if expected=="blue":
			var second=17.0/60.0988
			check(absf(float(fx.onsets[1])-second)<.001,"upward arc follows pose 6 after contact")
			check(fx.phase_sample(1,second-.01).is_empty(),"no premature second arc")
			check(not fx.phase_sample(1,second+.08).is_empty(),"second upward arc visible")
			check(float(fx.phase_sample(1,second+.08).weight)<float(fx.phase_sample(0,float(fx.onsets[0])+.08).weight),"second blue arc slightly weaker")
		for phase in range(2):
			var cfg:Dictionary=FX.data().presentation.profiles[expected].phases[phase]
			var at=float(fx.onsets[phase])
			check(not fx.phase_sample(phase,at+.10).is_empty(),"readable blade lasts at least 100ms "+str(job.id)+" "+str(phase))
			check(fx.phase_sample(phase,at+float(cfg.fade_end)+.01).is_empty(),"clean tail ending "+str(job.id)+" "+str(phase))
		# Use the same anchor override as the on-screen actor, including promoted Hunapu.
		var graphic:Dictionary=Reviewed.battle_art(job.actor)
		check(str(job.program) in graphic.reviewed_variants.values(),"runtime body "+str(job.id))
		var left=job.actor.side=="enemy"
		var origin=Vector2(64 if left else 176,128)
		var endpoints=[
			[Vector2(92.75,107),Vector2(73.25,107)],
			[Vector2(118.75,93.25),Vector2(134.75,81)]
		] if expected=="blue" else [
			[Vector2(99.25,123),Vector2(84.5,125)],
			[Vector2(99.25,123),Vector2(84.5,125)]
		] if expected=="red" else [
			[Vector2(151.75,119.5) if left else Vector2(104.25,119.5),Vector2(177.25,123) if left else Vector2(78.75,123)],
			[Vector2(151.75,119.5) if left else Vector2(104.25,119.5),Vector2(177.25,123) if left else Vector2(78.75,123)]
		]
		for phase in range(2):
			for source_frame in [3,7,12]:
				var reg=fx.weapon_registration(phase,source_frame,graphic,origin,left,9999)
				check(reg.hilt.distance_to(endpoints[phase][0])<.001 and reg.tip.distance_to(endpoints[phase][1])<.001,"actual weapon endpoint/OAM origin "+str(job.id)+" "+str(phase))
				var forward:Transform2D=reg.inverse.affine_inverse()
				check((forward*reg.source_hilt).distance_to(reg.hilt)<.001 and (forward*reg.source_tip).distance_to(reg.tip)<.001,"registered emitter endpoints "+str(job.id)+" "+str(phase)+" "+str(source_frame))
				var expected_sign=-1.0 if expected=="blue" and phase==1 else 1.0
				if left:expected_sign=-expected_sign
				check(signf(forward.determinant())==expected_sign,"sweep handedness and enemy mirror "+str(job.id)+" "+str(phase))
		var recipe=Review.data().cinema[str(job.program)] if job.family=="cinema" else Review.battle_plan(str(job.program),job.event)
		var before=JSON.stringify(recipe)
		var filtered=fx.filtered_recipe(recipe)
		check(before==JSON.stringify(recipe),"recipe immutable "+str(job.id))
		check(filtered.get("actor",{})==recipe.get("actor",{}),"body stage preserved "+str(job.id))
		check(filtered.get("audio",[])==recipe.get("audio",[]),"audio preserved "+str(job.id))
		check(filtered.get("stock_impact",{})==recipe.get("stock_impact",{}),"reaction preserved "+str(job.id))
		check(not filtered.layers.any(func(c):return str(c.effect) in ["slash","hunapu-double-slash-stock"] or str(c.effect).begins_with("eileen-fire-spin-")),"old blade removed "+str(job.id))
		var base=job.actor.duplicate(true);base.promoted=false;base.erase("hero_profession")
		if expected!="silver":check(FX.profile_for(base,job.event,selected).is_empty(),"unpromoted unchanged "+str(job.id))
		for weapon in [1,20,21,22,23,24,25,26,27,40]:
			var e=job.event.duplicate(true);e.weapon_index=weapon
			check(FX.profile_for(job.actor,e,selected).is_empty(),"bow/spell not sword "+str(job.id)+" "+str(weapon))
		var distant=job.event.duplicate(true);distant.weapon_index=15;distant.distance=2
		check(FX.profile_for(job.actor,distant,selected).is_empty(),"ranged levin unchanged "+str(job.id))
		var miss=job.event.duplicate(true);miss.hit=false;miss.hp_after=miss.hp_before
		check(FX.profile_for(job.actor,miss,selected)==expected,"miss keeps weapon trail "+str(job.id))
		var critical=job.event.duplicate(true);critical.critical=true
		check(FX.profile_for(job.actor,critical,selected).is_empty(),"source critical excluded "+str(job.id))
		check(not fx.prepare(job.actor,critical,selected),"source critical cannot enable XSXB "+str(job.id))
		check(fx.filtered_recipe(recipe)==recipe,"source critical retains full original recipe "+str(job.id))
		fx.reset();check(not fx.enabled,"reset "+str(job.id))
	for name in FX.data().profiles:
		var bank=FX.data().profiles[name]
		check(int(bank.frames)==100 and int(bank.fps)==120,"bank timing "+str(name))
		for paths in [bank.normal,bank.glow,bank.fringe]:
			check(paths.size()==13,"page count "+str(name))
			for path in paths:check(FileAccess.file_exists(str(path)),"loadable atlas "+str(path))
	check(FX.data().clean_frames.size()==5,"five body frame replacements include upward blue arc")
	owner.free()
	var report={"passed":errors.is_empty(),"checks":checks,"errors":errors,"scope":"Weapon hilt/tip registration, sweep direction, enemy OAM mirror, timing, critical exclusions, body/audio/reaction preservation and atlas paths. No combat changes."}
	var file=FileAccess.open("res://../art-review/character-expansion-20261018/xsxb-integrated-20261114/qa/logic.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
	print("XSXB_LOGIC ",JSON.stringify(report));quit(0 if errors.is_empty() else 1)
