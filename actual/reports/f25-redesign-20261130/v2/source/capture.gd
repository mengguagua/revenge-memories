extends SceneTree
const Canvas=preload("res://reports/f25-redesign-20261130/source/canvas.gd")
const OUT="res://reports/f25-redesign-20261130/v2/images/"
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 call_deferred("run")
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var vp=SubViewport.new();vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
 var canvas=Canvas.new();vp.add_child(canvas);await process_frame
 for label in ["before","after","opened","sight-all","sight-1","sight-2","sight-3","sight-4","sight-5","sight-6","spawn-all","spawn-2","spawn-4","spawn-6","spawn-8","spawn-10"]:
  canvas.prepare(205)
  canvas.sight_view=-2
  canvas.reinforcement_view=0
  if label=="sight-all":canvas.sight_view=-1
  elif label.begins_with("sight-"):canvas.sight_view=int(label.trim_prefix("sight-"))-1
  elif label=="spawn-all":canvas.reinforcement_view=-1
  elif label.begins_with("spawn-"):canvas.reinforcement_view=int(label.trim_prefix("spawn-"))
  if label=="before":canvas.game.battle_data=JSON.parse_string(FileAccess.get_file_as_string("res://reports/f25-redesign-20261130/v2/source/F25-before-western.json"))
  canvas.game.battle_data.objects=canvas.game.battle_data.objects.filter(func(o):return o.kind=="visit" or not str(o.get("sprite","")).is_empty())
  if label=="opened":
   canvas.game.ChapterTwo.interact(canvas.game,"pilot_prison")
   canvas.game.battle_data.objects=canvas.game.battle_data.objects.filter(func(o):return o.id!="pilot_prison")
  vp.size=Vector2i(canvas.game.battle_data.map.width*16+64,canvas.game.battle_data.map.height*16+64);canvas.size=Vector2(vp.size)
  for i in range(4):await process_frame
  canvas.queue_redraw();await RenderingServer.frame_post_draw
  assert(vp.get_texture().get_image().save_png(OUT+label+"-map.png")==OK)
 var watchers=canvas.game.living("enemy").filter(canvas.game.F25Infiltration.can_see)
 var details=[]
 for unit in watchers:
  var cells=canvas.game.F25Infiltration.sight_cells(canvas.game,unit)
  details.append({"id":unit.id,"name":unit.name_zh,"position":unit.position,"facing":canvas.game.F25Infiltration.facing_text(unit),"depth":unit.f25_sight,"cells":cells.map(func(cell):return [cell.x,cell.y])})
 var output=FileAccess.open(OUT+"../sight-coverage.json",FileAccess.WRITE)
 output.store_string(JSON.stringify(details,"  "))
 output.close()
 print("F25_V2_FULLMAP before,after,open iron gate PASS")
 canvas.queue_free();await process_frame;quit()
