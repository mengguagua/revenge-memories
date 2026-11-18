extends "/private/tmp/hub-memory-compare-20261116/capture.gd"
func run():
 profile="pc";phone=null
 screen=SubViewport.new();screen.size=Vector2i(1704,960);screen.size_2d_override=Vector2i(426,240);screen.size_2d_override_stretch=true;screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen)
 ui=load(OUT+"review_ui.gd").new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.game.slot_directory=OUT+"slots";ui.game.save_path=OUT+"unused.json";screen.add_child(ui);await process_frame;ui.set_process(false);ui.set_physics_process(false)
 reset(false);ui.view="world";ui.game.mode="world";ui.game.world_node=20;ui.world_actor=Vector2(44,46)*16;ui.world_path.clear()
 for n in range(32):ui.elapsed=float(n)/4.;await snap("world-frame-%02d"%n)
 ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
 var f=FileAccess.open(OUT+"movie-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"errors":errors,"captures":captures,"seconds":8,"sample_fps":4},"  "));f.close()
 print("PC_WORLD_MOVIE ",captures.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
