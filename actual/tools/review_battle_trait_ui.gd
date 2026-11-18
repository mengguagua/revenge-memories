extends "res://tools/play_progression_traits.gd"
## Focused UI review from an unchanged authentic battle checkpoint.
const REVIEW_OUT="res://reports/progression-traits-20261114/battle-ui-review/"
var review_source=""
var review_hash=""
func shot(name:String):
 ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
 photo_vp.get_texture().get_image().save_png(REVIEW_OUT+profile+"-"+name+".png")
 shots.append({"name":name,"errors":ui.layout_errors.duplicate(),"canto_banner":ui.presentation_audit.get("canto_banner",{})})
 proof(ui.layout_errors.is_empty(),"Safe text and panel spacing: "+name,{"errors":ui.layout_errors.duplicate()})
 if name=="canto-pending":
  proof(ui.presentation_audit.get("canto_banner",{}).get("material","")==ui.graphics.panel.path,"Canto uses the same panel asset as the player phase")
func run():
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--profile="):profile=argument.trim_prefix("--profile=")
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW_OUT))
 review_source=PLAY_OUT+"west-entry.json";review_hash=FileAccess.get_sha256(review_source)
 local_source="/private/tmp/progression-map-ui-"+profile+".json"
 DirAccess.copy_absolute(ProjectSettings.globalize_path(review_source),local_source)
 photo_vp=SubViewport.new();photo_vp.size=Vector2i(426,240) if profile=="pc" else Vector2i(1334,750)
 photo_vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(photo_vp)
 if profile=="pc":
  ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path=local_source;ui.game.slot_directory="/private/tmp/progression-map-ui-pc";photo_vp.add_child(ui)
 else:
  phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/progression-map-ui-phone";photo_vp.add_child(phone);await process_frame;ui=phone.game_ui
 await process_frame;ui.game.save_path=local_source;ui.game.slot_directory="/private/tmp/progression-map-ui-"+profile;ui.instant_mode=true
 proof(ui.game.load_game(),"Load isolated authentic western battle checkpoint")
 ui._resume_journey();await settle()
 # Presentation-only phase preview; actor data and all combat state stay intact.
 ui.phase_banner="我方回合";ui.phase_time=1.2;await shot("player-phase");ui.phase_time=0
 await limited_battle("west",2)
 if not abort:
  proof(observed.canto>0,"Normal attacks enter and complete canto")
  var unit=ui.game.find_unit("lance");cursor_to(ui.game.pos(unit));key(KEY_TAB)
  proof(ui.view=="battle" and ui.ui_mode=="status","Status key opens original character details")
  await shot("status-entry");key(KEY_Z)
  proof(ui.view=="field_notes" and ui.field_notes.mode=="trait_read","Confirm from character details opens read-only trait explanation")
  await shot("trait-detail");key(KEY_X)
  proof(ui.view=="battle" and ui.ui_mode=="status","Back returns from trait explanation to original character details")
  key(KEY_X);proof(ui.view=="battle" and ui.ui_mode=="inspect","Back again returns to battle map")
 proof(FileAccess.get_sha256(review_source)==review_hash,"Original battle checkpoint remains unchanged")
 var result={"passed":not abort,"profile":profile,"checks":proofs,"inputs":inputs,"shots":shots,"source":review_source,"source_sha256":review_hash}
 var file=FileAccess.open(REVIEW_OUT+profile+"-checks.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
 print("MAP_UI_REVIEW ",JSON.stringify({"passed":not abort,"profile":profile,"inputs":inputs,"failures":failures}))
 call_deferred("shutdown",1 if abort else 0)
