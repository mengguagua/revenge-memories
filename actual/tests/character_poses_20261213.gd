extends "res://tests/character_art_sync.gd"
## Check the real asset cache and both display paths against the source program.
func run():
	ui=load("res://scenes/main.tscn").instantiate()
	ui.game.save_path="/private/tmp/poses-20261213-test-unused.json"
	ui.game.slot_directory="/private/tmp/poses-20261213-unused-slots"
	root.add_child(ui)
	await process_frame
	ui.set_process(false)
	ui.game.new_game()
	ui.instant_mode=true
	ui.audio.stop_all()
	ui.audio.set_sfx_enabled(false)
	ui.audio.set_music_enabled(false)
	ui.audio.set_process(false)
	var ctl=ui.battle_animation
	var overlay: Dictionary=Reviewed.Poses.data()
	var styles: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/character_style_20261212.json"))
	var paths: Dictionary={}
	for original in styles:
		paths[styles[original].path]=original
	var sizes: Dictionary={}
	for base in overlay.replacements:
		var key=paths.get(base,base)
		var texture=ui._tex(key)
		check(texture!=null and texture.resource_path==overlay.replacements[base],"texture route "+str(key))
		sizes[base]=texture.get_size()
	var variants=0
	var ticks=0
	var samples=0
	var snapshots=0
	var table: Dictionary=Reviewed.metadata().battle
	# Explicit rollbacks must keep the original sheets and pose timings.
	var walk: String = Reviewed.metadata().maps["12_ally"]["tactical-walk"].path
	check(Reviewed.texture_path(walk)==walk and ui._tex(walk).resource_path==walk,"archer walk uses original boots")
	var warrior: String = table["21_ally"].reviewed_variants["original_class_21_normal"]
	var body: String = Reviewed.battle_art(actor("21_ally","test")).path
	check(Reviewed.texture_path(body)==body and ui._tex(body).resource_path==body,"warrior sheet restored")
	check(not overlay.tracks.has(warrior),"warrior turn restored")
	for side in ["ally","enemy"]:
		var sword_walk: String = Reviewed.metadata().maps["9_"+side]["tactical-walk"].path
		check(ui._tex(sword_walk).resource_path==sword_walk,"shield motion "+side)
	for profile in ["16_ally","16_enemy","17_enemy"]:
		var original: String = table[profile].path
		check(ui._tex(original).resource_path==original,"restored combat sheet "+profile)
		for program in table[profile].reviewed_variants.values():
			check(not overlay.tracks.has(program),"restored timing "+program)
	for key in table:
		var b: Dictionary=table[key]
		var art: Dictionary=Reviewed.battle_art(actor(key,"test"))
		if art.is_empty():continue
		var route: String=Reviewed.texture_path(art.path)
		if route.contains("character-poses-20261213"):
			var sheet=ui._tex(art.path)
			check(sheet.get_width()==int(art.columns)*int(art.frame_size[0]),"columns "+key)
			check(sheet.get_height()>=ceili(float(art.frames)/float(art.columns))*int(art.frame_size[1]),"capacity "+key)
		for j in b.reviewed_variants:
			var name: String=b.reviewed_variants[j]
			if not overlay.tracks.has(name):continue
			var variant: Dictionary=Reviewed.variant(name)
			var saved=variant.duplicate(true)
			var e=fixture({"key":key,"id":"frame--"+j},art)
			ctl.reset()
			ctl.active_event=e.duplicate(true)
			ctl.active_variant=name
			var chosen: Dictionary=ctl.selection(e)
			var end=-1
			for span in overlay.tracks[name]:
				check(int(span[0])>end and span[1]<variant.frames.size() and span[2]<art.frames,"range "+name)
				end=int(span[1])
			var index=0
			var spans: Array=overlay.tracks[name]
			if key=="20_ally" and j.contains("_bow"):
				check(spans.size()==1 and spans[0][1]<variant.contact_tick,"keep original bow recovery "+name)
			for t in variant.frames.size():
				if index<spans.size() and t>spans[index][1]:index+=1
				var frame: Dictionary=variant.frames[t]
				ctl._source_frame(e,frame,t,false)
				check(ui.combat_poses[e.attacker]==int(frame.frame) and ctl.effects==frame.get("effects",[]),"source "+name)
				var off: Vector2=ui.combat_offsets[e.attacker]
				var pose=ctl._display_pose(int(frame.frame),ctl.flips[e.attacker],off)
				if index<spans.size() and t>=spans[index][0]:
					var s=spans[index]
					check(pose.frame==s[2] and pose.offset==off+Vector2(s[4],s[5]) and pose.flip==(frame.flip if s[3]==null else s[3]),"patch "+name)
					samples+=1
				else:
					check(pose.frame==int(frame.frame) and pose.offset==off and pose.flip==bool(frame.get("flip",false)),"unchanged "+name)
				ticks+=1
			check(variant==saved,"immutable "+name)
			ctl._finish_source_pose(e.attacker,art)
			check(ctl._display_span.is_empty() and ui.combat_offsets[e.attacker]==Vector2.ZERO,"end "+name)
			var probe=int(spans[0][0])
			if chosen.get("key","")==name:
				check(ctl.show_frame(e,probe) and ctl._display_span==spans[0],"actual selector "+name)
				snapshots+=1
			variants+=1
	check(snapshots>0 and variants==overlay.tracks.size(),"track coverage")
	var contacts=0
	for key in ["12_enemy","13_enemy","21_ally","23_ally","eileen","22_ally","9_ally","8_enemy","1_ally","3_ally","6_ally","15_ally","16_ally","16_enemy","17_enemy"]:
		var art: Dictionary=table[key]
		var j=art.reviewed_variants.keys()[0]
		if key=="23_ally":j="original_class_21_promoted"
		var e=fixture({"key":key,"id":"frame--"+j},art)
		ctl.reset()
		ctl.active_event=e.duplicate(true)
		var chosen=ctl.selection(e)
		check(chosen.get("key","")==art.reviewed_variants[j],"fixture "+key+" "+str(chosen.get("key","")))
		if chosen.get("kind","")!="source":continue
		if key=="21_ally":
			for tick in [135,136,139,140,193,194,197,198]:
				var loaded=ctl.show_frame(e,tick)
				var source: Dictionary=Reviewed.variant(warrior).frames[tick]
				check(loaded and ctl._display_span.is_empty() and ui.combat_poses[e.attacker]==int(source.frame),"warrior source "+str(tick))
			ctl.reset()
			ctl.active_event=e.duplicate(true)
		await ctl.play(e)
		check(ctl.contact_calls==1 and ui.game.find_unit(e.defender).hp==29,"exactly one contact "+key)
		check(ctl._display_span.is_empty() and ctl.effects.is_empty(),"cleanup "+key)
		contacts+=1
	ctl.reset()
	print("POSES ",JSON.stringify({"sheets":sizes.size(),"programs":variants,"selector_probes":snapshots,"ticks":ticks,"overrides":samples,"contacts":contacts,"checks":checks,"errors":errors}))
	ui.queue_free()
	await create_timer(.1).timeout
	quit(0 if errors.is_empty() else 1)
