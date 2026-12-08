extends SceneTree
const Canvas=preload("res://reports/f25-redesign-20261130/source/canvas.gd")
const OUT="res://reports/f25-redesign-20261130/images/"
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 call_deferred("run")
func run():
 var vp=SubViewport.new();vp.size=Vector2i(608,512);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
 var canvas=Canvas.new();vp.add_child(canvas);await process_frame
 canvas.prepare(205);canvas.game.battle_data=JSON.parse_string(FileAccess.get_file_as_string("res://reports/f25-redesign-20261130/source/F25-before.json"))
 for label in ["before","after"]:
  if label=="after":canvas.prepare(205)
  canvas.size=Vector2(vp.size);canvas.queue_redraw()
  for i in range(4):await process_frame
  await RenderingServer.frame_post_draw
  assert(vp.get_texture().get_image().save_png(OUT+label+"-map.png")==OK)
 print("F25_MAP_CAPTURE PASS current Godot full maps")
 canvas.queue_free();await process_frame;quit()
