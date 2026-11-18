extends SceneTree
## Guarded native-engine captures. All writes use isolated QA checkpoints.
const OUT="res://reports/story-memories-20261113/"
const Rules=preload("res://core/story_memory_rules.gd")
const SOURCE="res://reports/full-playtest-20261023/ch5/current/current-ending-complete.json"
var checks=[]
var errors=[]
var jobs=[]
var source_sha=""
var vp
var ui
func check(ok:bool,label:String):
 checks.append(label)
 if not ok:errors.append(label);push_error(label)
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
 call_deferred("run")
func frame():
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
func setup_game(game_ui):
 ui=game_ui;ui.set_process(false);ui.audio.stop_all();ui.game.save_path=SOURCE
 check(ui.game.load_game(),"source checkpoint loads")
 ui.game.save_path="/private/tmp/story-memory-capture/save.json";ui.game.slot_directory="/private/tmp/story-memory-capture/slots";ui.view="world";ui.busy=false;ui._clear_menu();ui.held_direction=Vector2i.ZERO
 var node=ui.world.nodes[str(ui.game.world_node)];ui.world_actor=Vector2(node.position[0],node.position[1])*16
func capture(name:String):
 ui.queue_redraw();await frame()
 var img=vp.get_texture().get_image();img.save_png(OUT+name+".png")
 var m=ui.story_memories;var violations=[]
 for item in m.text_audit:
  if not item.safe.encloses(item.bounds):violations.append(item.text)
 check(violations.is_empty(),name+": all text inside content-safe regions")
 var data={"name":name,"pixels":[img.get_width(),img.get_height()],"audit":m.audit.duplicate(true),"text_errors":violations,"engine_layout_errors":ui.layout_errors.duplicate()}
 if ui.get_meta("phone",false):data["logical_size"]=ui.get_viewport_rect().size
 jobs.append(data)
func pick(index:int):
 var m=ui.story_memories;m.entry=Rules.data().stories[index];m.category=m.entry.category;m.page=0;m.last_bounds=Rect2();m.reflow()
func sweep():
 var m=ui.story_memories;var failures=[];var measured=0
 for spec in [Vector2i(256,240),Vector2i(426,240),Vector2i(550,279),Vector2i(444,250)]:
  vp.size=spec;await frame()
  for index in range(Rules.data().stories.size()):
   var e=Rules.data().stories[index]
   if not Rules.unlocked(ui.game,e):continue
   ui.view="memory_reader";pick(index);ui.queue_redraw();await frame();measured+=1
   for issue in ui.layout_errors:failures.append(str(spec)+" "+e.id+" "+issue)
   var g=m.geometry()
   if g.body.size.y<12:failures.append(str(spec)+" "+e.id+" body too short")
   for spread in m.spreads:
    for line in spread:
     if ui._text_width(str(line))>g.body.size.x:failures.append(str(spec)+" "+e.id+" long body line")
  m.open_catalog();m.category="main";m.catalog_index=0;m.catalog_offset=0;ui.queue_redraw();await frame()
  for issue in ui.layout_errors:failures.append(str(spec)+" catalog "+issue)
  m.close_reader();ui.queue_redraw();await frame()
  for i in range(m.settings_items().size()):
   var r=m.settings_button(i);var icon=Rect2(Vector2(r.position.x+9,r.get_center().y-8),Vector2(16,16))
   if not r.grow(-4).encloses(icon):failures.append(str(spec)+" icon outside material safe area")
 check(failures.is_empty(),"All unlocked stories, complete captions and catalog text fit at four native viewport sizes")
 var f=FileAccess.open(OUT+"layout-sweep.json",FileAccess.WRITE);f.store_string(JSON.stringify({"measured_entries":measured,"viewports":[[256,240],[426,240],[550,279],[444,250]],"errors":failures},"  "));f.close()
func run():
 source_sha=FileAccess.get_sha256(SOURCE);DirAccess.make_dir_recursive_absolute("/private/tmp/story-memory-capture")
 vp=SubViewport.new();vp.size=Vector2i(426,240);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
 ui=load("res://scenes/main.tscn").instantiate();ui.game.slot_directory="/private/tmp/story-memory-capture/slots";ui.game.save_path="/private/tmp/story-memory-capture/start.json";vp.add_child(ui);await process_frame;setup_game(ui)
 ui._open_system_menu();check(ui.view=="memory_settings","actual world menu opens new settings");await capture("pc-settings")
 ui.story_memories.open_reader();pick(13);await capture("pc-reader")
 pick(49);await capture("pc-ending-reader");ui.story_memories.turn(1)
 check(ui.story_memories.page==1 and ui.story_memories.turn_left>0,"PC genuine multi-page ending starts bitmap page-turn effect")
 for i in range(7):
  ui.story_memories.process(.045);await capture("pc-turn-%02d"%i)
 ui.story_memories.process(.5);await capture("pc-turn-final");ui.story_memories.open_catalog();await capture("pc-catalog")
 # Native width stress: glyphs retain 12px, all title/body lines paginate safely.
 vp.size=Vector2i(256,240);ui.story_memories.cancel();pick(39);await capture("pc-minimum-reader")
 await sweep()
 ui.queue_free();vp.queue_free();await process_frame
 for profile in ["wide","compact"]:
  vp=SubViewport.new();vp.size=Vector2i(2556,1179) if profile=="wide" else Vector2i(1334,750);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
  var phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/story-memory-capture/phone-slots";phone.safe_area_override=Rect2(177,0,2202,1116) if profile=="wide" else Rect2(0,0,1334,750);vp.add_child(phone);await frame();phone.set_process(false);setup_game(phone.game_ui)
  phone.game_ui._open_system_menu();phone._layout();await frame();await capture(profile+"-settings")
  var original=phone.game_rect;check(phone.buttons.size()==8,profile+": settings retains original eight rail buttons")
  ui.story_memories.open_reader();phone._sync_controls();await frame();pick(13);await capture(profile+"-reader")
  check(phone.buttons.is_empty() and phone.safe_area.encloses(phone.game_rect),profile+": reader hides rails and fills safe area")
  check(phone.game_view.size_2d_override==(Vector2i(550,279) if profile=="wide" else Vector2i(444,250)),profile+": integer-scaled immersive viewport has expected size")
  pick(49);await capture(profile+"-ending-reader")
  var m=ui.story_memories;var start=m.page
  var at=phone.game_rect.position+(m.geometry().right.get_center()+ui._canvas_offset())*phone.pixel_scale
  phone._finger(0,at,true);check(m.page==start,profile+": tap waits for finger release")
  phone._finger(0,at,false);check(m.page==start+1 and m.turn_left>0,profile+": one touch advances exactly one page and starts bitmap effect")
  phone._finger(-1,at,false);check(m.page==mini(start+1,m.spreads.size()-1),profile+": emulated release cannot double advance")
  await frame()
  for i in range(7):m.process(.045);await capture(profile+"-turn-%02d"%i)
  m.process(.5);await capture(profile+"-turn-final");start=m.page;phone._finger(1,at,true);phone._finger(1,at+Vector2(120,0),true,true);phone._finger(1,at+Vector2(120,0),false)
  check(m.page==maxi(0,start-1),profile+": right swipe goes back once")
  m.process(.5);m.open_catalog();phone._sync_controls();await capture(profile+"-catalog");check(phone.buttons.is_empty(),profile+": catalog keeps rails hidden")
  m.cancel();m.close_reader();phone._sync_controls();await frame();check(phone.game_rect==original and phone.buttons.size()==8,profile+": exit restores exact original viewport and rail buttons")
  check(phone.layout_errors.is_empty(),profile+": restored controls have no overlaps")
  await capture(profile+"-restored")
  phone.queue_free();vp.queue_free();await process_frame
 check(source_sha==FileAccess.get_sha256(SOURCE),"source checkpoint remains byte-for-byte unchanged")
 var f=FileAccess.open(OUT+"capture-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":errors.is_empty(),"background_guard":true,"visible_windows":false,"source":SOURCE,"source_sha256":source_sha,"checks":checks,"errors":errors,"jobs":jobs},"  "));f.close()
 print("STORY_MEMORY_CAPTURE ",checks.size()," checks; errors ",errors);quit(0 if errors.is_empty() else 1)
