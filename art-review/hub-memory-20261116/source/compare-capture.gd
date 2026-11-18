extends SceneTree
class MemoryState extends "res://core/game_state.gd":
 func save_game()->bool:return true
class OldAmbient extends "res://core/world_ambient.gd":
 func reef_visual(visual:Dictionary,_world:Dictionary)->Dictionary:return visual
 func surface(_ui,_origin:Vector2)->void:pass
 func air(_ui,_origin:Vector2)->void:pass
 func tree(_ui,_prop:Dictionary,_sprite:Dictionary,_origin:Vector2,_tint:Color)->bool:return false
class OldMemory extends "res://core/story_memories.gd":
 func can_turn(step:int)->bool:return page+step>=0 and page+step<spreads.size()
 func turn(step:int):
  if can_turn(step):super.turn(step)
 func click(_key:String="menu_confirm"):pass
 func open_catalog():
  category="main";chapter=-1;catalog_index=0;catalog_offset=0;chapter_offset=0;catalog_initialized=false
  super.open_catalog()
const OUT="/private/tmp/hub-memory-compare-20261116/"
const Rules=preload("res://core/story_memory_rules.gd")
var ui
var screen
var phone
var errors=[]
var captures=[]
var events=[]
var profile="mobile"
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 Engine.max_fps=60;create_timer(40).timeout.connect(func():quit(2));call_deferred("run")
func fresh():
 var g=MemoryState.new();g.new_game();g.chapter=2;g.route="celica";g.stage_id=202;g.world_node=19;g.battle_data=g.stages[202].duplicate(true)
 g.parties.celica=["eileen","mireille","lisa","carlo","lord"];g.party=g.parties.celica.duplicate()
 for id in g.party:g.roster[id]=g._initial_character(id)
 g.mode="world";g.flags.east_recruit_ready={"lord":true};g.flags.F22_confirmed=true
 return g
func reset(before:bool):
 ui.game=fresh();ui.review_before=before;ui.world_ambient=OldAmbient.new() if before else load("res://core/world_ambient.gd").new()
 ui.story_memories=OldMemory.new(ui) if before else load("res://core/story_memories.gd").new(ui)
 ui.view="hub";ui.ui_mode="inspect";ui.busy=false;ui.batch_running=false;ui._clear_menu();ui.notice_time=0;ui.phase_time=0;ui.elapsed=.5
func unlock():
 for e in Rules.data().stories:
  if int(e.chapter)>2 or e.category=="background":continue
  if int(e.get("stage",0))>0 and not ui.game.cleared_stages.has(int(e.stage)):ui.game.cleared_stages.append(int(e.stage))
  if not str(e.get("flag","")).is_empty():ui.game.flags[str(e.flag)]=true
 for flag in ["F22_confirmed","F23_confirmed","sea_chart_collected","chapter2_complete"]:ui.game.flags[flag]=true
func frame():
 if phone!=null:phone._sync_controls();phone.queue_redraw()
 ui.queue_redraw()
 for i in range(2):await process_frame
func snap(name:String,before:bool=false):
 await frame();await RenderingServer.frame_post_draw
 var image=screen.get_texture().get_image();image.save_png(OUT+profile+"-"+name+".png")
 var issues=ui.layout_errors.duplicate()
 if phone!=null:issues.append_array(phone.layout_errors)
 if not before and not issues.is_empty():errors.append({"name":name,"issues":issues})
 captures.append({"name":profile+"-"+name,"profile":profile,"pixels":[image.get_width(),image.get_height()],"before_reconstruction":before,"view":ui.view,"errors":issues})
func hub(before:bool,room:String):
 reset(before);ui.hub_controller.enter_room(room,false,false)
 if before and room=="H23":
  for o in ui.hub_controller.objects:
   if o.action=="lord":o.position=[10,5]
   if o.action=="prisoners_treat":
    o.name="伤者安置处";o.sprite="medicine_wagon";o.sprite_path="res://assets/battle_tiles/modules/medicine_wagon.png";o.footprint=[2,1]
  ui.hub_controller.scenery=ui.hub_controller.scenery.filter(func(o):return o.get("name","")!="medicine_wagon")
 await snap(("before-" if before else "after-")+room,before)
 if room=="H23":
  ui.plot_pages=ui._paginate_plot({"speaker":"薇娅的舵手","text":"是我。岛上买不到药，有几个伙计重病。薇娅船长带他们上船，想去西大陆的海峡城试试。"});ui.plot_index=0;ui.plot_persistent=false;ui.plot_return="hub";ui.dialogue_reveal=999;ui.view="plot"
  await snap(("before-" if before else "after-")+"sailor",before)
func traits(before:bool):
 reset(before);ui.hub_controller.enter_room("H23",false,false)
 var notes=ui.field_notes;notes.open_pending("lord","2");notes.choice=0;notes.accept();notes.choice=0
 if before:notes.standalone_pending=false
 notes.accept()
 if not before and ui.view!="hub":errors.append("trait catch-up did not return to hub")
 await snap(("before-" if before else "after-")+"trait-finished",before)
func world(before:bool):
 reset(before);ui.view="world";ui.game.mode="world";ui.game.world_node=20;ui.world_actor=Vector2(44,46)*16;ui.world_path.clear();ui.elapsed=1.35
 await snap(("before-" if before else "after-")+"reef",before)
func battle(before:bool):
 reset(before);ui.game.world_node=int(ui.game.stages[203].node)
 if not ui.game.start_battle(203):errors.append("F23 fixture failed to deploy");return
 ui.game.story_events.clear();ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.batch_running=false;ui.game.selected_id=""
 for id in ["F23_e9","F23_e10"]:
  var enemy=ui.game.find_unit(id)
  if before:enemy.class_id=2;enemy.class="knight";enemy.name_zh="重装兵";enemy.class_name_zh="重装兵"
 ui.game.cursor=Vector2i(25,8);ui.battle_camera=Vector2(20,8)*16-Vector2(120,100)
 await snap(("before-" if before else "after-")+"F23-deployment",before)
 ui.status_id="F23_e9";ui.ui_mode="status"
 await snap(("before-" if before else "after-")+"F23-status",before)
func memories(before:bool):
 reset(before);unlock();ui.view="world";ui.game.mode="world"
 var m=ui.story_memories;m.open_reader();m.catalog_initialized=true;m.category="main";m.chapter=2;m.open_catalog()
 var list=m.filtered();m.catalog_index=list.find(Rules.data().stories.filter(func(e):return e.category=="main" and e.code=="F22")[0]);m.choose_catalog()
 m.page=m.spreads.size()-1;await snap(("before-" if before else "after-")+"last-page",before)
 m.turn(1);m.clear_motion();await snap(("before-" if before else "after-")+"continue",before)
 m.category="main";m.chapter=2;m.catalog_initialized=true;m.open_catalog()
 await snap(("before-" if before else "after-")+"directory",before)
func books(before:bool):
 reset(before);unlock();ui.view="memory_reader";ui.game.mode="world"
 var m=ui.story_memories
 var old={"D00":"胡纳普在海峡城的庆典上再次见到艾琳。她带来求医的伤者，守卫却要扣下她。两人还没说完，广场上的仪式已经开始。","F22":"艾琳追上押送舰，请求见被押走的舵手。舰队拒绝放人，船团与押送舰交战，寻找让俘虏离船的道路。\n\n亲历对话\n\n洛德：“跟着绿旗走，有人在那儿接应。”\n\n艾琳：“那位舵手接出来了吗？我想问问母亲的事。”"}
 for code in ["D00","F22"]:
  m.entry=Rules.data().stories.filter(func(e):return e.category=="main" and e.code==code)[0].duplicate(true)
  if before:m.entry.erase("narrative");m.entry.summary=old[code]
  m.page=0;m.last_bounds=Rect2();m.reflow();await snap(("before-" if before else "after-")+"book-"+code,before)
  if code=="D00" and not before:
   m.page=m.spreads.size()-1;await snap("after-redacted",false)
func audio_sample():
 reset(false);unlock();ui.view="world";ui.game.mode="world";ui.audio.stop_all();ui.audio.set_music_enabled(false);ui.audio.set_sfx_enabled(true)
 var bus=AudioServer.bus_count;AudioServer.add_bus();AudioServer.set_bus_name(bus,"MemoryReview");AudioServer.set_bus_send(bus,"Master")
 var recorder=AudioEffectRecord.new();recorder.format=AudioStreamWAV.FORMAT_16_BITS;AudioServer.add_bus_effect(bus,recorder)
 for child in ui.audio.get_children():
  if child is AudioStreamPlayer:child.bus="MemoryReview"
 var start=Time.get_ticks_msec();ui.audio.sfx_played.connect(func(key):events.append({"at_ms":Time.get_ticks_msec()-start,"sfx":key}))
 recorder.set_recording_active(true)
 var m=ui.story_memories;m.open_reader();await create_timer(.25).timeout
 m.open_catalog();await create_timer(.5).timeout
 m.change_category("side");await create_timer(.5).timeout
 m.change_chapter(2);await create_timer(.5).timeout
 m.catalog_index=0;m.choose_catalog();await create_timer(.5).timeout
 m.turn(1);await create_timer(.5).timeout
 m.cancel();await create_timer(.5).timeout
 recorder.set_recording_active(false);var wav=recorder.get_recording();var error=wav.save_to_wav(OUT+"memory-clicks.wav")
 if error!=OK or events.size()<5:errors.append("memory sound capture failed")
 ui.audio.stop_all();AudioServer.remove_bus(bus)
func run():
 for layout in ["mobile","pc"]:
  profile=layout;phone=null
  screen=SubViewport.new();screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen)
  if profile=="mobile":
   screen.size=Vector2i(2556,1179)
   phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(177,0,2202,1116);phone.journal_directory_override=OUT+"slots";screen.add_child(phone);await process_frame
   phone.set_process(false);phone.game_ui.queue_free();await process_frame
  else:
   screen.size=Vector2i(1704,960);screen.size_2d_override=Vector2i(426,240);screen.size_2d_override_stretch=true
  ui=load(OUT+"review_ui.gd").new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.set_meta("phone",profile=="mobile");ui.game.slot_directory=OUT+"slots";ui.game.save_path=OUT+"unused.json"
  if phone!=null:phone.game_ui=ui;phone.game_view.add_child(ui);phone._layout()
  else:screen.add_child(ui)
  await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
  for before in [true,false]:
   if OS.get_environment("BOOK_ONLY")=="1":await books(before);continue
   for room in ["H23","H04","H22"]:await hub(before,room)
   await traits(before);await world(before);await battle(before);await memories(before)
  if profile=="mobile" and OS.get_environment("BOOK_ONLY")!="1":await audio_sample()
  ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
 var f=FileAccess.open(OUT+("book-checks.json" if OS.get_environment("BOOK_ONLY")=="1" else "checks.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"errors":errors,"captures":captures,"audio_events":events,"source":"Godot background render: mobile 2556x1179 and PC 1704x960; before branches reproduce old configuration only; no device access or installation"},"  "));f.close()
 print("COMPARISON_CAPTURE ",captures.size()," captures; errors=",errors);quit(0 if errors.is_empty() else 1)
