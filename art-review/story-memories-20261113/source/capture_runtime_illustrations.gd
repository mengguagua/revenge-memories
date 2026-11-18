extends SceneTree
const BASE="/Users/gcc/gaocc/project/revenge-memories/art-review/story-memories-20261113/"
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
 call_deferred("run")
func run():
 var vp=SubViewport.new();vp.size=Vector2i(384,240);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
 var jobs=[["H06","res://reports/chapter1-climate-20261022/side/hubs/H06.json"],["H31","res://reports/chapter3-environment-20261023/hubs/H31.json"],["H48","res://reports/chapter4-environment-20261023/hubs/H48.json"]];var report=[]
 for job in jobs:
  var sha=FileAccess.get_sha256(job[1]);var ui=load("res://scenes/main.tscn").instantiate();ui.set_script(load(BASE+"source/capture_ui.gd"));ui.game.slot_directory="/private/tmp/story-memory-capture/slots";ui.game.save_path="/private/tmp/story-memory-capture/start.json";vp.add_child(ui);await process_frame
  ui.set_process(false);ui.audio.stop_all();ui.game.save_path=job[1]
  if not ui.game.load_game():quit(3);return
  ui.game.save_path="/private/tmp/story-memory-capture/illustration.json";ui.hub_controller.resume();ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  var img=vp.get_texture().get_image().get_region(Rect2i(64,0,256,168));img.save_png(BASE+"source/scene-"+job[0]+".png")
  report.append({"id":job[0],"source":job[1],"source_unchanged":sha==FileAccess.get_sha256(job[1])});ui.queue_free();await process_frame
 var f=FileAccess.open(BASE+"checks/runtime-illustrations.json",FileAccess.WRITE);f.store_string(JSON.stringify({"background_guard":true,"jobs":report},"  "));f.close();quit()
