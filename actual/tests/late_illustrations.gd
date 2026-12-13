extends SceneTree
## 原台本、存档分页和演出时机。贴图用实际导入资源，读历史战前档后只写临时目录。
const State = preload("res://core/game_state.gd")
const Shots = preload("res://core/late_illustrations.gd")
const L = preload("res://core/late_dialogue.gd")
const Battle = preload("res://core/late_battle_dialogue.gd")
const Endings = preload("res://core/chapter5_endings.gd")
var errors := []
var checks := 0
var scratch := OS.get_temp_dir().path_join("rm-late-plot-%d" % OS.get_process_id())
var ui
var viewport:SubViewport

func _initialize():
	DirAccess.make_dir_recursive_absolute(scratch)
	call_deferred("run")

func check(ok:bool, label:String):
	checks+=1
	if not ok:
		errors.append(label)
		push_error(label)

func validate_shots():
	Shots.index_shots()
	for spec in Shots.SHOTS:
		var rows:=L.lines(spec[0],spec[1],spec[2])
		for n in spec[3]:
			check(n>=0 and n<rows.size(),"%s %s line %d"%[spec[0],spec[1],n])
		var image:=""
		for i in rows.size():
			image=spec[3].get(i,image)
			var parts=str(rows[i]).split("：",true,1)
			if parts.size()!=2 or parts[0] in ["界面提示","战场提示"] or image.is_empty():continue
			check(Shots.cues[spec[0]].get(parts[1])==image, "cue "+parts[1])
			check(Shots.cues[spec[0]].get(L.without_beth_request(parts[1]))==image,"legacy cue "+parts[1])
	for key in Shots.paths:
		var texture=load(Shots.paths[key])
		check(texture is Texture2D and texture.get_size()==Vector2(280,124),"texture "+key)
		for width in [256,426]:
			viewport.size=Vector2i(width,240)
			for top in [96,144]:
				var box=Shots.frame(ui,top,texture.get_size())
				var room=ui._visible_native_rect()
				check(room.encloses(box) and box.position.y>=6 and box.end.y<=top-6,"picture fits "+key)
	for name in ["船主","老工匠","老人","维瑟"]:
		var face=preload("res://core/portrait_library.gd").speaker(ui.game,name)
		check(face.path.begins_with(Shots.ROOT+"faces/") and load(face.path).get_size()==Vector2(48,48),"dedicated portrait "+name)

func check_text():
	for width in [256,426]:
		viewport.size=Vector2i(width,240)
		for spec in Shots.SHOTS:
			for row in L.lines(spec[0],spec[1],spec[2]):
				var words=str(row).split("：",true,1)
				if words.size()!=2:continue
				var name=words[0].get_slice("或",0)
				var page={"speaker":name,"text":words[1]}
				var layout=ui._plot_layout(name,page)
				check(ui._text_width(name)<=layout.panel.size.x-32,"speaker "+name)
				for chunk in ui._paginate_plot(page):
					check(ui._text_height(chunk.text)<=layout.text.size.y and ui._text_width(chunk.text)<=layout.text.size.x,"plot "+chunk.text)
		var notice=Shots.frame(ui,144,Vector2(280,124))
		check(notice.size.y>=104,"notice on paper")

func run():
	var g=State.new()
	g.save_path="res://reports/chapter2/play/natural-F26-before-entry-save.json"
	check(g.load_game(),"historical F26")
	g.save_path=scratch.path_join("save.json")
	g.slot_directory=scratch.path_join("slots")
	check(g.start_battle(206),"start F26")
	viewport=SubViewport.new()
	viewport.size=Vector2i(426,240)
	root.add_child(viewport)
	ui=load("res://scenes/main.tscn").instantiate()
	ui.game=g
	viewport.add_child(ui)
	await process_frame
	ui.instant_mode=true
	ui.set_process(false)
	validate_shots()
	check_text()
	# 初始位置很近，但第一艘船到第 5 回合才可见。
	g.story_events.clear()
	Battle.after_action(g)
	check(g.story_events.is_empty(),"no pursuit before departure")
	g.turn=5
	Battle.after_action(g)
	check(not g.story_events.is_empty() and g.story_events.back().pages.front().get("focus_cell")==g.flags.quest.boats.front().position,"focus actual visible boat")
	g.turn=1
	g.story_events.clear()
	g.flags.erase("seen_F26-OWL-CHASE")
	var f26=Battle.resolve(g,[],"F26-END")
	ui.play_pages(f26,"victory","",false)
	var notice=ui.plot_pages.find_custom(func(p):return p.get("story_picture","")=="notice")
	check(notice>0 and ui.plot_pages[notice].text.contains("胡纳普"),"notice on recognition")
	check(not f26[0].has("story_picture"),"do not mutate script")
	g.flags.active_plot={"pages":ui.plot_pages.duplicate(true),"index":notice,"return":"battle","callback":""}
	check(g.save_game(),"save illustrated page")
	var old=State.new()
	old.save_path=g.save_path
	check(old.load_game(),"read illustrated page")
	if old.flags.has("active_plot"):
		ui.game=old
		viewport.size=Vector2i(256,240)
		ui._resume_plot()
		check(ui.plot_pages[ui.plot_index].story_picture=="notice","notice survives reflow")
	ui.plot_finished=true
	await process_frame
	ui.game=g
	g.chapter=3
	var plaza=Shots.prepare(g,g.campaign.scenes.D31,"hub","third_prologue")
	check(not plaza[0].has("story_picture") and plaza[3].get("story_picture")=="vision","reprise holds before apparition")
	g.chapter=4
	g.battle_data={"code":"F42","burn_target":[5,7]}
	var alarm=Shots.prepare(g,Battle.resolve(g,[],"CH4-FIRE-FIRST"),"battle","")
	check(alarm.front().get("focus_cell")==[5,7] and not alarm.front().has("story_picture"),"books intact before second ignition")
	g.battle_data={"code":"F44"}
	for branch in [0,1]:
		var pages=Shots.prepare(g,L.pages(g,L.lines("F44","两条",branch)),"battle","")
		check(pages.front().get("story_picture")==("remains" if branch==0 else "blocked"),"distinct F44 outcome")
		if branch==1:
			check(pages[10].story_picture=="release" and pages[-1].story_picture=="repair","make way before repair")
			check(not pages.slice(10).any(func(p):return p.get("story_picture")=="blocked"),"never block again")
	g.chapter=5
	for outcome in ["","maintenance","destroyed"]:
		g.flags.prometheus_outcome=outcome
		ui.ending_pages.clear()
		for item in Endings.entries(g):
			ui._append_ending(item)
		var pictures=ui.ending_pages.map(func(p):return p.get("story_picture",""))
		check(pictures.has("repair")== (outcome=="maintenance") and pictures.has("remains")== (outcome=="destroyed"),"epilogue "+outcome)
		check(pictures.has("winter") and pictures.has("valley") and pictures.has("grave") and pictures.has("tico"),"trade, letter, grave, clinic")
		for page in ui.ending_pages:
			check(ui._text_width(page.text)<=192 and ui._text_height(page.text)<=60,"ending "+page.title)
	ui.audio.stop_all()
	await create_timer(0.12).timeout
	viewport.queue_free()
	await process_frame
	await process_frame
	print("LATE_ILLUSTRATIONS ",checks," checks, failures ",errors.size())
	quit(0 if errors.is_empty() else 1)
