extends "res://tests/chapter4_play.gd"
## Replay through normal keys/touches. Only the saved record is copied; no
## actor HP/stats/positions/RNG or outcomes are edited by this driver.
const PLAY_OUT="res://reports/progression-traits-20261114/normal-play/"
const ORIGINAL="res://reports/full-playtest-20261023/ch4/current/current-after-408.json"
var photo_vp
var phone
var profile="pc"
var input_trace=[]
var proofs=[]
var shots=[]
var origins={}
var preferred={"eileen":"light","hunapu":"dawn","carlo":"practice","roan":"crossfire","daan":"crossfire","lance":"canto_knight"}
var observed={"canto":0,"crossfire":0,"practice":0,"light":0}
var ccount=0
var local_source=""
var coordinated={}
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
 call_deferred("run")
func proof(ok:bool,label:String,detail:Dictionary={}):
 proofs.append({"passed":ok,"check":label,"detail":detail})
 if not ok:record_failure(label)
func key(code:int)->void:
 input_trace.append({"key":code,"view":ui.view,"mode":ui.ui_mode,"menu":ui.menu_context,"turn":ui.game.turn})
 if phone==null:super.key(code);return
 inputs+=1;phone._sync_controls()
 for button in phone.buttons:
  if int(button.key)!=code:continue
  var at=phone.safe_area.position+button.hit_rect.get_center()*phone.pixel_scale
  ccount+=1;phone._finger(ccount,at,true);phone._finger(ccount,at,false);return
 record_failure("Phone control unavailable: "+str(code)+" "+ui.view)
func choose(action:String)->void:
 if ui.view=="memory_settings":
  var m=ui.story_memories;var rows=m.settings_items();var index=-1
  for i in range(rows.size()):
   if str(rows[i][2])==action:index=i;break
  if index<0:record_failure("Settings action unavailable: "+action);return
  for i in range(rows.size()+1):
   if m.selected==index:break
   key(KEY_RIGHT)
  key(KEY_Z);return
 super.choose(action)
func shot(name:String):
 ui.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
 var path=PLAY_OUT+profile+"-"+name+".png";photo_vp.get_texture().get_image().save_png(path)
 shots.append({"name":name,"path":path,"stage":ui.game.battle_data.get("code",""),"turn":ui.game.turn,"errors":ui.layout_errors.duplicate()})
func settle()->void:
 for i in range(16000):
  if abort:return
  if ui.view=="field_notes" and ui.field_notes.mode in ["traits","trait_confirm","list"]:
   var f=ui.field_notes
   if f.mode=="traits":
    var wanted=str(preferred.get(str(f.record.id),""));var specs=ui.game.Traits.data()[f.trait_node].choices
    if wanted!="" and str(specs[f.trait_choice].id)!=wanted and specs.any(func(c):return c.id==wanted):key(KEY_RIGHT)
    key(KEY_Z)
   elif f.mode=="trait_confirm":
    if f.choice!=0:key(KEY_LEFT)
    key(KEY_Z)
   else:key(KEY_X)
  elif ui.view in ["plot","reward"]:key(KEY_Z)
  elif ui.view in ["loot","loot_confirm"]:choose("store" if ui.menu_actions.has("store") else "discard_new" if ui.view=="loot" else "confirm")
  elif ui.view=="battle" and ui.ui_mode=="trait_canto" and not ui.busy:
   await canto()
  if not ui.busy and not ui.batch_running and not ui.result_sequence_running and ui.view not in ["plot","reward","loot","loot_confirm","field_notes"]:
   await process_frame
   if not ui.game.canto_actor().is_empty() or not ui.game.trait_pending().is_empty():continue
   if not ui.busy and not ui.batch_running and ui.view not in ["plot","reward","field_notes"]:return
  await process_frame
 record_failure("Normal input did not settle: "+ui.view+" "+ui.ui_mode)
func canto():
 var u=ui.game.canto_actor();var before=ui.game.pos(u);var budget=int(u.trait_canto_pending);var graph=ui.game.reachable(u)
 var cells=graph.costs.keys().filter(func(c):return ui.game.can_stop(u,c) and c!=before)
 var destination=before
 cells.sort_custom(func(a,b):return int(graph.costs[a])*5-risk(u,a)>int(graph.costs[b])*5-risk(u,b))
 if not cells.is_empty():destination=cells[0]
 if observed.canto==0:await shot("canto-pending")
 cursor_to(destination);key(KEY_Z)
 for i in range(200):
  if not ui.busy:break
  await process_frame
 proof(u.acted and not u.has("trait_canto_pending") and ui.game.pos(u)==destination,"Normal input completes canto without a second action",{"unit":u.id,"budget":budget,"from":before,"to":destination,"cost":graph.costs[destination]})
 observed.canto+=1
 if observed.canto==1:await shot("canto-complete")
func save_checkpoint(name:String):
 var old=ui.game.save_path;ui.game.save_path=PLAY_OUT+name+".json"
 proof(ui.game.save_game(),"Save legal input checkpoint: "+name);ui.game.save_path=old
func promote_member(id:String,target:int):
 await hub_action("third_training")
 if abort:return
 choose("hub:third_promotions");await process_frame
 var f=ui.field_notes;var index=-1
 for i in range(f.entries.size()):
  if str(f.entries[i].id)==id and int(f.entries[i].target)==target:index=i;break
 if index<0:record_failure("Promotion row missing for "+id);return
 for i in range(50):
  if f.selected==index:break
  key(KEY_DOWN)
 key(KEY_Z);await shot("promotion-"+id)
 key(KEY_Z);await shot("trait-choice-"+id);await settle()
 proof(int(ui.game.roster[id].class_id)==target and ui.game.Traits.has(ui.game.roster[id],str(preferred[id])),"Normal promotion selects "+id+" trait")
func run():
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--profile="):profile=a.trim_prefix("--profile=")
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PLAY_OUT))
 var final_only="--final-only" in OS.get_cmdline_user_args()
 var full_journey="--full-journey" in OS.get_cmdline_user_args()
 var source=ORIGINAL
 if profile!="pc" and not full_journey:source=PLAY_OUT+"west-entry.json"
 if final_only:
  source=PLAY_OUT+profile+"-working.json"
  var previous=State.read_json(PLAY_OUT+profile+"-result.json")
  proofs=previous.proofs;observed=previous.observed;inputs=int(previous.inputs);input_trace=previous.input_trace;operations=previous.operations;shots=previous.shots
  origins=previous.source_sha256
 local_source=PLAY_OUT+profile+("-final-working.json" if final_only else "-working.json");origins[source]=FileAccess.get_sha256(source)
 DirAccess.copy_absolute(ProjectSettings.globalize_path(source),ProjectSettings.globalize_path(local_source))
 photo_vp=SubViewport.new();photo_vp.size=Vector2i(426,240) if profile=="pc" else Vector2i(1334,750);photo_vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(photo_vp)
 if profile=="pc":
  ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path=local_source;ui.game.slot_directory="/private/tmp/trait-normal-pc";photo_vp.add_child(ui)
 else:
  phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/trait-normal-phone";photo_vp.add_child(phone);await process_frame;ui=phone.game_ui
 await process_frame;ui.game.save_path=local_source;ui.game.slot_directory="/private/tmp/trait-normal-"+profile;ui.instant_mode=true
 proof(ui.game.load_game(),"Load isolated genuine campaign record")
 if abort:finish();return
 ui._resume_journey();await settle()
 if final_only:await final_observations();finish();return
 print("NORMAL_LOADED ",profile," ",ui.view," ",ui.game.hub_record)
 if profile=="pc" or full_journey:
  await leave_hub();await go(9);enter_hub();await settle()
  print("NORMAL_H10 ",ui.hub_controller.objects.map(func(o):return o.action))
  await promote_member("carlo",9);await promote_member("roan",13)
  if abort:finish();return
  key(KEY_S);choose("new:switch");await settle();await go(9);enter_hub();await settle()
  await hub_action("treatment");choose("hub:treat_choose_beck");choose("hub:treat_confirm_beck");await settle()
  proof(ui.game.can_deploy(ui.game.roster.beck),"Beck returns through ordinary one-time treatment")
  await promote_member("lance",4);await promote_member("daan",13)
  if abort:finish();return
  await leave_hub();await go(13);enter_hub();await settle();await hub_action("fourth_herlan");await leave_hub();await go(9);enter_hub();await settle()
  await hub_action("third_messenger");choose("hub:fourth_finish");await settle()
  key(KEY_Z);choose("new:chapter5");await settle()
  key(KEY_Z);choose("new:battle");await settle();save_checkpoint("west-entry")
 await limited_battle("west",6)
 if abort:finish();return
 key(KEY_S);choose("new:prepare");await settle();key(KEY_S);choose("new:switch");await settle()
 key(KEY_Z);choose("new:battle");await settle()
 if profile=="pc":save_checkpoint("east-entry")
 await limited_battle("east",16)
 await final_observations();finish()
func limited_battle(side:String,rounds:int):
 await shot(side+"-entry")
 for step in range(rounds):
  if abort or not ui.game.battle_outcome.is_empty():break
  if side=="east" and observed.practice>0 and observed.light>0 and int(ui.game.find_unit("carlo").get("trait_skill",0))>=2:break
  var turn_=ui.game.turn
  var members=ui.game.party.duplicate()
  # Keep the two bowmen together through ordinary moves, so the live
  # adjacency range can be exercised before they disperse.
  if side=="west":members.sort_custom(func(a,b):return ["beck","daan","lance","hunapu","otto","fula","lena","hervi","german"].find(a)<["beck","daan","lance","hunapu","otto","fula","lena","hervi","german"].find(b))
  for id in members:
   if abort or ui.game.turn!=turn_ or not ui.game.battle_outcome.is_empty():break
   await act(str(id))
  if not abort and ui.game.turn==turn_ and ui.game.battle_outcome.is_empty():key(KEY_S);choose("end_turn");await settle()
  print("NORMAL_ROUND ",profile," ",side," ",ui.game.turn," ",JSON.stringify(observed))
func finish():
 if not abort:
  for feature in observed:proof(int(observed[feature])>0,"Observed normal combat feature: "+str(feature))
 for source in origins:proof(FileAccess.get_sha256(source)==origins[source],"Source record unchanged: "+source)
 var f=FileAccess.open(PLAY_OUT+profile+"-result.json",FileAccess.WRITE);f.store_string(JSON.stringify({"passed":not abort,"failures":failures,"proofs":proofs,"observed":observed,"source":ORIGINAL,"source_sha256":origins,"inputs":inputs,"input_trace":input_trace,"operations":operations,"shots":shots,"stat_edits":false,"position_edits":false,"rng_edits":false,"forced_outcomes":false},"  "));f.close();print("NORMAL_RESULT ",profile," ",JSON.stringify({"passed":not abort,"failures":failures,"observed":observed,"inputs":inputs}))
 call_deferred("shutdown",1 if abort else 0)
func shutdown(code:int):
 # Release the rendered tree after the replay coroutine has returned.
 photo_vp.queue_free();ui=null;phone=null;photo_vp=null
 await process_frame;await process_frame;quit(code)

func plan(u:Dictionary)->Dictionary:
 var g=ui.game
 if g.Traits.has(u,"practice"):
  # Bring the swordsman to the front through legal moves instead of letting
  # the generic campaign planner follow distant optional objectives.
  var best={};var value=-999999.0
  for cell in g.reachable(u).costs:
   if not g.can_stop(u,cell):continue
   var candidate=g.combatant_at(u,cell);var danger=risk(u,cell)
   for target in g.targets(candidate):
    var stats=g.Rules.attack_stats(candidate,target,g.terrain_avoid(g.pos(target)))
    var score=100.0+mini(int(target.hp),int(stats.damage))*2+stats.hit*.1-danger
    if score>value:value=score;best={"kind":"attack","cell":cell,"score":score,"target":str(target.id),"spell":-1}
  if not best.is_empty():return best
  for cell in g.reachable(u).costs:
   if not g.can_stop(u,cell):continue
   var danger=risk(u,cell)
   if danger>=int(u.hp)-4:continue
   var nearest=999
   for target in g.living("enemy"):nearest=mini(nearest,distance(cell,g.pos(target)))
   var score=-nearest*10.0-danger
   if score>value:value=score;best={"kind":"wait","cell":cell,"score":score,"target":"","spell":-1}
  if not best.is_empty():return best
 if g.route=="alm" and observed.crossfire==0 and str(u.id)=="beck":
  var bow=g.find_unit("daan");var partner_cells=g.reachable(u).costs
  var base=g.Rules.attack_range(bow).y
  if not bow.is_empty() and not bow.acted:
   for cell in g.reachable(bow).costs:
    if not g.can_stop(bow,cell):continue
    for enemy in g.living("enemy"):
     if distance(cell,g.pos(enemy))!=base+1:continue
     for d in g.DIRECTIONS:
      var near=cell+d
      if partner_cells.has(near) and g.can_stop(u,near) and near!=g.pos(bow):
       coordinated={"cell":cell,"target":str(enemy.id)}
       return {"kind":"wait","cell":near,"score":999.0,"target":"","spell":-1}
 if str(u.id)=="daan" and not coordinated.is_empty() and observed.crossfire==0:
  var target=g.find_unit(str(coordinated.target))
  if not target.is_empty() and int(target.hp)>0:return {"kind":"attack","cell":coordinated.cell,"score":999.0,"target":str(target.id),"spell":-1}
 if str(u.id)=="eileen" and g.Traits.has(u,"light"):
  var best={};var value=-999999.0
  for cell in g.reachable(u).costs:
   if not g.can_stop(u,cell):continue
   var candidate=g.combatant_at(u,cell);candidate.weapon_index=23
   for target in g.targets(candidate):
    var score=10.0*mini(int(target.hp),g.Rules.attack_stats(candidate,target,g.terrain_avoid(g.pos(target))).damage)-distance(cell,g.pos(u))
    if score>value:value=score;best={"kind":"attack","cell":cell,"score":score,"target":str(target.id),"spell":23}
  if not best.is_empty():return best
 return super.plan(u)
func act(id:String)->void:
 var g=ui.game;var u=g.find_unit(id)
 if u.is_empty() or int(u.hp)<=0 or u.acted or abort:return
 var stacks=int(u.get("trait_skill",0));var base_skill=int(u.skill)
 await super.act(id)
 if abort:return
 if id=="daan" and not coordinated.is_empty() and observed.crossfire==0:
  var range_now=g.Rules.attack_range(g.combatant_at(u,g.pos(u))).y
  var dist_=distance(g.pos(u),g.pos(g.find_unit(str(coordinated.target))))
  proof(range_now==g.Rules.attack_range(u).y+1 and dist_==range_now,"Normal coordinated bow attack reaches the extra range",{"range":range_now,"distance":dist_,"bow":u.id,"partner":g.find_unit("beck").position})
  observed.crossfire+=1;await shot("crossfire-shot")
 if g.Traits.has(u,"practice") and int(u.get("trait_skill",0))>stacks:
  var landed=ui.combat.get("events",[]).filter(func(e):return e.attacker==id and e.hit).size()
  proof(int(u.skill)==base_skill and int(u.get("trait_skill",0))==mini(10,stacks+landed),"Normal sword hits accumulate temporary technique",{"before":stacks,"after":u.get("trait_skill",0),"landed":landed,"permanent":u.skill})
  observed.practice+=1
  if observed.practice==1:await shot("practice-hits")
 if id=="eileen" and ui.combat.get("attacker","")==id:
  var events=ui.combat.get("events",[]).filter(func(e):return e.attacker==id and int(e.weapon_index)==23)
  if not events.is_empty():
   proof(events.all(func(e):return int(e.hp_cost)==0 and int(e.source_hp_before)-int(e.source_hp_after)==int(e.get("self_damage",0))+int(e.get("reflection_damage",0))),"Normal fireball attacks pay zero HP",{"events":events})
   observed.light+=1
   if observed.light==1:await shot("free-fireball")

func final_observations():
 var u=ui.game.find_unit("carlo")
 if not u.is_empty():
  var original=State.read_json(PLAY_OUT+"east-entry.json").units.filter(func(a):return a.id=="carlo")[0]
  proof(int(u.get("trait_skill",0))>=2 and int(u.skill)==int(original.skill),"Multiple normal hits and counters accumulate technique without permanent growth",{"stack":u.get("trait_skill",0),"base":u.skill,"effective":ui.game.Traits.skill(u)})
  if abort:return
  cursor_to(ui.game.pos(u));key(KEY_TAB);await shot("practice-final-status")
  key(KEY_Z);await shot("practice-final-detail");key(KEY_X);key(KEY_X)
