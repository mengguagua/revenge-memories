extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const Battle=preload("res://core/late_battle_dialogue.gd")
var checks=[]
var errors=[]
var ui
var save_index=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append({"label":label,"passed":ok})
	if not ok:errors.append(label);push_error(label)
func words(pages:Array)->String:return "／".join(pages.map(func(p):return str(p.speaker)+"："+str(p.text).replace("\n","")))
func fixture(stage:int):
	var g=State.new();save_index+=1
	g.save_path="/private/tmp/ch2-tail-test-%d.json"%save_index;g.slot_directory="/private/tmp/ch2-tail-test-slots"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
	check(g.begin_chapter_two(),"fixture chapter-two transition %d"%stage)
	g.world_node=int(g.stages[stage].node)
	check(g.start_battle(stage),"start actual stage %d"%stage)
	return g
func read_pages(g,pages:Array):
	for page in pages:Story.page_read(g,page)
func near(g,id:String):
	var u=g.find_unit("eileen");var target=g.find_unit(id)
	u.position=[int(target.position[0])+1,int(target.position[1])];u.acted=false;g.selected_id="eileen"
	return u
func key(code:int):
	var e=InputEventKey.new();e.physical_keycode=code;e.pressed=true;ui._input(e)
	e=InputEventKey.new();e.physical_keycode=code;ui._input(e)
func finish():
	var deadline=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		if ui.view=="plot" and not ui.recruitment_paused():key(KEY_Z)
		await process_frame
		if ui.view!="plot" and not ui.busy and not ui.recruitment_paused():return
	check(false,"dialogue returns control: "+ui.view)
func attach(g):
	if ui!=null:ui.queue_free();await process_frame
	ui=load("res://scenes/main.tscn").instantiate();ui.game=g;root.add_child(ui)
	await process_frame;ui.instant_mode=true;ui.view="battle";ui.busy=false
func hub(action:String):
	ui.hub_controller.action(action);await process_frame
	await finish();return words(ui.plot_pages)
func run():
	var g=fixture(203)
	var start=Battle.resolve(g,[],"F23-BEGIN")
	check(g.find_unit("roan").name_zh=="持弓的渔民" and start.any(func(p):return p.text.contains("我叫罗恩")),"F23 first shows a bowman and introduces him in the opening")
	check(words(start).contains("做笔买卖") and words(start).contains("借住房屋"),"F23 preserves the reviewed bargain for shelter")
	check(words(start).contains("我叫艾琳，我们来自风灯岛") and words(start).contains("船上有伤员"),"F23 mandatory opening explains who arrived and why")
	check(words(start).contains("村民出海时候临时住的") and words(start).contains("本来住岛中央"),"F23 distinguishes the visible shared boat sheds from the inland village")
	check(words(start).contains("以前只在北边森林") and words(start).contains("它们不断出现"),"F23 explains the recent monster attacks")
	read_pages(g,start)
	check(Story.known(g,"roan") and g.find_unit("roan").name_zh=="罗恩","reading the opening introduces Roan before free movement")
	var followup=words(Story.resolve(g,"CH2-TALK:roan"))
	check(followup.contains("飞行魔物") and not followup.contains("我叫罗恩"),"optional Talk gives the reviewed flying-enemy warning")
	check(not words(Battle.resolve(g,[],"F23-END")).contains("我叫罗恩"),"victory does not introduce Roan again after the opening")
	for stage in [203,204,212]:
		g=fixture(stage);var id=str(Story.TALKS[stage]);var actor=near(g,id)
		g.story_events.clear()
		var before_party=g.party.duplicate();var before_hp=int(actor.hp);var before_items=g.convoy.duplicate(true)
		check(g.interactions_for(actor).any(func(o):return o.id=="CH2-TALK:"+id and o.label=="对话"),"adjacent formal member gets Talk %d"%stage)
		check(g.interact("CH2-TALK:"+id),"explicit Talk queues actual dialogue %d"%stage)
		check(not Story.known(g,id) and not actor.acted and g.selected_id=="eileen","queueing does not introduce, spend action or clear selection %d"%stage)
		check(g.party==before_party and int(actor.hp)==before_hp and g.convoy==before_items,"Talk does not recruit, heal or award equipment %d"%stage)
		check(g.story_events[-1].callback=="ch2:met:"+id,"Talk carries a persistent completion callback %d"%stage)
		g.flags.active_plot={"pages":g.story_events[-1].pages.duplicate(true),"index":0,"return":"battle","callback":g.story_events[-1].callback};g.story_events.clear()
		check(g.save_game(),"save halfway through first Talk %d"%stage)
		var restored=State.new();restored.save_path=g.save_path
		check(restored.load_game() and not Story.known(restored,id) and restored.flags.active_plot.callback=="ch2:met:"+id,"load keeps unfinished Talk and does not prematurely introduce %d"%stage)
		actor.position=[0,0];g.flags.erase("active_plot")
		check(Story.interactions(g,actor).is_empty(),"distant member cannot talk %d"%stage)
		g.find_unit(id).hp=0;actor=near(g,id)
		check(Story.interactions(g,actor).is_empty(),"dead NPC cannot talk %d"%stage)
	# The tide line is spoken by the adjacent survivor, not by a visit point.
	g=fixture(212);g.story_events.clear()
	var listener=near(g,"wounded")
	check(g.interactions_for(listener).any(func(option):return option.id=="CH2-TALK:wounded"),"adjacent ally can ask the cave survivor about the tide")
	check(g.interact("CH2-TALK:wounded") and g.story_events.size()==1,"survivor Talk queues one scene")
	check(words(g.story_events[0].pages)=="／".join(Story.rows("S22","战场对话")),"survivor plays the approved tide line")
	check(not listener.acted and not g.interactions_for(listener).any(func(option):return option.id=="CH2-TALK:wounded"),"tide Talk is optional, free and once per attempt")
	# All combinations of optional companions and missed introductions.
	for stage in [203,204,205,206,212]:
		g=fixture(stage)
		for absent in [false,true]:
			for id in ["mireille","lisa","carlo"]:g.find_unit(id).hp=0 if absent else int(g.find_unit(id).max_hp)
			var opening=Battle.resolve(g,[],str(g.battle_data.code)+"-BEGIN")
			check(not opening.is_empty() and (not absent or not opening.any(func(p):return p.speaker in ["米蕾","莉莎","卡洛"])),"independent companion substitutions %d absent=%s"%[stage,absent])
			for survived in [false,true]:
				var id=str(Story.TALKS.get(stage,""))
				if not id.is_empty():g.find_unit(id).hp=int(g.find_unit(id).max_hp) if survived else 0
				g.flags.old_sailor_rescued=survived
				var ending=Battle.resolve(g,[],str(g.battle_data.code)+"-END")
				check(not ending.is_empty(),"victory resolves %d absent=%s survived=%s"%[stage,absent,survived])
				if stage==212:
					var expected=Story.rows("S22","胜利",(0 if survived else 2)+(1 if absent else 0))
					var recap_count=(4 if absent else 3) if survived else 0
					check(words(ending.slice(-2))=="／".join(expected) and ending.size()==recap_count+2,"S22 selects the approved outcome and only a living Feen fills in missed Talk")
					Story.recognize(g,"old_sailor")
					check(words(Battle.resolve(g,[],"S22-END"))=="／".join(expected),"S22 skips the recap when Feen has already spoken")
					g.flags.ch2_known.erase("old_sailor")
				if stage==204:
					check(words(ending).contains("随守军撤下")==survived and not words(ending).contains("我叫希雅"),"skipping F24 Talk gives the retreat scene only while Shia survives")
				if stage==203:
					var alias=str(Story.ALIASES[id]);var name=str(g.characters[id].name_zh)
					check(ending.any(func(p):return p.speaker==alias)==(survived and stage==204),"missed introduction / dead witness branch %d survived=%s"%[stage,survived])
					check(survived or not ending.any(func(p):return p.speaker==name),"dead recruit has no living speech %d"%stage)
					Story.recognize(g,id)
					var known_ending=Battle.resolve(g,[],str(g.battle_data.code)+"-END")
					check(not known_ending.any(func(p):return p.speaker==alias),"known NPC never repeats self-introduction %d"%stage)
					g.flags.ch2_known.erase(id)
	# The fatal scene uses the facts Eileen has heard before Pesa falls.
	g=fixture(205);var fatal=Battle.resolve(g,[],"D22-DEFEAT")
	check(words(fatal).contains("她是去买药救人") and words(fatal).contains("整个潮狩军") and words(fatal).contains("裴萨将军，身亡"),"fatal scene explains the order without requiring the prison")
	g.ChapterTwo.interact(g,"pilot_prison")
	check(words(Battle.resolve(g,[],"D22-DEFEAT")).contains("她是去买药救人"),"opening the door does not reveal the pilot's testimony")
	var testimony=Story.resolve(g,"CH2-TALK:sailors1")
	check(words(testimony).contains("黑市") and words(testimony).contains("日冠教团"),"pilot gives the reviewed testimony")
	read_pages(g,testimony.slice(0,-1))
	check(words(Battle.resolve(g,[],"D22-DEFEAT")).contains("她是去买药救人"),"partially read testimony does not switch the line")
	read_pages(g,testimony.slice(-1))
	fatal=Battle.resolve(g,[],"D22-DEFEAT")
	check(words(fatal).contains("她是去调查太阳为什么消失") and not words(fatal).contains("她是去买药救人"),"reading the full testimony switches only Eileen's response")
	check(words(Battle.resolve(g,[],"D22-FIRST")).contains("复仇者") and words(Battle.resolve(g,[],"F25-END")).contains("文书箱在这儿"),"first clash and departure use the reviewed text")
	g.party.erase("mireille")
	var without_healer=Battle.resolve(g,[],"F25-END")
	check(without_healer.filter(func(page):return page.get("f25_boat_closeup",false)).map(func(page):return page.speaker)==["马丁","艾琳"],"the boat still cuts to an onboard conversation when Mireille is absent")
	g.party.append("mireille")
	var with_healer=Battle.resolve(g,[],"F25-END")
	check(with_healer.filter(func(page):return page.get("f25_boat_closeup",false)).map(func(page):return page.speaker)==["米蕾","艾琳","米蕾"],"the ordinary boarding dialogue keeps Mireille's pages in order")
	var capital = with_healer.slice(5)
	check(capital == without_healer.slice(4) and capital.size() == 11,"both onboard branches cut to the same eleven-page capital dispatch")
	check(capital.front().text == "数日后，王都" and capital.back().text == "军港遇袭当晚，潮狩军港的神教仓院","the capital dispatch brackets the time jump with the approved captions")
	check(words(capital).contains("雷蒙：犯人在哪？／传令兵：还在追捕。") and words(capital).contains("军队会提前放行研究院的船"),"the capital dispatch keeps the handwritten revisions")
	# Real UI: action menu, completed Talk, saved callback and return to action.
	g=fixture(203);g.story_events.clear();var actor=near(g,"roan")
	await attach(g);ui._unit_action_menu()
	check(ui.menu_actions.has("interact:CH2-TALK:roan"),"real unit action menu contains Talk")
	ui._menu_action("interact:CH2-TALK:roan",ui.menu_context);await process_frame
	check(ui.view=="plot" and not Story.known(g,"roan"),"real Talk starts without early identity reveal")
	await finish()
	check(g.find_unit("roan").name_zh=="罗恩" and Story.known(g,"roan") and not actor.acted and not g.party.has("roan"),"reading real Talk reveals name, retains action and NPC status")
	check(not ui.menu_actions.has("interact:CH2-TALK:roan") and not ui.menu_items.is_empty(),"Talk returns to action menu and cannot repeat")
	check(not preload("res://core/story_memory_rules.gd").archive(g).get("records",{}).is_empty(),"completed new Talk is recorded in story memories")
	# Persistent callbacks after reload use the same final-page completion path.
	g=fixture(204);g.story_events.clear();near(g,"shia");g.interact("CH2-TALK:shia")
	var ev=g.story_events.pop_front();g.flags.active_plot={"pages":ev.pages,"index":2,"return":"battle","callback":ev.callback};g.save_game()
	var loaded=State.new();loaded.save_path=g.save_path;check(loaded.load_game(),"UI resume checkpoint loads")
	await attach(loaded);ui._resume_journey();await finish()
	check(loaded.flags.quest.ch2_talk_done.shia and loaded.find_unit("shia").side=="neutral" and loaded.find_unit("shia").hidden and not loaded.party.has("shia") and not loaded.flags.has("active_plot"),"resumed Talk makes Shia withdraw once without joining")
	# Hub callbacks: decline, accept, injury, handover, automatic mandatory story.
	g=fixture(203);g.story_events.clear();g.cleared_stages.append(203);g.flags.east_recruit_ready={"roan":true,"shia":true};g.flags.F23_confirmed=true;g.flags.ch2_reef_welcome=true
	Story.recognize(g,"roan");await attach(g);ui.hub_controller.enter_room("H24",false,false)
	var text=await hub("roan")
	check(text.contains("村里的货船") and ui.menu_actions.has("hub:ch2_decline_roan") and not g.party.has("roan"),"hub invitation follows introduction without automatic recruitment")
	text=await hub("ch2_decline_roan");check(text.contains("我会托人告诉你") and not g.party.has("roan"),"decline has authored reply and leaves recruit available")
	await hub("roan");await hub("east_recruit_roan")
	check(g.party.has("roan") and g.party.count("roan")==1,"accepted invitation joins once")
	g.roster.roan.hp=0;g.find_unit("roan").hp=0
	text=await hub("roan");check(text.contains("伤还没好") and not text.contains("未能获救"),"formally recruited injured Roan gets treatment branch")
	g.cleared_stages.append(212);g.flags.old_sailor_rescued=false
	check(not g.flags.get("ch2_s22_handover",false),"battle completion alone is not relic handover")
	text=await hub("invite_s22");check(g.flags.get("ch2_s22_handover",false) and text.contains("没能活着回来"),"actual H24 handover records the dead rescuer's fate")
	check(not g.flags.get("carlo_promise_completed",false),"handover alone does not complete Carlo's promise if Fane died")
	g.flags.east_recruit_ready.shia=true;g.recruit("shia");g.roster.carlo.hp=int(g.roster.carlo.max_hp);g.find_unit("carlo").hp=int(g.find_unit("carlo").max_hp)
	for room in ["H25","H26"]:
		ui.hub_controller.enter_room(room,false,false)
		check(not ui.hub_controller.objects.any(func(o):return o.action=="r05"),"removed R05 has no interaction in "+room)
	g=fixture(204);g.story_events.clear();g.cleared_stages.append(204);g.flags.islanders_survived=false
	await attach(g);ui.hub_controller.enter_room("H25",false,false);await process_frame
	check(ui.view=="plot" and words(ui.plot_pages).contains("南岸有个小道") and not words(ui.plot_pages).contains("贝丝"),"H25 arrival plays directions and keeps the handover for departure")
	check(not g.flags.get("islanders_settled",false),"H25 gate is not committed before reading")
	await finish();check(g.flags.get("islanders_settled",false) and 22 not in g.allowed_world_nodes(),"H25 directions open treatment before the route to F25")
	text=await hub("islanders_settle");check(not text.contains("贝丝") and text.contains("傀儡机器人"),"repeat visit to the knight uses the authored reminder")
	g=fixture(205);g.story_events.clear();g.cleared_stages.append(205);g.ChapterTwo.interact(g,"pilot_prison");g.story_events.clear()
	g.flags.ch2_h25_handover=true
	await attach(g);ui.hub_controller.enter_room("H26",false,false)
	ui.hub_controller.action("chart_recover");await process_frame
	var chart_text=words(ui.plot_pages)
	check(chart_text.contains("还有个同行关在军港") and chart_text.contains("阳光却会分隔两边") and chart_text.contains("贝丝的弟弟"),"H26 plays the reviewed pilot introduction, chart and Bess handover")
	check(ui.plot_pages.front().get("h26_picture")=="warehouse" and ui.plot_pages.any(func(p):return p.get("h26_picture")=="chart"),"H26 opens with a still and moves to the chart picture")
	g.flags.quest.f25_pilot_testimony=true
	var known_chart=words(Story.harbor_chart(g))
	check(known_chart.contains("你在牢里说") and not known_chart.contains("还有个同行关在军港"),"H26 chooses the follow-up once the pilot's F25 testimony was read")
	g.flags.quest.erase("f25_pilot_testimony")
	await finish();await process_frame;await finish()
	check(g.flags.get("sea_chart_collected",false) and g.flags.get("harbor_patients_treated",false),"chart and automatic transfer report complete in sequence")
	check(not g.flags.get("east_departure_confirmed",false),"chart does not silently close optional stages")
	ui.hub_controller.action("ancient_departure");await process_frame
	check(ui.menu_actions.has("hub:east_sail_confirm") and ui.menu_items.has("确认离港"),"explicit departure choice starts with leaving the harbor")
	await hub("east_sail_confirm")
	var departure_text="".join(ui.plot_pages.map(func(page):return str(page.text).replace("\n","")))
	check(departure_text.contains("裴萨遇刺数月后") and departure_text.contains("我先开小船去测下路线") and departure_text.contains("要是船靠不了岸，我坐小船下去"),"H26 uses the reviewed time jump, route survey and landing plan")
	check(departure_text.begins_with("船在南岸。箱子搬上去，我去解缆。"),"H26 says the approved departure cue before leaving the warehouse")
	check(ui.plot_pages.any(func(p):return p.get("h26_caption",false) and p.get("h26_picture")=="dockyard") and ui.plot_pages.back().get("h26_picture")=="chart","H26 departure includes the illustrated caption and final silent chart")
	check(ui.view=="world" and g.flags.get("east_departure_confirmed",false) and 23 in g.allowed_world_nodes() and g.party.has("mireille"),"explicit departure returns to the world and opens F26")
	# Dead pilot branch reads actual documents and preserves all essential clues.
	ui.hub_controller.enter_room("H26",false,false)
	g.flags.erase("sea_chart_collected");g.flags.erase("ch2_h25_handover");g.find_unit("sailors1").hp=0
	text=await hub("chart_recover")
	check(not text.contains("军港引航者：") and text.contains("日光由神分配") and text.contains("盐原邦研究院") and text.contains("海灯岛托我们找的那三个人"),"captain preserves the document evidence and old saves can mention the handover without naming Bess")
	g.find_unit("mireille").hp=0
	g.roster.mireille.hp=0
	g.flags.erase("harbor_patients_treated")
	await hub("harbor_patients")
	check(ui.plot_pages.size()==1 and ui.plot_pages[0].text.is_empty() and ui.plot_pages[0].get("h26_picture")=="gangway" and g.flags.get("harbor_patients_treated",false),"H26 completes the handover with a silent picture when Mireille is absent")
	# Skipping the optional jail leaves a living but unavailable witness.
	g=fixture(205);g.story_events.clear();g.flags.ch2_h25_handover=true
	g.find_unit("F25_boss").hp=0
	check(g.check_outcome().is_empty(),"defeating Pesa without the document box is insufficient")
	actor=g.find_unit("eileen");actor.position=[21,8];actor.acted=false;g.selected_id="eileen"
	check(g.interact("myth_box") and g.check_outcome().is_empty(),"taking the box does not substitute for reaching the boat")
	actor.position=g.battle_data.exit.duplicate();actor.acted=false;g.selected_id="eileen"
	check(g.interact("f25_departure") and g.check_outcome()=="victory" and g.complete_battle(),"infiltration clears with a closed jail through the normal withdrawal interaction")
	check(not g.flags.ch2_harbor_pilot_alive and g.find_unit("sailors1").locked,"a living locked pilot does not count as released")
	var pending_departures = g.story_events.filter(func(event):return event.key == "F25-END")
	check(pending_departures.size() == 1 and words(pending_departures[0].pages).contains("雷蒙：犯人在哪？"),"the unopened jail still queues one full victory scene")
	check(not g.complete_battle() and g.story_events.filter(func(event):return event.key == "F25-END").size() == 1,"settling the battle again cannot queue another capital dispatch")
	var older_pages: Array=pending_departures[0].pages.filter(func(page):return page.get("ch2_scene","")=="F25-END")
	g.flags.active_plot={"pages":older_pages,"index":2,"return":"victory"}
	Story.restore(g)
	Story.restore(g)
	check(g.flags.active_plot.index==2 and older_pages.filter(func(page):return page.get("ch2_scene","")=="F25-CAPITAL").size()==11,"loading an in-progress boat dialogue appends the dispatch once without changing the saved position")
	g.flags.erase("active_plot")
	g.story_events.clear()
	await attach(g);ui.hub_controller.enter_room("H26",false,false)
	text=await hub("chart_recover")
	check(not text.contains("军港引航者：") and text.contains("日光由神分配") and text.contains("盐原邦研究院"),"H26 hands over the essential clues even if the jail was never opened")
	# H23 chosen departure is persisted; cancel/stay never starts it.
	g=fixture(203);g.cleared_stages.erase(203);g.story_events.clear();g.flags.F22_confirmed=true
	await attach(g);ui.hub_controller.enter_room("H23",false,false)
	check(ui.view=="hub" and not g.flags.has("active_plot"),"H23 waits for the player to confirm departure")
	ui._menu_action("new:world","hub_exit");await process_frame
	check(ui.view=="plot" and words(ui.plot_pages).contains("先在那儿的渔村靠岸"),"actual leave choice plays the new destination bridge")
	await finish();check(ui.view=="world" and g.flags.get("ch2_reef_departure",false),"departure callback returns to world and persists once")
	ui.hub_controller.enter_room("H23",false,false)
	ui._menu_action("new:world","hub_exit");await process_frame
	check(ui.view=="world","return visit does not repeat bridge")
	# Retry and rewind own the same identity flags as the battlefield snapshot.
	g=fixture(203);Story.recognize(g,"roan");g.flags["seen_CH2-TALK:roan"]=true;g.flags.quest.ch2_talk_done={"roan":true}
	check(g.retry_battle() and not Story.known(g,"roan") and g.find_unit("roan").name_zh=="持弓的渔民","retry restores the original unknown identity")
	check(not g.flags.get("seen_CH2-TALK:roan",false),"retry restores the once-per-attempt talk command")
	Story.recognize(g,"roan");g.turn=2;g.Rewind.record(g)
	check(g.Rewind.commit(g) and not Story.known(g,"roan") and g.find_unit("roan").name_zh=="持弓的渔民","tactical rewind restores the identity at the real turn boundary")
	check(Story.valid_flags({}) and not Story.valid_flags({"ch2_known":[]}) and not Story.valid_flags({"ch2_known":{"shia":"yes"}}),"new optional flags accept legacy saves and reject malformed identities")
	check(not Story.valid_flags({"ch2_s22_handover":3}) and not Story.valid_flags({"quest":{"ch2_talk_done":{"intruder":true}}}),"malformed handover and unknown talk IDs are rejected")
	# An old opening still in the queue has not yet introduced the bowman.
	g=fixture(203);g.flags.erase("ch2_known");Story.restore(g)
	check(not Story.known(g,"roan") and g.find_unit("roan").name_zh=="持弓的渔民","legacy queued opening does not invent a completed introduction")
	g.flags.erase("ch2_known");g.story_events.clear();Story.restore(g)
	check(Story.known(g,"roan"),"legacy opening already read keeps its existing introduction")
	# H25 auto scene and H26 chart follow-up resume through their saved callbacks.
	g=fixture(204);g.story_events.clear();g.cleared_stages.append(204)
	await attach(g);ui.hub_controller.enter_room("H25",false,false);await process_frame
	check(g.flags.has("active_plot") and g.save_game(),"automatic H25 scene saves before its gate is committed")
	loaded=State.new();loaded.save_path=g.save_path;check(loaded.load_game(),"automatic H25 mid-scene checkpoint loads")
	await attach(loaded);ui._resume_journey();await finish()
	check(loaded.flags.get("islanders_settled",false) and not loaded.flags.has("active_plot"),"H25 resume completes its once-only gate")
	check(ui.hub_controller.objects.any(func(o):return o.name=="贝丝") and ui.hub_controller.objects.any(func(o):return o.name=="鲁本"),"H25 map contains both named speakers")
	loaded.hub_position=Vector2i(6,7);key(KEY_RIGHT);key(KEY_Z);await process_frame
	check(ui.view=="plot" and words(ui.plot_pages).contains("贝丝：这日子没法活了，前段时间又是连续3天没太阳。") and not words(ui.plot_pages).contains("研究院"),"talking to Bess at the pier opens the short exchange")
	await finish()
	key(KEY_UP);key(KEY_RIGHT);key(KEY_RIGHT);key(KEY_Z);await process_frame
	check(ui.view=="plot" and words(ui.plot_pages).contains("鲁本：傀儡机器真是有趣的发明，有些断肢的人都能接回手臂。") and not words(ui.plot_pages).contains("普罗米修斯"),"talking to Ruben at the pier opens the short exchange")
	await finish()
	check(not loaded.flags.get("ch2_h25_handover",false) and 22 not in loaded.allowed_world_nodes(),"optional conversations do not finish the handover or unlock F25")
	loaded.hub_position=Vector2i(6,7);key(KEY_DOWN)
	check(ui.menu_context=="hub_exit" and not loaded.flags.has("active_plot"),"approaching the pier opens the exit choice without playing the conversation")
	ui.menu_selected=1;key(KEY_Z);await process_frame
	check(ui.view=="hub" and 22 not in loaded.allowed_world_nodes(),"staying in H25 neither starts the plot nor unlocks the harbor")
	key(KEY_DOWN);key(KEY_Z);await process_frame
	check(ui.view=="plot" and words(ui.plot_pages).contains("贝丝：") and words(ui.plot_pages).contains("鲁本：") and not loaded.flags.get("ch2_h25_handover",false),"first confirmed exit plays the author's handover")
	ui.dialogue_reveal=999;key(KEY_Z);await process_frame
	var saved_index=int(loaded.flags.active_plot.index)
	var departing=State.new();departing.save_path=loaded.save_path
	check(saved_index>0 and departing.load_game() and int(departing.flags.active_plot.index)==saved_index,"H25 departure resumes from the saved page")
	await attach(departing);ui._resume_journey();await finish()
	check(ui.view=="world" and departing.flags.get("ch2_h25_handover",false) and 22 in departing.allowed_world_nodes(),"finishing the handover leaves H25 and unlocks F25")
	ui.hub_controller.enter_room("H25",false,false);key(KEY_RIGHT);key(KEY_Z);await process_frame
	check(ui.view=="plot" and words(ui.plot_pages).contains("有了我弟弟的消息"),"Bess acknowledges the handover on a return visit")
	await finish()
	key(KEY_DOWN);key(KEY_Z);await process_frame
	check(ui.view=="world" and not departing.flags.has("active_plot"),"revisiting leaves without playing the handover again")
	g=fixture(205);g.story_events.clear();g.cleared_stages.append(205)
	await attach(g);ui.hub_controller.enter_room("H26",false,false);ui.hub_controller.action("chart_recover");await process_frame
	check(g.save_game(),"chart scene saves before automatic patient follow-up")
	loaded=State.new();loaded.save_path=g.save_path;check(loaded.load_game(),"chart checkpoint loads")
	await attach(loaded);ui._resume_journey();await finish();await process_frame;await finish()
	check(loaded.flags.get("sea_chart_collected",false) and loaded.flags.get("harbor_patients_treated",false),"reloaded chart callback still runs automatic patient follow-up")
	# No later chapter is handled by this script, including matching event names.
	g.stage_id=304;check(not Story.handles(g,"F24-MID") and not Story.handles(g,"D22-DEFEAT"),"third through fifth chapters retain their original dialogue resolver")
	# Original mission settlement does not depend on using any new Talk action.
	for stage in [203,204,205,212]:
		g=fixture(stage);g.story_events.clear()
		for enemy in g.living("enemy"):enemy.hp=0
		if stage==204:
			check(g.check_outcome().is_empty(),"F24 does not settle before the reinforcements arrive")
			g.turn=3;g.phase="player";g.next_phase()
			for enemy in g.living("enemy"):enemy.hp=0
		elif stage==205:
			g.ChapterTwo.interact(g,"pilot_prison");g.ChapterTwo.interact(g,"myth_box")
			g.ChapterTwo.interact(g,"f25_departure")
		elif stage==212:
			g.ChapterTwo.interact(g,"relics")
			for id in ["old_sailor","wounded"]:
				var sailor=g.find_unit(id);sailor.side="evacuated";sailor.hidden=true;g.flags.quest.evacuated.append(id)
		check(g.check_outcome()=="victory" and g.complete_battle(),"original objective settles without new Talk %d"%stage)
		check(g.story_events.any(func(event):return event.key==str(g.battle_data.code)+"-END"),"original settlement queues new automatic ending %d"%stage)
		if stage==203:check(g.flags.east_recruit_ready.get("roan",false),"skipped Talk does not block Roan's recruitment")
		if stage==204:
			check(not g.flags.east_recruit_ready.shia and g.flags.quest.objects.beacon,"skipping Talk locks Shia's invitation and victory restores the white lamp")
			var before=g.convoy.celica.duplicate();g.Armaments.award_clear(g,204)
			check(g.convoy.celica==before,"new F24 ending does not duplicate armament delivery")
		if stage==205:check(g.story_events.filter(func(event):return event.key=="D22-DEFEAT").size()==1,"essential confession queues once even without first clash")
		if stage==212:
			check(g.flags.old_sailor_rescued and not g.flags.get("carlo_promise_completed",false) and not g.flags.get("ch2_s22_handover",false),"rescue and relic recovery still wait for actual H24 handover")
			check(not g.story_events.any(func(event):return event.key=="EQUIPMENT-212"),"S22 victory does not announce the retired holy-lance reward")
			g.story_events.clear();g.cleared_stages.append(203);g.flags.ch2_reef_welcome=true;g.flags.F23_confirmed=true
			g.world_node=20;g.route_positions.celica=20
			await attach(g);ui.hub_controller.enter_room("H24",false,false)
			var rings=g.convoy.celica.filter(func(item):return int(item)==56).size()
			text=await hub("reef_route")
			check(text.contains("从碎石海洞带回来的") and text.contains("这枚速度戒你们收下"),"H24 elder plays the approved S22 relic dialogue")
			check(g.flags.get("S22_speed_ring_received",false) and g.convoy.celica.filter(func(item):return int(item)==56).size()==rings+1,"finishing the elder's scene grants one speed ring")
			await hub("reef_route")
			check(g.convoy.celica.filter(func(item):return int(item)==56).size()==rings+1,"talking to the elder again does not grant another speed ring")
	# Source text coverage includes every authored character in the native font.
	var font=State.read_json("res://data/legacy/font_zh.json");var missing={}
	for area in Story.data().values():
		for groups in area.values():
			for group in groups:
				for row in group.lines:
					for ch in str(row):
						if ch.unicode_at(0)>127 and not font.glyphs.has(ch):missing[ch]=true
	check(missing.is_empty(),"all new Chinese dialogue glyphs exist: "+str(missing.keys()))
	var out=FileAccess.open("res://reports/ch2-tail-dialogue-20261116/checks.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"checks":checks,"errors":errors,"scope":"Directed dialogue/interaction, checkpoint and branch verification; no full-campaign combat playthrough."},"  "));out.close()
	print("CH2_TAIL_STORY checks=",checks.size()," failures=",errors)
	if ui!=null:ui.queue_free();await process_frame
	quit(0 if errors.is_empty() else 1)
