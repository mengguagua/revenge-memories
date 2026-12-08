extends "res://reports/f25-redesign-20261130/source/play.gd"
const V2_SOURCE="res://reports/full-assessment-20261025/campaign-final-r4/ch2/chain-F25-entry.json"
const V2_OUT="res://reports/f25-redesign-20261130/v2/"
const V2_ROUTES={"eileen":[[15,20],[15,16],[15,12],[17,10],[19,10],[20,7]],"shia":[[15,18],[15,11],[17,7],[22,5]],"carlo":[[16,20],[19,19],[19,14],[19,9],[21,6]],"roan":[[18,21],[19,20],[19,16],[19,12],[19,8],[20,6]],"mireille":[[17,21],[15,19],[15,17],[15,15]]}
const V2_WITHDRAWAL=[[18,9],[15,10],[15,14],[15,18],[16,21],[19,22],[20,25]]
var v2_trace=[]
var optional_round=false
var optional_checks=[]
var film_enabled := OS.get_environment("F25_RECORD_SCENES")=="1"
var verify_waves := OS.get_environment("F25_VERIFY_WAVES")=="1"
var film_root := "/private/tmp/f25-cinematic-frames"
var film_details := {}

func settle()->void:
 if film_enabled:await settle_and_film()
 else:await super.settle()
 if not abort and ui.view=="battle" and not ui.game.canto_actor().is_empty():
  await process_frame
  if ui.ui_mode=="trait_canto":
   key(KEY_X)
   if film_enabled:await settle_and_film()
   else:await super.settle()

func settle_and_film()->void:
 for _frame in range(18000):
  if abort:return
  var film: String=ui.f25_scene.current_key()
  if not film.is_empty():
   await film_page(film)
   continue
  if ui.menu_context=="mechanical_part" and not ui.menu_items.is_empty():choose("mechanical:body")
  elif ui.view=="battle" and ui.ui_mode=="target" and ui.mechanical_target_confirmed and not ui.busy:key(KEY_Z)
  elif ui.view in ["plot","reward"]:key(KEY_Z)
  elif ui.view in ["loot","loot_confirm"]:choose("store" if ui.menu_actions.has("store") else "discard_new" if ui.view=="loot" else "confirm")
  await process_frame
  if not ui.busy and not ui.batch_running and not ui.result_sequence_running and ui.view not in ["plot","reward","loot","loot_confirm"] and ui.menu_context!="mechanical_part" and ui.ui_mode!="target":return
 record_failure("F25 scene or battle did not release "+ui.view)

func film_page(film: String)->void:
 ui.instant_mode=false
 key(KEY_Z) # Reveal the existing page, then hold it for the capture.
 var page: Dictionary=ui.plot_pages[ui.plot_index]
 var index: int=ui.plot_index
 var reading_time := clampf(float(str(page.text).length())/18.0,1.1,2.8)
 if film=="F25-END" and page.speaker=="马丁" and not ui.F25Scene.boat_closeup(page):reading_time=3.3
 if film=="D22-DEFEAT" and page.speaker=="旁白":reading_time=2.0
 if not film_details.has(film):
  DirAccess.make_dir_recursive_absolute(film_root+"/"+film)
  film_details[film]={"frames":0,"pages":[],"poses":[],"travel":0.0,"onboard":[],"music":[],"layout_errors":[],"resumes":false}
  var restored=State.new()
  restored.save_path=ui.game.save_path
  film_details[film].resumes=restored.load_game() and str(restored.flags.get("active_plot",{}).get("pages",[{}])[index].get("ch2_scene",""))==film
 var details: Dictionary=film_details[film]
 details.pages.append([page.speaker,page.text])
 var started := Time.get_ticks_msec()
 var shots := 0
 while float(Time.get_ticks_msec()-started)/1000.0 < reading_time and ui.view=="plot" and ui.plot_index==index:
  await RenderingServer.frame_post_draw
  var audit: Dictionary=ui.f25_scene.audit
  var music: String=ui.audio._music_key
  if not details.music.has(music):details.music.append(music)
  if audit.has("pose") and not details.poses.has(audit.pose):details.poses.append(audit.pose)
  details.travel=maxf(details.travel,float(audit.get("boat_progress",0)))
  if audit.get("shot","")=="onboard":
   var face: Rect2=audit.portrait
   var panel: Rect2=ui.plot_layout_audit.panel
   var centered=absf(face.get_center().x-ui._visible_native_rect().get_center().x)<=1.0
   if (not centered or not face.has_area() or face.end.y>panel.position.y or ui.plot_layout_audit.has_portrait) and not details.layout_errors.has("onboard portrait placement"):
    details.layout_errors.append("onboard portrait placement")
   if not details.onboard.has(page.speaker):details.onboard.append(page.speaker)
  for error in ui.layout_errors+phantom_phone.layout_errors:
   if error not in details.layout_errors:details.layout_errors.append(error)
  if float(Time.get_ticks_msec()-started)/1000.0 >= shots/12.0:
   var png: Image=phantom_screen.get_texture().get_image()
   png.save_png(film_root+"/"+film+"/%04d.png"%int(details.frames))
   details.frames+=1
   shots+=1
  await process_frame
 while ui.f25_scene.hold():await process_frame
 if ui.view=="plot" and ui.plot_index==index:key(KEY_Z)
 ui.instant_mode=true

func capture_scene(name:String)->void:
 var delay=maxf(ui.phase_time,ui.notice_time)
 if delay>0:await create_timer(delay+0.08).timeout
 ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
 phantom_screen.get_texture().get_image().save_png(V2_OUT+"images/"+("round2-"if optional_round else "")+name+".png")
func step_menu(unit:Dictionary,to:Vector2i)->bool:
 var g=ui.game
 if not g.reachable(unit).costs.has(to):record_failure("V2 route destination not reachable: "+unit.id+str(to));return false
 var from=g.pos(unit);cursor_to(from);key(KEY_Z);cursor_to(to);key(KEY_Z);await settle()
 if abort:return false
 if ui.menu_context!="unit_action":record_failure("V2 move did not open action menu: "+unit.id+" view="+ui.view+" mode="+ui.ui_mode+" menu="+ui.menu_context+" selected="+ui.game.selected_id);return false
 v2_trace.append({"turn":g.turn,"unit":unit.id,"from":[from.x,from.y],"to":[to.x,to.y]});return true
func target_action(unit:Dictionary,id:String,spell:int=-1,position:Variant=null)->bool:
 if not await step_menu(unit,ui.game.pos(unit) if position==null else position):return false
 if spell>=0:choose("magic");choose("spell:"+str(spell))
 else:choose("attack")
 for i in range(50):
  if abort or ui.target_ids.is_empty() or str(ui.target_ids[ui.target_index])==id:break
  key(KEY_RIGHT)
 if ui.target_ids.is_empty()or str(ui.target_ids[ui.target_index])!=id:record_failure("V2 target unavailable: "+id);return false
 key(KEY_Z);await settle();return not abort

func close_in_on_boss(actor:Dictionary,boss:Dictionary)->void:
 var g=ui.game
 var best=g.pos(actor)
 var best_score=999
 var range_limit=g.Rules.attack_range(actor)
 for cell in g.reachable(actor).costs:
  if not g.can_stop(actor,cell):continue
  var gap=distance(cell,g.pos(boss))
  if gap>=range_limit.x and gap<=range_limit.y:
   var score=absi(gap-range_limit.y)*10+distance(cell,Vector2i(21,8))
   if score<best_score:best=cell;best_score=score
 if best_score<999:
  await target_action(actor,boss.id,-1,best)
 elif await step_menu(actor,g._toward(actor,g.pos(boss)).destination):
  choose("wait");await settle()

func cast_at_boss(actor:Dictionary,boss:Dictionary,at:Vector2i)->void:
 var g=ui.game
 if not g.can_stop(actor,at):at=g.pos(actor)
 if not await step_menu(actor,at):return
 var available: Array[int]=g.Items.spells(actor).filter(func(spell):
  if g.Items.is_support(spell) or not g.Items.can_use(actor,spell):return false
  var caster: Dictionary=actor.duplicate()
  caster.weapon_index=spell
  return g.targets(caster).has(boss))
 if available.is_empty():
  choose("wait");await settle();return
 available.sort_custom(func(a,b):
  var first: Dictionary=actor.duplicate();first.weapon_index=a
  var second: Dictionary=actor.duplicate();second.weapon_index=b
  return int(g.Rules.attack_stats(first,boss,0).damage)>int(g.Rules.attack_stats(second,boss,0).damage))
 choose("magic");choose("spell:"+str(available[0]))
 for i in range(50):
  if ui.target_ids.is_empty() or str(ui.target_ids[ui.target_index])==boss.id:break
  key(KEY_RIGHT)
 key(KEY_Z);await settle()

func guarded_withdrawal(hero:Dictionary,goal:Vector2i)->Vector2i:
 var g=ui.game
 var reachable:Dictionary=g.reachable(hero).costs
 if reachable.has(goal) and g.can_stop(hero,goal):return goal
 var threats=[]
 for enemy in g.living("enemy"):
  var visible=g.F25Infiltration.search_cells(g,enemy)
  if not visible.any(func(cell):return reachable.has(cell)):continue
  threats.append({"visible":visible,"reach":g.Rules.attack_range(enemy),"moves":g.reachable(enemy).costs.keys(),"attacker":enemy})
 var best=g.pos(hero)
 var score=INF
 for cell in reachable:
  if not g.can_stop(hero,cell):continue
  var risk=0
  for entry in threats:
   if not entry.visible.has(cell):continue
   if not entry.moves.any(func(point):
    var gap=distance(point,cell)
    return gap>=entry.reach.x and gap<=entry.reach.y):continue
   var hit=g.Rules.attack_stats(entry.attacker,hero,g.terrain_avoid(cell))
   risk+=int(hit.damage)*(2 if int(hit.attack_speed)>int(hit.defender_attack_speed) else 1)
  var proximity=distance(cell,goal)*5
  var unsafe=1000 if risk>=int(hero.hp) else 0
  var value=proximity+risk*2+unsafe
  if value<score:score=value;best=cell
 return best
func check_wave_actions()->void:
 var g=ui.game
 var expected={2:2,4:5,6:10,8:17,10:26,11:26}
 var rows=[]
 for turn in range(1,12):
  key(KEY_S);choose("end_turn");await settle()
  if abort or not g.battle_outcome.is_empty():break
  if not expected.has(turn):continue
  var enemies=g.living("enemy")
  var acted=enemies.filter(func(enemy):return bool(enemy.acted))
  rows.append({"turn":turn,"reinforcements":g.flags.quest.f25_spawned,"enemy_count":enemies.size(),"acted":acted.size()})
  if int(g.flags.quest.f25_spawned)!=expected[turn] or acted.size()!=enemies.size():
   record_failure("enemy phase did not process every enemy slot on turn "+str(turn))
   break
 var passed=not abort and rows.size()==expected.size()
 var output=FileAccess.open(V2_OUT+"wave-play.json",FileAccess.WRITE)
 output.store_string(JSON.stringify({"passed":passed,"rows":rows,"failures":failures},"  "))
 output.close()
 print("F25 WAVE PLAY ",passed," ",rows)
 quit(0 if passed else 1)

func run()->void:
 optional_round=OS.get_environment("F25_PLAY_ROUND")=="round2"
 var routes=V2_ROUTES.duplicate(true)
 if optional_round:routes.shia=[[15,18],[15,11],[14,5],[14,4],[17,7],[22,5]]
 if not optional_round:
  routes.lord=[[19,21],[15,21],[15,18],[15,14],[15,10],[19,10]]
  routes.mireille.append_array([[15,11],[18,10]])
 var play_dir="/private/tmp/f25-wave-actions" if verify_waves else "/private/tmp/f25-v2-realplay"
 DirAccess.make_dir_recursive_absolute(play_dir)
 var original_hash=FileAccess.get_sha256(V2_SOURCE)
 phantom_screen=SubViewport.new();phantom_screen.size=Vector2i(1334,750);phantom_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(phantom_screen)
 phantom_phone=Phone.new();phantom_phone.journal_directory_override=play_dir;phantom_screen.add_child(phantom_phone);await process_frame
 ui=phantom_phone.game_ui;ui.instant_mode=true;ui.game.save_path=V2_SOURCE
 assert(ui.game.load_game());ui.game.save_path=play_dir+"/working.json";assert(ui.game.retry_battle())
 ui._resume_journey();await settle();ui.set_physics_process(false)
 if verify_waves:
  await check_wave_actions();return
 var g=ui.game;await capture_scene("play-entry")
 for turn in range(1,7):
  if abort:break
  assert(g.turn==turn)
  for id in routes:
   if turn>routes[id].size():continue
   var cell=routes[id][turn-1];var unit=g.find_unit(id)
   if not await step_menu(unit,Vector2i(cell[0],cell[1])):break
   if optional_round and turn==4 and id=="shia":
    await capture_scene("ledger-menu")
    optional_checks.append({"ledger_menu":ui.menu_items.duplicate(true),"hint":g.interaction_hint(Vector2i(14,4)),"markers_before":g.VisitBuildings.markers(g.battle_data,g.flags.quest.objects).size()})
    choose("interact:F25_visit_0");await settle();await capture_scene("ledger-complete")
    optional_checks.append({"ledger_done":g.flags.quest.objects.get("F25_visit_0",false),"markers_after":g.VisitBuildings.markers(g.battle_data,g.flags.quest.objects).size()})
    if OS.get_environment("F25_CAPTURE_LEDGER_ONLY")=="1":
     var report={"passed":g.flags.quest.objects.get("F25_visit_0",false)and not abort,"source_unchanged":original_hash==FileAccess.get_sha256(V2_SOURCE),"checks":optional_checks,"scope":"Normal UI keys through turn4, current western facade and front-side marker. No attribute, position or RNG edits."}
     var file=FileAccess.open(V2_OUT+"ledger-capture.json",FileAccess.WRITE);file.store_string(JSON.stringify(report,"  "));file.close()
     phantom_phone.queue_free();await process_frame;quit(0 if report.passed else 1);return
   else:choose("interact:myth_box"if turn==6 and id=="eileen"else"wait");await settle()
   if g.F25Infiltration.alerted(g):record_failure("V2 approach was exposed: "+id);break
  if optional_round and not g.flags.quest.objects.get("pilot_prison",false) and not abort:
   var knight=g.find_unit("lord");var goal=Vector2i(26,22);var to=g._toward(knight,goal).destination
   if await step_menu(knight,to):
    choose("interact:pilot_prison"if to==goal else"wait");await settle()
    if to==goal:
     await capture_scene("opened-jail")
     optional_checks.append({"opened_jail":g.flags.quest.objects.get("pilot_prison",false),"prisoners_unlocked":not g.find_unit("sailors1").locked})
  if abort:break
  if turn in [3,6]:await capture_scene("play-approach-"+str(turn))
  if g.turn==turn:key(KEY_S);choose("end_turn");await settle()
  print("F25_V2_KEYS approach turn=",g.turn," alarm=",g.F25Infiltration.alerted(g))
 var hero=g.find_unit("eileen");var boss=g.find_unit("F25_boss")
 for turn in range(7,23):
  if abort or not g.battle_outcome.is_empty():break
  assert(g.turn==turn)
  var actions=["roan","shia","carlo","mireille","eileen","lord"] if optional_round else ["roan","shia","carlo","lord","mireille","eileen"]
  if turn==7 and not optional_round:
   var escort=g.find_unit("lord")
   if await step_menu(escort,Vector2i(21,8)):choose("wait");await settle()
   if await step_menu(hero,Vector2i(19,10)):choose("wait");await settle()
   if abort:break
  for id in actions:
   var actor=g.find_unit(id)
   if actor.is_empty()or int(actor.hp)<=0 or actor.acted:continue
   if int(boss.hp)>0:
    if g.targets(actor).has(boss):await target_action(actor,boss.id)
    elif not optional_round and id in ["carlo","lord","shia","roan"]:
     await close_in_on_boss(actor,boss)
    elif id=="eileen" and g.F25Infiltration.alerted(g):
     var retreat=Vector2i(20,25) if not optional_round else Vector2i(21,7)
     if not optional_round:
      if await step_menu(actor,guarded_withdrawal(actor,retreat)):choose("wait");await settle()
     else:await cast_at_boss(actor,boss,retreat)
    else:
     if await step_menu(actor,g.pos(actor)):choose("wait");await settle()
   else:
    if id=="mireille"and int(hero.hp)<int(hero.max_hp)-3:
     var healed=false
     for spell in g.Items.spells(actor):
      if g.Items.is_support(spell)and g.support_targets(actor,spell).has(hero):await target_action(actor,hero.id,spell);healed=true;break
     if healed:continue
    var row=V2_WITHDRAWAL[mini(turn-7,V2_WITHDRAWAL.size()-1)];var goal=Vector2i(row[0],row[1])if id=="eileen"else Vector2i(21,21)
    var to=guarded_withdrawal(actor,Vector2i(20,25)) if id=="eileen"and not optional_round else g._toward(actor,goal).destination
    if not await step_menu(actor,to):break
    if id=="eileen"and to==Vector2i(20,25):choose("interact:f25_departure")
    else:choose("wait")
    await settle()
   if abort or not g.battle_outcome.is_empty():break
  if turn in [7,10]or not g.battle_outcome.is_empty():await capture_scene("play-turn-"+str(turn))
  if abort or not g.battle_outcome.is_empty():break
  if g.turn==turn:key(KEY_S);choose("end_turn");await settle()
  print("F25_V2_KEYS retreat turn=",g.turn," hero=",hero.hp," at=",hero.position)
 var result={"passed":not abort and g.battle_outcome=="victory","inputs":inputs,"turn":g.turn,"enemies_remaining":g.living("enemy").size(),"hero_hp":hero.hp,"source_unchanged":original_hash==FileAccess.get_sha256(V2_SOURCE),"failures":failures,"trace":v2_trace,"phone_errors":phantom_phone.layout_errors,"layout_errors":ui.layout_errors,"scope":"Normal UI key inputs from the unchanged genuine entry roster: six calm approach turns, box interaction, ambush and extraction. No live-stat, position, HP or RNG edits; fast playback of existing animations."}
 result.optional_interactions=optional_checks
 if film_enabled:
  var death: Dictionary=film_details.get("D22-DEFEAT",{})
  var departure: Dictionary=film_details.get("F25-END",{})
  var used_closeups: Array=departure.get("onboard",[])
  var correct_music: bool="rm_story_memory" in death.get("music",[]) and "rm_hub_harbor" in departure.get("music",[])
  var both_films: bool=death.get("poses",[]).size()==5 and departure.get("travel",0.0)>.97 and used_closeups.size()>=2 and correct_music and film_details.values().all(func(film):return film.resumes and film.layout_errors.is_empty())
  if not both_films:result.passed=false;result.failures.append("F25 cinematics: "+str(film_details))
  var continued := false
  if result.passed:
   key(KEY_Z)
   choose("continue_world")
   await settle()
   continued=ui.view=="world" and g.stage_cleared(205) and not g.flags.has("active_plot")
  if not continued:result.passed=false;result.failures.append("F25 result did not return to the world map")
  var report=FileAccess.open(V2_OUT+"cinematic-play.json",FileAccess.WRITE)
  report.store_string(JSON.stringify({"passed":result.passed,"turn":g.turn,"story":film_details,"world_continuation":continued,"original_save_preserved":result.source_unchanged},"  "))
  report.close()
 var f=FileAccess.open(V2_OUT+("round2-real-play.json"if optional_round else "real-play.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("F25_V2_REALPLAY ",result.passed," turn=",g.turn," inputs=",inputs," ",failures)
 phantom_phone.queue_free();await process_frame;quit(0 if result.passed else 1)
