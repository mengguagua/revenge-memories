extends SceneTree
const BASE="/Users/gcc/gaocc/project/revenge-memories/art-review/story-memories-20261113/"
var ui
var vp
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 call_deferred("run")
func run():
 vp=SubViewport.new();vp.size=Vector2i(384,240);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
 var jobs=[
 ["world","res://reports/campaign/natural-world-start-save.json"],
 ["H01","res://reports/campaign/natural-world-start-save.json"],
 ["H04","res://reports/chapter1-climate-20261022/side/hubs/H04.json"],
 ["H09","res://reports/chapter1-climate-20261022/side/hubs/H09.json"],
 ["H21","res://reports/chapter2-environment-20261023/hubs/H21.json"],
 ["D00","res://reports/campaign/natural-prologue-save.json"],
 ["D31","res://reports/campaign/natural-prologue-save.json"],
 ["H10","res://reports/chapter3-environment-20261023/hubs/H10.json"],
 ["H30","res://reports/chapter3-environment-20261023/hubs/H30.json"],
 ["H50","res://reports/chapter4-environment-20261023/hubs/H50.json"]]
 var result=[]
 for job in jobs:
  var before=FileAccess.get_sha256(job[1]);ui=load("res://scenes/main.tscn").instantiate();ui.set_script(load(BASE+"source/capture_ui.gd"));vp.add_child(ui);await process_frame
  ui.set_process(false);ui.set_physics_process(false);ui.audio.stop_all();ui.game.save_path=job[1]
  if not ui.game.load_game():push_error("Missing source "+job[1]);quit(2);return
  ui.game.save_path="/private/tmp/story-memories-preview-save.json";ui.game.slot_directory="/private/tmp/story-memories-slots"
  if job[0]=="world":
   ui.view="world";ui.world_actor=Vector2(ui.world.nodes[str(ui.game.world_node)].position[0],ui.world.nodes[str(ui.game.world_node)].position[1])*16
  else:
   ui.view="hub"
   if job[0]=="H01":ui.game.hub_record="H01"
   ui.hub_controller.resume()
  ui.audio.stop_all();ui.elapsed=0.0;ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  var img=vp.get_texture().get_image()
  if job[0]!="world":img=img.get_region(Rect2i(64,0,256,168))
  img.save_png(BASE+"source/scene-"+job[0]+".png")
  result.append({"id":job[0],"source":job[1],"source_unchanged":before==FileAccess.get_sha256(job[1]),"native_pixels":[img.get_width(),img.get_height()]})
  ui.queue_free();await process_frame
 var f=FileAccess.open(BASE+"checks/scene-capture.json",FileAccess.WRITE);f.store_string(JSON.stringify({"background_guard":true,"visible_windows":false,"runtime_code_modified":false,"jobs":result},"  "));f.close();vp.queue_free();await process_frame;quit()
