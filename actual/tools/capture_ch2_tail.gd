extends SceneTree
## Native engine QA only. Never launch without the non-activating window guard.
const Story=preload("res://core/chapter2_tail_story.gd")
const Battle=preload("res://core/late_battle_dialogue.gd")
const State=preload("res://core/game_state.gd")
const OUT="res://reports/ch2-tail-dialogue-20261116/"
var vp
var ui
var jobs=[]
var errors=[]
var measured=0
func _initialize():
	if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
	call_deferred("run")
func frame():
	ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
func fixture(stage:int):
	var g=State.new();g.save_path="/private/tmp/ch2-tail-capture/checkpoint.json";g.slot_directory="/private/tmp/ch2-tail-capture/slots"
	g.new_game();g.flags.chapter1_complete=true;g.cleared_stages.append(105);g.begin_chapter_two()
	g.world_node=int(g.stages[stage].node);g.start_battle(stage);g.story_events.clear();return g
func set_game(stage:int):
	ui.game=fixture(stage);ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui._clear_menu()
	ui.plot_finished=true;ui.plot_pages.clear();ui._focus_battle(ui.game.cursor,true)
func show(pages:Array,index:int=0,return_view:String="battle"):
	ui.plot_persistent=false
	ui.plot_pages=[]
	for page in pages:ui.plot_pages.append_array(ui._paginate_plot(page))
	ui.plot_index=mini(index,ui.plot_pages.size()-1);ui.plot_return=return_view;ui.view="plot";ui.dialogue_reveal=10000.0
func check(ok:bool,label:String):
	if not ok:errors.append(label);push_error(label)
func capture(name:String):
	await frame()
	var image=vp.get_texture().get_image();image.save_png(OUT+name+".png")
	check(ui.layout_errors.is_empty(),name+": "+str(ui.layout_errors))
	if ui.view=="plot":
		var a=ui.plot_layout_audit;check(a.panel.grow(-8).encloses(a.text),name+": dialogue safe area")
	jobs.append({"name":name,"pixels":[image.get_width(),image.get_height()],"layout_errors":ui.layout_errors.duplicate(),"dialogue":ui.plot_pages[ui.plot_index] if ui.view=="plot" else {}})
func sweep():
	# Measure the actual pagination for all approved branches, including the
	# longest identity labels, at PC minimum and both landscape phone widths.
	for spec in [Vector2i(256,240),Vector2i(426,240),Vector2i(444,250),Vector2i(550,279)]:
		vp.size=spec;await frame()
		for area in Story.data():
			for groups in Story.data()[area].values():
				for group in groups:
					var authored=[]
					for line in group.lines:
						var parts=str(line).split("：",true,1)
						authored.append({"speaker":parts[0].get_slice("或",0),"text":parts[1]})
					for page in authored:
						for chunk in ui._paginate_plot(page):
							var layout=ui._plot_layout(chunk.speaker)
							check(str(chunk.text).split("\n").size()<=3,"three-line pagination "+area)
							for line in str(chunk.text).split("\n"):check(ui._text_width(line)<=layout.text.size.x,"native glyph width "+area)
							check(ui._text_width(str(chunk.speaker))<=layout.panel.size.x-32,"speaker label safe "+area)
							measured+=1
func run():
	DirAccess.make_dir_recursive_absolute("/private/tmp/ch2-tail-capture/slots")
	vp=SubViewport.new();vp.size=Vector2i(426,240);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path="/private/tmp/ch2-tail-capture/start.json";ui.game.slot_directory="/private/tmp/ch2-tail-capture/slots";vp.add_child(ui);await process_frame
	ui.set_process(false);ui.audio.stop_all();set_game(203)
	show(Battle.resolve(ui.game,[],"F23-BEGIN"),1);await capture("pc-f23-opening")
	var hero=ui.game.find_unit("eileen");hero.position=[7,21];ui.game.selected_id="eileen";ui.game.cursor=ui.game.pos(hero);ui.view="battle";ui._focus_battle(ui.game.cursor,true);ui._unit_action_menu();await capture("pc-f23-talk-menu")
	check(ui.menu_actions.has("interact:CH2-TALK:roan"),"native Talk menu")
	ui._clear_menu();show(Story.pages(ui.game,Story.talk_rows(ui.game,"roan")),0);await capture("pc-f23-first-talk")
	show(Battle.resolve(ui.game,[],"F23-END"),3);await capture("pc-f23-grief")
	await sweep()
	ui.queue_free();vp.queue_free();await process_frame
	# Actual phone shell, with its real touch controls and native game viewport.
	for profile in ["compact","wide"]:
		vp=SubViewport.new();vp.size=Vector2i(1334,750) if profile=="compact" else Vector2i(2556,1179);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
		var phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/ch2-tail-capture/phone-slots"
		phone.safe_area_override=Rect2(0,0,1334,750) if profile=="compact" else Rect2(177,0,2202,1116)
		vp.add_child(phone);await process_frame;await process_frame;phone.set_process(false);ui=phone.game_ui;ui.set_process(false);ui.audio.stop_all()
		set_game(204);show(Story.pages(ui.game,Story.talk_rows(ui.game,"shia")),2);phone._layout();phone._sync_controls();await capture(profile+"-shia-talk")
		var initial=ui.plot_index
		var confirm=phone.buttons.filter(func(button):return button.key==KEY_Z)[0]
		var touch=phone.safe_area.position+confirm.rect.get_center()*phone.pixel_scale
		phone._finger(0,touch,true);phone._finger(0,touch,false);await process_frame
		check(ui.plot_index==initial+1,profile+": touch-confirm key advances once")
		set_game(205);show(Battle.resolve(ui.game,[],"D22-DEFEAT"),1);phone._sync_controls();await capture(profile+"-pesa-confession")
		ui.game.cleared_stages.append(205);ui.game.flags.sea_chart_collected=true;ui.game.flags.harbor_patients_treated=true
		ui.hub_controller.enter_room("H26",false,false)
		show(Story.pages(ui.game,Story.rows("H26","取回",1)),2,"hub");phone._sync_controls();await capture(profile+"-mothers-map")
		phone.queue_free();vp.queue_free();await process_frame
	var out=FileAccess.open(OUT+"capture-checks.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"background_guard":true,"visible_windows":false,"jobs":jobs,"pagination_chunks_measured":measured,"errors":errors},"  "));out.close()
	print("CH2_TAIL_CAPTURE ",jobs.size()," screenshots; ",measured," pagination chunks; failures=",errors)
	quit(0 if errors.is_empty() else 1)
