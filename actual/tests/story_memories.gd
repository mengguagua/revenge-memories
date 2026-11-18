extends SceneTree
const Rules=preload("res://core/story_memory_rules.gd")
const State=preload("res://core/game_state.gd")
var errors=[]
var checks=0
var ui
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors.append(label);push_error(label)
func _initialize():call_deferred("run")
func run():
 var g=State.new();g.new_game();g.save_path="/private/tmp/story-memory-tests/save.json";g.slot_directory="/private/tmp/story-memory-tests/slots";DirAccess.make_dir_recursive_absolute("/private/tmp/story-memory-tests")
 var entries=Rules.data().stories
 check(entries.size()==90,"catalog has all 90 main, side and background entries")
 for e in entries:check(FileAccess.file_exists(e.image),"illustration exists "+e.id)
 check(not Rules.unlocked(g,entries[38]) and not Rules.unlocked(g,entries[49]),"fresh game locks late plot and ending")
 check(not g.flags.has(Rules.KEY),"reading unlock projection does not mutate a legacy checkpoint")
 check(not Rules.unlocked(g,entries[55]),"flashback biography stays locked before its first known event")
 g.flags.village_ready=true
 check("\n".join(Rules.paragraphs(g,entries[55])).contains("已加入远征队"),"character history reflects actual recruitment")
 g.flags.erase("village_ready")
 check(not "\n".join(Rules.paragraphs(g,entries[55])).contains("破晓勇士"),"initial character history does not reveal future growth")
 g.mode="world";g.save_game()
 var baseline=State.new();baseline.save_path=g.save_path;baseline.load_game()
 var before=g.roster.duplicate(true);var c={"room":"H01","stage":101,"return":"hub","callback":"grave"};var pages=[{"speaker":"胡纳普","text":"哥哥的事，我要查清楚。"}]
 check(Rules.record(g,pages,c),"completed dialogue is archived")
 check(not Rules.record(g,pages,c) and Rules.archive(g).records.size()==1,"repeated dialogue is deduplicated")
 check(Rules.unlocked(g,entries[1]) and not Rules.completed(g,entries[1]),"recorded opening unlocks only known dialogue before completion")
 check(not "\n".join(Rules.paragraphs(g,entries[1])).contains(entries[1].summary),"uncompleted entry does not expose its completed summary")
 g.mode="world";Rules.remember(g,entries[1].id,2,"main")
 check(g.save_game(),"archive and bookmark save through existing checkpoint writer")
 var loaded=State.new();loaded.save_path=g.save_path
 check(loaded.load_game() and Rules.reading(loaded).page==2 and Rules.archive(loaded).records.size()==1,"archive roundtrips through existing save validation")
 check(loaded.roster==baseline.roster and loaded.cleared_stages==baseline.cleared_stages,"archive does not change party or campaign progress")
 var broken=Rules.archive(g).duplicate(true);broken.records[broken.records.keys()[0]].pages=[{"text":3}]
 check(not Rules.valid(broken),"malformed archive is rejected before checkpoint mutation")
 g.cleared_stages.append(408);g.flags.prometheus_outcome="destroyed"
 var text="\n".join(Rules.paragraphs(g,entries[38]));check(text.contains("已经毁坏") and not text.contains("接受维护"),"destroyed branch excludes maintenance result")
 g.flags.prometheus_outcome="maintenance";text="\n".join(Rules.paragraphs(g,entries[38]));check(text.contains("接受维护") and not text.contains("已经毁坏"),"maintenance branch excludes destroyed result")
 var source="res://reports/full-playtest-20261023/ch5/current/current-ending-complete.json";var sha=FileAccess.get_sha256(source)
 var viewport=SubViewport.new();viewport.size=Vector2i(426,240);root.add_child(viewport)
 ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path=g.save_path;ui.game.slot_directory=g.slot_directory;viewport.add_child(ui);ui.set_process(false);ui.audio.stop_all();ui.game.save_path=source
 check(ui.game.load_game(),"completed campaign checkpoint remains loadable")
 ui.game.save_path="/private/tmp/story-memory-tests/preview.json";ui.view="world";var m=ui.story_memories
 m.open_settings();check(ui.view=="memory_settings" and m.settings_items().size()>=7,"world settings contains uniform real action entries")
 m.open_reader();check(ui.view=="memory_reader" and not m.entry.is_empty(),"legacy progress opens a certified story")
 m.page=0;m.turn(1);check(m.page==mini(1,m.spreads.size()-1),"reader advances by exactly one spread")
 m.open_catalog();m.category="side";m.chapter=4;check(m.filtered().size()==2,"catalog filters by category and chapter without search")
 m.cancel();m.close_reader();check(ui.view=="memory_settings","reader returns to settings")
 check(FileAccess.get_sha256(source)==sha,"source campaign checkpoint is unchanged")
 # Verify the actual completion hook, with a pending callback and unchanged gameplay.
 ui.plot_pages=[{"speaker":"胡纳普","text":"记下这段经过。"}];ui.memory_plot_context={"room":"H01","return":"hub","callback":""};ui.plot_index=0;ui.dialogue_reveal=999;ui.plot_persistent=false;ui.plot_return="world";ui.plot_callback="";ui.view="plot"
 var count=Rules.archive(ui.game).get("records",{}).size();ui.dialogue_reveal=0;ui._advance_plot()
 check(Rules.archive(ui.game).get("records",{}).size()==count and ui.view=="plot","unfinished dialogue reveals text without archiving")
 ui._advance_plot()
 check(Rules.archive(ui.game).records.size()==count+1 and ui.view=="world","actual final-page controller records a completed conversation")
 check(not Rules.record(g,[{"speaker":"界面提示","text":"操作说明"}],c),"system instructions do not become story events")
 var page_count=Rules.archive(g).records.size()
 check(not Rules.record(g,[{"speaker":"胡纳普","text":"哥哥的事，"},{"speaker":"胡纳普","text":"我要查清楚。"}],c) and Rules.archive(g).records.size()==page_count,"pagination and resized line breaks do not duplicate an event")
 # An active plot checkpoint keeps its original location across resume.
 ui.play_pages([{"speaker":"艾琳","text":"先让伤者上岸。"}],"world")
 await process_frame
 check(ui.game.flags.has("active_plot") and ui.game.flags.active_plot.has("memory_context"),"pending dialogue saves its memory context")
 var pending=State.new();pending.save_path=ui.game.save_path
 check(pending.load_game() and int(pending.flags.active_plot.memory_context.stage)==int(ui.game.flags.active_plot.memory_context.stage) and pending.flags.active_plot.memory_context.room==ui.game.flags.active_plot.memory_context.room and pending.flags.active_plot.memory_context.callback==ui.game.flags.active_plot.memory_context.callback,"pending archive context remains compatible with checkpoint loading")
 ui.dialogue_reveal=999;ui._advance_plot();await process_frame
 var chapter_source="res://reports/chapter4-environment-20261023/hubs/H48.json";var chapter_sha=FileAccess.get_sha256(chapter_source);ui.game.save_path=chapter_source
 check(ui.game.load_game() and ui.game.can_switch_route(),"mid-campaign checkpoint retains route switching")
 ui.game.save_path="/private/tmp/story-memory-tests/mid-campaign.json";ui.view="world";m.open_settings();viewport.size=Vector2i(256,240);await process_frame
 check(m.settings_items().size()==9 and ui._visible_native_rect().encloses(m.settings_rect()),"all current settings fit the minimum PC viewport")
 for i in range(m.settings_items().size()):
  var r=m.settings_button(i);var icon=m.settings_icon(i)
  check(m.settings_rect().grow(-4).encloses(r) and r.grow(-3).encloses(icon),"settings menu icon/material safety "+str(i))
 check(FileAccess.get_sha256(chapter_source)==chapter_sha,"mid-campaign source checkpoint remains unchanged")
 ui.queue_free();viewport.queue_free();await process_frame
 var f=FileAccess.open("res://reports/story-memories-20261113/rules-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":errors.is_empty(),"checks":checks,"errors":errors},"  "));f.close()
 print("STORY_MEMORY_CHECKS ",checks," errors ",errors);quit(0 if errors.is_empty() else 1)
