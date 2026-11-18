extends "res://../art-review/f23-feedback-20261117/source/capture.gd"
const Npcs=preload("res://core/postbattle_npcs.gd")
const OUT="/private/tmp/reef-village-20261117/"
func shot(name:String):
 if phone!=null:phone._sync_controls();phone.queue_redraw()
 ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
 var issues=ui.layout_errors.duplicate()
 if phone!=null:issues.append_array(phone.layout_errors)
 assert(issues.is_empty(),str(issues))
 screen.get_texture().get_image().save_png(OUT+profile+"-"+name+".png")
 jobs.append({"file":profile+"-"+name,"issues":issues})
func story_page(rows:Array,speaker:String):
 ui.plot_pages=L.pages(ui.game,rows);ui.plot_index=0
 for i in range(ui.plot_pages.size()):
  if ui.plot_pages[i].speaker==speaker:ui.plot_index=i;break
 assert(ui.plot_pages[ui.plot_index].speaker==speaker)
 ui.plot_return="hub";ui.plot_persistent=false;ui.view="plot";ui._reflow_plot();ui.dialogue_reveal=10000
func run():
 DirAccess.make_dir_recursive_absolute(OUT)
 for p in ["pc","mobile"]:
  profile=p;await setup();state(false)
  var g=ui.game;g.flags.east_recruit_ready.roan=true;g.cleared_stages.append(203)
  ui.hub_controller.enter_room("H24",false,false);g.hub_position=Vector2i(6,3)
  var elder=ui.hub_controller.objects.filter(func(o):return o.name=="渔村长者")[0]
  var fisher=ui.hub_controller.objects.filter(func(o):return o.name=="渔民")[0]
  var base=ui.graphics.village_sprites[str(int(fisher.source))]
  assert(ui._party_hub_sprite(elder,base).path.ends_with("village_elder_woman-idle.png"))
  assert(ui._party_hub_sprite(fisher,base)==Npcs.compact_hub("village_man"))
  assert(Faces.speaker(g,"渔村长者").path==Faces.entry("island_elder").path)
  assert(Faces.speaker(g,"渔民").path.ends_with("village_man-portrait.png"))
  assert(Faces.speaker(g,"罗恩").path==Faces.entry("roan").path)
  await shot("map")
  story_page(Story.rows("H24","渔村岸线"),"渔村长者");await shot("elder")
  story_page(Story.rows("H24","海洞遗物",0),"渔民");await shot("fisher")
  print("REEF_VILLAGE ",profile," map/portrait identity checks passed")
  screen.queue_free();await process_frame
 var f=FileAccess.open(OUT+"visual.json",FileAccess.WRITE);f.store_string(JSON.stringify({"frames":jobs,"errors":errors,"scope":"Actual H24 native PC/mobile map and authored elder/fisher conversations; reused original art, unchanged male map sprite and elder portrait"},"  "));f.close()
 quit()
