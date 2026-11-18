extends SceneTree
const BASE="/Users/gcc/gaocc/project/revenge-memories/actual/reports/story-memories-20261113/"
const SOURCE="res://reports/chapter4-environment-20261023/hubs/H48.json"
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
 call_deferred("run")
func run():
 var checks=[];var errors=[];var sha=FileAccess.get_sha256(SOURCE)
 for phone_mode in [false,true]:
  var vp=SubViewport.new();vp.size=Vector2i(1334,750) if phone_mode else Vector2i(256,240);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
  var phone;var ui
  if phone_mode:
   phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/story-memory-capture/slots";vp.add_child(phone);ui=phone.game_ui;phone.set_process(false)
  else:
   ui=load("res://scenes/main.tscn").instantiate();ui.game.slot_directory="/private/tmp/story-memory-capture/slots";ui.game.save_path="/private/tmp/story-memory-capture/start.json";vp.add_child(ui)
  ui.set_process(false);ui.audio.stop_all();ui.game.save_path=SOURCE
  if not ui.game.load_game():quit(3);return
  ui.game.save_path="/private/tmp/story-memory-capture/route-settings.json";ui.view="world";ui.busy=false;ui._clear_menu();ui._open_system_menu()
  if phone_mode:phone._layout()
  ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
  var m=ui.story_memories;var name="compact-route-settings" if phone_mode else "pc-route-settings";vp.get_texture().get_image().save_png(BASE+name+".png")
  var passed=ui._visible_native_rect().encloses(m.settings_rect()) and ui.layout_errors.is_empty() and m.settings_items().size()==8
  for i in range(8):
   var r=m.settings_button(i);passed=passed and m.settings_rect().grow(-4).encloses(r) and r.grow(-3).encloses(m.settings_icon(i))
  checks.append({"name":name,"eight_rows_fit":passed,"engine_errors":ui.layout_errors.duplicate()})
  if not passed:errors.append(name)
  vp.queue_free();await process_frame
 var f=FileAccess.open(BASE+"route-settings-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":errors.is_empty(),"source_unchanged":sha==FileAccess.get_sha256(SOURCE),"checks":checks,"errors":errors},"  "));f.close();quit(0 if errors.is_empty() else 1)
