extends "res://reports/f25-redesign-20261130/source/play.gd"
func run()->void:
 var source_hash=FileAccess.get_sha256(F25_SOURCE)
 phantom_screen=SubViewport.new();phantom_screen.size=Vector2i(1334,750);phantom_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(phantom_screen)
 phantom_phone=Phone.new();phantom_phone.journal_directory_override="/private/tmp/f25-redesign-camera";phantom_screen.add_child(phantom_phone);await process_frame
 ui=phantom_phone.game_ui;ui.instant_mode=true;ui.game.save_path=F25_SOURCE;assert(ui.game.load_game());ui.game.save_path="/private/tmp/f25-redesign-camera/working.json";assert(ui.game.retry_battle())
 ui._resume_journey();await settle();ui.set_physics_process(false)
 var shots=[]
 for row in [["entry",20,22],["avenue",21,11],["market",8,14],["jail",26,20]]:
  cursor_to(Vector2i(row[1],row[2]));ui._focus_battle(ui.game.cursor,true)
  for i in range(4):await process_frame
  await screen_shot("current-"+row[0])
  shots.append({"name":row[0],"focus":[row[1],row[2]],"phone_errors":phantom_phone.layout_errors,"layout_errors":ui.layout_errors})
 assert(not abort and shots.all(func(s):return s.phone_errors.is_empty() and s.layout_errors.is_empty()))
 var result={"passed":true,"source_unchanged":source_hash==FileAccess.get_sha256(F25_SOURCE),"map_revision":ui.game.battle_data.tactical_review_version,"objective_revision":ui.game.battle_data.objective_revision,"shots":shots,"inputs":inputs,"scope":"Genuine roster checkpoint reentered through normal retry; camera/cursor inspection at initial battle state, not a combat victory."}
 var f=FileAccess.open(F25_OUT+"screens.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("F25_MOBILE current entry,avenue,market,jail layouts PASS")
 phantom_phone.queue_free();await process_frame;quit()
