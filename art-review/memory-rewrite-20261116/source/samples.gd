extends '/private/tmp/hub-memory-refine-20261116/capture.gd'
func _initialize():
 if OS.get_environment('CHRONO_BACKGROUND_GUARD_ACTIVE')!='1':quit(1);return
 Engine.max_fps=60;create_timer(55).timeout.connect(func():quit(2));call_deferred('run')
func run():
 for layout in ['mobile','pc','compact']:
  profile=layout;await setup(false);reset(false);unlock();ui.game.flags.village_ready=true
  ui.view='memory_reader';await frame()
  var m=ui.story_memories
  for id in ['memory-051','memory-056']:
   m.entry=Rules.data().stories.filter(func(e):return e.id==id)[0];m.category='background';m.page=0;m.last_bounds=Rect2();m.reflow()
   await frame();await RenderingServer.frame_post_draw
   screen.get_texture().get_image().save_png('/private/tmp/memory-rewrite-20261116/'+layout+'-'+id+'.png')
  m.catalog_initialized=true;m.chapter=0;m.open_catalog();await frame();await RenderingServer.frame_post_draw
  screen.get_texture().get_image().save_png('/private/tmp/memory-rewrite-20261116/'+layout+'-catalog.png')
  if not ui.layout_errors.is_empty():errors.append(ui.layout_errors)
  for a in m.text_audit:
   if not a.safe.encloses(a.bounds):errors.append(str(a))
  await dispose()
 print('SAMPLES ',errors);quit(0 if errors.is_empty() else 1)
