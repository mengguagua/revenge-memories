extends "/private/tmp/hub-memory-compare-20261116/capture.gd"
func run():
 for layout in ["mobile","pc"]:
  profile=layout;phone=null
  screen=SubViewport.new();screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen)
  if profile=="mobile":
   screen.size=Vector2i(2556,1179);phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(177,0,2202,1116);phone.journal_directory_override=OUT+"slots";screen.add_child(phone);await process_frame
   phone.set_process(false);phone.game_ui.queue_free();await process_frame
  else:screen.size=Vector2i(1704,960);screen.size_2d_override=Vector2i(426,240);screen.size_2d_override_stretch=true
  ui=load(OUT+"review_ui.gd").new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.set_meta("phone",profile=="mobile");ui.game.slot_directory=OUT+"slots";ui.game.save_path=OUT+"unused.json"
  if phone!=null:phone.game_ui=ui;phone.game_view.add_child(ui);phone._layout()
  else:screen.add_child(ui)
  await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
  await traits(false)
  if ui.notice_time>0:errors.append("automatic trait completion leaves a toast over hub HUD")
  ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
 var f=FileAccess.open(OUT+"trait-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"errors":errors,"captures":captures,"notice_covers_hub":false},"  "));f.close()
 print("TRAIT_DELTA ",captures.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
