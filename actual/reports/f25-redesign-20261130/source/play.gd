extends "/Users/gcc/gaocc/project/revenge-memories/art-review/phantom-20261113/source/round1.gd"
const F25_SOURCE="res://reports/full-assessment-20261025/campaign-final-r4/ch2/chain-F25-deployment.json"
const F25_OUT="res://reports/f25-redesign-20261130/"
var round_name="round1"
func snapshot(name:String)->void:
 if abort:return
 var previous=ui.game.save_path;ui.game.save_path=F25_OUT+round_name+"-"+name+".json"
 if not ui.game.save_game():record_failure("F25 checkpoint write: "+name)
 ui.game.save_path=previous
 if name.ends_with("field") or name.ends_with("victory"):
  await screen_shot(round_name+"-"+name)
func screen_shot(name:String)->void:
 ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
 phantom_screen.get_texture().get_image().save_png(F25_OUT+"images/"+name+".png")
func plan(unit:Dictionary)->Dictionary:
 var g=ui.game
 if str(unit.id)=="eileen" and g.flags.quest.objects.get("myth_box",false) and int(g.find_unit("F25_boss").hp)<=0:
  var goal=Vector2i(20,25);var graph=g.reachable(unit);var field=distance_map(unit,[goal]);var best={"kind":"wait","cell":g.pos(unit),"score":-1e9,"target":"","spell":-1}
  for cell in graph.costs:
   if not g.can_stop(unit,cell):continue
   if cell==goal:return {"kind":"interact","cell":cell,"score":9999,"target":"f25_departure","spell":-1}
   var score=-int(field.get(cell,9999))*15-risk(unit,cell)*2
   if score>best.score:best={"kind":"wait","cell":cell,"score":score,"target":"","spell":-1}
  return best
 return super.plan(unit)
func run()->void:
 round_name=OS.get_environment("F25_PLAY_ROUND") if not OS.get_environment("F25_PLAY_ROUND").is_empty() else "round1"
 var source_hash=FileAccess.get_sha256(F25_SOURCE)
 phantom_screen=SubViewport.new();phantom_screen.size=Vector2i(1334,750);phantom_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(phantom_screen)
 phantom_phone=Phone.new();phantom_phone.journal_directory_override="/private/tmp/f25-redesign-"+round_name;phantom_screen.add_child(phantom_phone);await process_frame
 ui=phantom_phone.game_ui;ui.instant_mode=true;ui.game.save_path=F25_SOURCE
 if not ui.game.load_game():record_failure("actual F25 checkpoint could not load")
 ui.game.save_path="/private/tmp/f25-redesign-"+round_name+"/working.json"
 if not abort and not ui.game.retry_battle():record_failure("current F25 retry failed")
 if not abort:
  assert(ui.game.battle_data.art_atlas=="res://assets/f25-city-redesign-20261130/terrain.png")
  ui._resume_journey();await settle();ui.set_physics_process(false)
  await screen_shot(round_name+"-deployment")
  if round_name=="round2":
   # Visit the real optional east jail through legal move+action inputs.
   var knight=ui.game.find_unit("lord");var at=Vector2i(26,22)
   if not ui.game.reachable(knight).costs.has(at):record_failure("east jail approach outside initial cavalry reach")
   else:
    cursor_to(ui.game.pos(knight));key(KEY_Z);cursor_to(at);key(KEY_Z);await settle();choose("interact:pilot_prison");await settle()
    if not ui.game.flags.quest.objects.get("pilot_prison",false):record_failure("east jail did not open")
    await snapshot("opened-jail");await screen_shot("round2-opened-jail")
  if not abort:await battle(false)
 var result={"passed":not abort and not battles.is_empty() and battles[-1].outcome=="victory","round":round_name,"source":F25_SOURCE,"source_unchanged":source_hash==FileAccess.get_sha256(F25_SOURCE),"inputs":inputs,"failures":failures,"battles":battles,"operations":operations,"phone_errors":phantom_phone.layout_errors,"layout_errors":ui.layout_errors,"scope":"Genuine recorded roster; retry into current map; ordinary key moves, combat, interactions and victory. No live unit-stat, RNG or outcome edits. Round2 opens optional jail through normal movement."}
 var f=FileAccess.open(F25_OUT+round_name+"-play.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("F25_PLAY ",round_name," ",result.passed," inputs=",inputs," ",failures)
 phantom_phone.queue_free();await process_frame;quit(0 if result.passed else 1)
