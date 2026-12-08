extends "res://reports/f25-redesign-20261130/v2/source/play.gd"
func run()->void:
 var original_hash=FileAccess.get_sha256(V2_SOURCE)
 phantom_screen=SubViewport.new();phantom_screen.size=Vector2i(1334,750);phantom_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(phantom_screen)
 phantom_phone=Phone.new();phantom_phone.journal_directory_override="/private/tmp/f25-v2-camera";phantom_screen.add_child(phantom_phone);await process_frame
 ui=phantom_phone.game_ui;ui.instant_mode=true;ui.game.save_path=V2_SOURCE;assert(ui.game.load_game());ui.game.save_path="/private/tmp/f25-v2-camera/working.json";assert(ui.game.retry_battle())
 ui._resume_journey();await settle();ui.set_physics_process(false)
 var views=[]
 for row in [["coast",20,27],["gardens",18,13],["market",9,15],["iron-closed",26,20],["ledger",14,3]]:
  cursor_to(Vector2i(row[1],row[2]));ui._focus_battle(ui.game.cursor,true)
  for i in range(4):await process_frame
  await capture_scene("detail-"+row[0])
  var notice=ui.presentation_audit.get("f25_banner",{}).get("panel",Rect2())
  var direction=ui.presentation_audit.get("exit_direction",{}).get("panel",Rect2())
  var hud_clear=not direction.has_area()or not notice.intersects(direction)
  views.append({"name":row[0],"phone_errors":phantom_phone.layout_errors,"layout_errors":ui.layout_errors,"terrain_label":ui._terrain_name(ui.game.cursor),"hud_panels_do_not_overlap":hud_clear})
 # The opening comparison is a controlled event fixture, separate from the UI play.
 ui.game.ChapterTwo.interact(ui.game,"pilot_prison");cursor_to(Vector2i(26,20));ui._focus_battle(ui.game.cursor,true);await capture_scene("detail-iron-open")
 var result={"passed":not abort and views.all(func(v):return v.phone_errors.is_empty()and v.layout_errors.is_empty()and v.hud_panels_do_not_overlap),"source_unchanged":original_hash==FileAccess.get_sha256(V2_SOURCE),"views":views,"capture_size":[1334,750],"scope":"Unchanged genuine roster reentered on current map; cursor/camera inspections. Open jail image uses an explicitly controlled door interaction fixture."}
 var f=FileAccess.open(V2_OUT+"screens.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close();print("F25_V2_MOBILE ",result.passed)
 phantom_phone.queue_free();await process_frame;quit(0 if result.passed else 1)
