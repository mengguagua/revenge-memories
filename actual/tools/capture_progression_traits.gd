extends SceneTree
const OUT="res://reports/progression-traits-20261114/"
var vp
var ui
var jobs=[]
var sweep_errors=[]
var sweep_count=0
var input_checks=[]
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(2);return
 call_deferred("run")
func frame():
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
func shot(name):
 ui.queue_redraw();await frame()
 vp.get_texture().get_image().save_png(OUT+name+".png")
 var problems=ui.layout_errors.duplicate();var audit=ui.presentation_audit.get("field_notes",{})
 if ui.view=="field_notes":
  for body in audit.get("bodies",[]):
   if not body.safe.encloses(body.bounds) or (body.has("well_safe") and not body.well_safe.encloses(body.bounds)):problems.append("Character outside preview well: "+str(body.tag))
  for icon in audit.get("icons",[]):
   if not audit.panel.grow(-8).encloses(icon.bounds):problems.append("Icon outside panel: "+str(icon.id))
   for text_ in audit.get("text",[]):
    if icon.bounds.intersects(text_.bounds):problems.append("Icon overlaps text: "+str(icon.id))
 jobs.append({"name":name,"errors":problems,"size":vp.size,"icons":audit.get("icons",[]),"bodies":audit.get("bodies",[]),"text":audit.get("text",[]),"surfaces":audit.get("surfaces",[])})
func setup(owner):
 ui=owner;ui.set_process(false);ui.audio.stop_all();ui.game.new_game();ui.game.slot_directory="/private/tmp/progression-qa/slots";ui.game.save_path="/private/tmp/progression-qa/save.json"
 ui.game.roster.otto=ui.game._initial_character("otto");ui.game.roster.otto.level=7;ui.view="world";ui.busy=false;ui.game.story_events.clear();ui.game.mode="world"
 ui.field_notes.return_view="world";ui.field_notes.open_promotions();ui.field_notes.return_view="world"
 ui.field_notes.selected=ui.field_notes.entries.find({"id":"otto","target":2});ui.field_notes._detail()
func run():
 DirAccess.make_dir_recursive_absolute("/private/tmp/progression-qa")
 if "old-phone" in OS.get_cmdline_user_args():await old_phone();quit();return
 var before="before" in OS.get_cmdline_user_args()
 for spec in [Vector2i(426,240),Vector2i(256,240)]:
  vp=SubViewport.new();vp.size=spec;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
  ui=load("res://scenes/main.tscn").instantiate();ui.game.save_path="/private/tmp/progression-qa/initial.json";ui.game.slot_directory="/private/tmp/progression-qa/slots";vp.add_child(ui);await frame();setup(ui)
  var tag=("before-" if before else "after-")+("pc" if spec.x==426 else "narrow")
  await shot(tag+"-preview")
  if not before:
   ui.field_notes.accept();await shot(tag+"-traits");ui.field_notes.accept();await shot(tag+"-confirm")
  if not before and spec.x==426:
   await sweep();await battle_checks()
  ui.queue_free();vp.queue_free();await process_frame
 if not before:
  for spec in [Vector2i(2556,1179),Vector2i(1334,750)]:
   vp=SubViewport.new();vp.size=spec;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
   var phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/progression-qa/phone";phone.safe_area_override=Rect2(177,0,2202,1116) if spec.x==2556 else Rect2(0,0,1334,750);vp.add_child(phone);await frame();phone.set_process(false);setup(phone.game_ui);phone._layout();await frame()
   await shot("after-phone-"+str(spec.x)+"-preview")
   ui.field_notes.accept();await shot("after-phone-"+str(spec.x)+"-traits")
   var m=ui.field_notes;var point=phone.game_rect.position+(m.progression.card(1).get_center()+ui._canvas_offset())*phone.pixel_scale
   phone._finger(0,point,true);phone._finger(0,point,false)
   input_checks.append({"check":"phone selects second trait without committing","passed":m.trait_choice==1 and not ui.game.roster.otto.has("progression_traits")})
   m.accept();await shot("after-phone-"+str(spec.x)+"-confirm")
   input_checks.append({"check":"permanent confirmation defaults to return","passed":m.choice==1})
   point=phone.game_rect.position+(m.progression.button(0).get_center()+ui._canvas_offset())*phone.pixel_scale
   phone._finger(1,point,true);phone._finger(1,point,false)
   input_checks.append({"check":"phone confirms permanent guard choice","passed":ui.game.Traits.has(ui.game.roster.otto,"guard")})
   await shot("after-phone-"+str(spec.x)+"-completed")
   ui.view="world";ui.field_notes.open_trait_info("otto");await shot("after-phone-"+str(spec.x)+"-trait-detail")
   point=phone.game_rect.position+(m.progression.button(1).get_center()+ui._canvas_offset())*phone.pixel_scale
   phone._finger(2,point,true);phone._finger(2,point,false)
   input_checks.append({"check":"read-only previous control keeps trait detail open","passed":ui.view=="field_notes" and m.mode=="trait_read"})
   point=phone.game_rect.position+(m.progression.button(0).get_center()+ui._canvas_offset())*phone.pixel_scale
   phone._finger(3,point,true);phone._finger(3,point,false)
   input_checks.append({"check":"read-only return button matches keyboard confirmation","passed":ui.view=="world" and ui.game.Traits.has(ui.game.roster.otto,"guard")})
   phone.queue_free();vp.queue_free();await process_frame
 var f=FileAccess.open(OUT+("before" if before else "capture")+"-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify(jobs,"  "));f.close()
 if not before:
  f=FileAccess.open(OUT+"layout-sweep.json",FileAccess.WRITE);f.store_string(JSON.stringify({"screens":sweep_count,"errors":sweep_errors,"inputs":input_checks},"  "));f.close()
 await frame();quit(1 if not sweep_errors.is_empty() or jobs.any(func(j):return not j.errors.is_empty()) or input_checks.any(func(c):return not c.passed) else 0)
func sweep():
 var original=vp.size;var m=ui.field_notes
 for size in [Vector2i(256,240),Vector2i(360,240),Vector2i(392,240),Vector2i(426,240),Vector2i(444,250),Vector2i(550,279)]:
  vp.size=size;await frame()
  for node in ui.game.Traits.data():
   m.trait_node=node;m.record={"id":"otto"};m.trait_pending=true
   for option in range(2):
    m.trait_choice=option
    for screen in ["traits","trait_confirm"]:
     m.mode=screen;m.choice=1 if screen=="trait_confirm" else 0;ui.queue_redraw();await frame();sweep_count+=1
     for issue in ui.layout_errors:sweep_errors.append(str(size)+" "+str(node)+" "+str(option)+" "+screen+" "+issue)
  m.mode="list";m._list();ui.queue_redraw();await frame()
  for issue in ui.layout_errors:sweep_errors.append(str(size)+" list "+issue)
 vp.size=original
 m.record={"id":"otto"};m.trait_node="2";m.trait_choice=0;m.mode="traits"


func battle_checks():
 ui.game.new_game();ui.game.world_node=2;ui.game.HeroProfessions.apply(ui.game.roster.hunapu);ui.game.Traits.choose(ui.game.roster.hunapu,"dawn_warrior","dawn");ui.game.start_battle(101);ui.game.story_events.clear()
 var a=ui.game.find_unit("hunapu");var e=ui.game.living("enemy")[0]
 a.position=[6,13];e.position=[7,13];e.hp=120;e.max_hp=120;e.defence=25;e.strength=1;e.speed=0
 ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.instant_mode=true;ui.game.selected_id=a.id
 await ui._play_combat(a.id,e.id)
 ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui._process(0)
 input_checks.append({"check":"real combat opens canto with actor still spent","passed":ui.ui_mode=="trait_canto" and a.acted and int(a.get("trait_canto_pending",0))==2})
 await shot("after-pc-canto")
 var cells=ui.game.reachable(a).costs.keys().filter(func(c):return c!=ui.game.pos(a) and ui.game.can_stop(a,c))
 var before=ui.game.pos(a)
 if not cells.is_empty():ui.game.cursor=cells[0];await ui._complete_trait_canto()
 input_checks.append({"check":"real canto input moves once without another action","passed":ui.game.pos(a)!=before and a.acted and not a.has("trait_canto_pending")})
 await shot("after-pc-canto-completed")
 ui.game.new_game();ui.game.roster.carlo=ui.game._initial_character("carlo");ui.game.roster.carlo.class_id=9;ui.game.roster.carlo.progression_traits={"9":"practice"};ui.game.party.append("carlo");ui.game.parties.alm=ui.game.party.duplicate();ui.game.world_node=2;ui.game.start_battle(101);ui.game.story_events.clear()
 a=ui.game.find_unit("carlo");e=ui.game.living("enemy")[0];a.position=[6,13];a.speed=40;e.position=[7,13];e.hp=120;e.max_hp=120;e.defence=30;e.speed=0;e.strength=1
 var original_skill=int(a.skill);var hit_count=0
 var plan=ui.game.plan_combat(a.id,e.id)
 for event in plan.events:
  if event.attacker==a.id and event.hit:hit_count+=1
  ui.game.commit_strike(event)
 input_checks.append({"check":"real planned hits add temporary technique only","passed":int(a.get("trait_skill",0))==hit_count and int(a.skill)==original_skill})
 ui.view="battle";ui.ui_mode="status";ui.status_id="carlo";await shot("after-pc-technique-status")
 ui._accept();await shot("after-pc-trait-detail")
 input_checks.append({"check":"status opens read-only trait details","passed":ui.view=="field_notes" and ui.field_notes.mode=="trait_read"})
 ui._accept()
 input_checks.append({"check":"read-only keyboard confirmation returns to status","passed":ui.view=="battle" and ui.ui_mode=="status"})

func old_phone():
 for spec in [Vector2i(2556,1179),Vector2i(1334,750)]:
  vp=SubViewport.new();vp.size=spec;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
  var phone=load("res://scenes/phone.tscn").instantiate();phone.journal_directory_override="/private/tmp/progression-qa/phone-old";phone.safe_area_override=Rect2(177,0,2202,1116) if spec.x==2556 else Rect2(0,0,1334,750);vp.add_child(phone);await frame();phone.set_process(false)
  ui=phone.game_ui;ui.field_notes=load("res://reports/progression-traits-20261114/old_field_notes.gd").new(ui);setup(ui);phone._layout();await frame();await shot("before-phone-"+str(spec.x)+"-preview")
  ui.field_notes.mode="confirm";await shot("before-phone-"+str(spec.x)+"-confirm")
  phone.queue_free();vp.queue_free();await process_frame
