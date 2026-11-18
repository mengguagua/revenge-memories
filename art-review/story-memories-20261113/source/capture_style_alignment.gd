extends SceneTree
const ROOT="/Users/gcc/gaocc/project/revenge-memories/"
const OUT=ROOT+"actual/reports/story-memories-20261113/style-alignment/"
const SOURCE="res://reports/full-playtest-20261023/ch5/current/current-ending-complete.json"
var ui
var vp
var checks=[]
var errors=[]
var images=[]
func check(ok:bool,label:String):
 checks.append(label)
 if not ok:errors.append(label);push_error(label)
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
 call_deferred("run")
func frame():
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
func setup(owner):
 ui=owner;ui.set_process(false);ui.audio.stop_all();ui.game.save_path=SOURCE
 check(ui.game.load_game(),"read-only source loads")
 ui.game.save_path="/private/tmp/story-style-check/save.json";ui.game.slot_directory="/private/tmp/story-style-check/slots";ui.view="world";ui.busy=false;ui._clear_menu()
 var node=ui.world.nodes[str(ui.game.world_node)];ui.world_actor=Vector2(node.position[0],node.position[1])*16
func capture(name:String):
 ui.queue_redraw();await frame();var m=ui.story_memories
 var violations=[]
 for t in m.text_audit:
  if not t.safe.encloses(t.bounds):violations.append(t.text)
 check(violations.is_empty() and ui.layout_errors.is_empty(),name+": typography and content-safe areas")
 var img=vp.get_texture().get_image();img.save_png(OUT+name+".png")
 images.append({"name":name,"pixels":[img.get_width(),img.get_height()],"audit":m.audit.duplicate(true),"errors":violations+ui.layout_errors})
func catalog():
 var m=ui.story_memories;m.open_reader();m.entry=m.entries[1];m.page=0;m.last_bounds=Rect2();m.open_catalog();m.catalog_offset=0;m.catalog_index=1
func settings_check(name:String):
 var m=ui.story_memories
 check(ui._visible_native_rect().encloses(m.settings_rect()),name+": panel inside viewport")
 var rects=[]
 for i in range(m.settings_items().size()):
  var r=m.settings_button(i);check(m.settings_rect().grow(-6).encloses(r) and r.grow(-3).encloses(m.settings_icon(i)),name+": bitmap icon safe area "+str(i))
  for previous in rects:check(not r.intersects(previous),name+": settings rows never overlap")
  rects.append(r)
 var back=m.settings_button(m.settings_items().size()-1)
 check(absf(back.get_center().x-m.settings_rect().get_center().x)<1,name+": return button centered")
func catalog_checks(name:String):
 var m=ui.story_memories;var g=m.catalog_geometry();var list=m.filtered()
 check(g.chapters.end.x<g.list.position.x,name+": chapter sidebar remains left of story list")
 check(m.catalog_visible().size()>0,name+": complete story rows visible")
 check(m.controls.all(func(c):return c.kind!="scroll"),name+": removed extra paging buttons")
 m.catalog_focus="entries";var old=m.chapter;m.direction(Vector2i.RIGHT);check(m.chapter!=old,name+": keyboard selects chapters")
 m.change_category("side");m.change_chapter(4);check(m.filtered().size()==2,name+": category and chapter filtering")
 m.catalog_index=1;m.ensure_catalog_visible();ui.queue_redraw()
 m.mouse(m.catalog_geometry().close.get_center());check(ui.view=="memory_reader",name+": return-to-book touch target works")
 catalog();ui.queue_redraw()
 var p=m.catalog_geometry().chapters.get_center();m.pointer(p,true);m.pointer(p-Vector2(0,40),true,true);m.pointer(p-Vector2(0,40),false)
 check(m.chapter_offset>0,name+": chapter list touch-scroll works without choosing a story")
 m.chapter_offset=0;m.catalog_index=0;m.catalog_offset=0
 for i in range(4):m.direction(Vector2i.DOWN)
 check(m.catalog_offset>0,name+": story list scrolls to keyboard selection")
 catalog()
func run():
 DirAccess.make_dir_recursive_absolute("/private/tmp/story-style-check");var sha=FileAccess.get_sha256(SOURCE)
 for spec in [Vector2i(426,240),Vector2i(256,240)]:
  vp=SubViewport.new();vp.size=spec;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
  ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path="/private/tmp/story-style-check/start.json";ui.game.slot_directory="/private/tmp/story-style-check/slots";vp.add_child(ui);setup(ui)
  var name="pc" if spec.x==426 else "minimum"
  ui.story_memories.open_settings();await capture(name+"-settings");settings_check(name)
  catalog();await capture(name+"-catalog");catalog_checks(name)
  for c in ["side","background"]:
   ui.story_memories.change_category(c);await capture(name+"-catalog-"+c)
  ui.queue_free();vp.queue_free();await process_frame
 for profile in ["wide","compact"]:
  vp=SubViewport.new();vp.size=Vector2i(2556,1179) if profile=="wide" else Vector2i(1334,750);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
  var phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/story-style-check/slots";phone.safe_area_override=Rect2(177,0,2202,1116) if profile=="wide" else Rect2(0,0,1334,750);vp.add_child(phone);await frame();phone.set_process(false);setup(phone.game_ui)
  ui.story_memories.open_settings();phone._layout();await capture(profile+"-settings");settings_check(profile)
  var normal=phone.game_rect;catalog();phone._sync_controls();await frame();await capture(profile+"-catalog");catalog_checks(profile)
  check(phone.buttons.is_empty(),profile+": catalog still hides control rails")
  for c in ["side","background"]:
   ui.story_memories.change_category(c);await capture(profile+"-catalog-"+c)
  catalog();ui.story_memories.cancel();ui.story_memories.close_reader();phone._sync_controls();await frame();check(phone.buttons.size()==8 and phone.game_rect==normal,profile+": settings restores original rails and viewport")
  var middle="res://reports/chapter4-environment-20261023/hubs/H48.json";var before=FileAccess.get_sha256(middle);ui.game.save_path=middle;check(ui.game.load_game(),profile+": two-route checkpoint loads");ui.game.save_path="/private/tmp/story-style-check/routes.json";ui.view="world";ui.story_memories.open_settings();phone._sync_controls();await capture(profile+"-route-settings");settings_check(profile+" route");check(FileAccess.get_sha256(middle)==before,profile+": two-route source remains unchanged")
  vp.queue_free();await process_frame
 check(sha==FileAccess.get_sha256(SOURCE),"source checkpoint remains unchanged")
 var f=FileAccess.open(OUT+"checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":errors.is_empty(),"checks":checks,"errors":errors,"images":images,"background_guard":true,"visible_windows":false},"  "));f.close()
 print("STYLE_ALIGNMENT ",checks.size()," checks; ",errors);quit(0 if errors.is_empty() else 1)
