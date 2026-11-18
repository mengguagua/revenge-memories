extends SceneTree
class MemoryState extends "res://core/game_state.gd":
 func save_game()->bool:return true
const OUT="/private/tmp/story-hub-polish.ofmrxh"
const Rules=preload("res://core/story_memory_rules.gd")
var screen
var phone
var ui
var errors=[]
var audits=[]
var export_entries=[]
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 call_deferred("run")
func fresh():
 var g=MemoryState.new();g.new_game();g.chapter=2;g.route="celica";g.stage_id=202;g.world_node=19;g.battle_data=g.stages[202].duplicate(true)
 g.parties.celica=["eileen","mireille","lisa","carlo","lord"];g.party=g.parties.celica.duplicate()
 for id in g.party:g.roster[id]=g._initial_character(id)
 g.mode="world";g.flags.east_recruit_ready={"lord":true};g.flags.F22_confirmed=true
 return g
func full(g,later:bool=false):
 for e in Rules.data().stories:
  if int(e.chapter)>2 or e.category=="background":continue
  if e.get("stage",0)>0 and not g.cleared_stages.has(int(e.stage)):g.cleared_stages.append(int(e.stage))
  if not str(e.get("flag","")).is_empty():g.flags[str(e.flag)]=true
 for flag in ["F22_confirmed","F23_confirmed","sea_chart_collected","chapter2_complete"]:g.flags[flag]=true
 g.flags.D31_done=later
func check_layout(name:String):
 if not ui.layout_errors.is_empty() or not phone.layout_errors.is_empty():errors.append({"name":name,"ui":ui.layout_errors.duplicate(),"phone":phone.layout_errors.duplicate()})
func frame():
 phone._sync_controls();ui.queue_redraw();phone.queue_redraw()
 for i in range(2):await process_frame
func snap(name:String):
 await frame();await RenderingServer.frame_post_draw;check_layout(name)
 screen.get_texture().get_image().save_png(OUT+"/"+name+".png")
func scenes(label:String):
 var g=fresh();ui.game=g;ui.view="hub";ui.ui_mode="inspect";ui.busy=false;ui.batch_running=false;ui._clear_menu();ui.notice_time=0;ui.phase_time=0
 if OS.get_environment("WORLD_ONLY")=="1":
  ui.view="world";g.mode="world";g.world_node=20;ui.world_actor=Vector2(44,46)*16;ui.world_path.clear();ui.elapsed=.1
  await snap(label+"-reef-water-a");ui.elapsed=1.35;await snap(label+"-reef-water-b")
  if label=="wide":
   for n in range(32):ui.elapsed=float(n)/4;await snap("world-frame-%02d"%n)
  audits.append({"world":label,"ambient":ui.world_ambient.audit.duplicate(true)})
  return
 ui.hub_controller.enter_room("H23",false,false);await snap(label+"-hub")
 ui.plot_pages=ui._paginate_plot({"speaker":"薇娅的舵手","text":"是我。岛上买不到药，有几个伙计重病。薇娅船长带他们上船，想去西大陆的海峡城试试。"});ui.plot_index=0;ui.plot_persistent=false;ui.plot_return="hub";ui.dialogue_reveal=999;ui.view="plot";await snap(label+"-sailor")
 ui.view="world";g.mode="world";g.world_node=20;ui.world_actor=Vector2(44,46)*16;ui.world_path.clear();ui.elapsed=.1
 var rng=g.rng_state;await snap(label+"-reef-water-a");ui.elapsed=1.35;await snap(label+"-reef-water-b")
 if g.rng_state!=rng:errors.append("ambient mutated RNG")
 audits.append({"world":label,"ambient":ui.world_ambient.audit.duplicate(true)})
 full(g);var m=ui.story_memories;m.clear_motion();ui.view="memory_reader"
 for code in ["H01","F22","D00"]:
  m.entry=Rules.data().stories.filter(func(e):return e.category=="main" and e.code==code)[0];m.page=0;m.last_bounds=Rect2();m.reflow();await snap(label+"-book-"+code)
  if code=="D00":m.page=m.spreads.size()-1;await snap(label+"-book-redacted")
 m.catalog_initialized=true;m.category="main";m.chapter=2;m.open_catalog();await snap(label+"-catalog")
 # Inspect every new first-two-chapter page at the actual mobile layout.
 for e in Rules.data().stories:
  if int(e.chapter)>2 or e.category not in ["main","side"]:continue
  m.entry=e;m.page=0;m.last_bounds=Rect2();ui.view="memory_reader";m.reflow()
  for page in range(m.spreads.size()):
   m.page=page;await frame();check_layout(label+"-"+str(e.id)+"-"+str(page))
  audits.append({"layout":label,"entry":e.id,"pages":m.spreads.size()})
func export_text():
 var g=fresh();var late=fresh();full(g);full(late,true)
 var opening=fresh();opening.flags.F22_confirmed=false;opening.flags.prologue_done=true;opening.flags.village_ready=true
 var war=fresh();full(war);war.flags.F22_confirmed=false;war.flags.F23_confirmed=false;war.flags.sea_chart_collected=false;war.flags.chapter2_complete=false
 for stage in [203,204,205,206,211,212]:war.cleared_stages.erase(stage)
 for e in Rules.data().stories:
  if int(e.chapter)>2 or e.category not in ["main","side"]:continue
  export_entries.append({"id":e.id,"code":e.code,"title":e.title,"chapter":e.chapter,"category":e.category,"image":e.image,"narrative":e.narrative,"states":{"opening":Rules.paragraphs(opening,e),"F22":Rules.paragraphs(war,e),"chapter2":Rules.paragraphs(g,e),"full":Rules.paragraphs(late,e)}})
 var f=FileAccess.open(OUT+"/narratives.json",FileAccess.WRITE);f.store_string(JSON.stringify(export_entries,"  "));f.close()
func run():
 screen=SubViewport.new();screen.size=Vector2i(2556,1179);screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen)
 phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(177,0,2202,1116);phone.journal_directory_override=OUT+"/slots";screen.add_child(phone);await process_frame
 ui=phone.game_ui;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
 await scenes("wide")
 screen.size=Vector2i(1334,750);phone.safe_area_override=Rect2(0,0,1334,750);phone._layout();await scenes("compact")
 export_text();ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
 var f=FileAccess.open(OUT+("/world-checks.json" if OS.get_environment("WORLD_ONLY")=="1" else "/visual-checks.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"errors":errors,"audits":audits},"  "));f.close()
 print("HUB_MEMORY_VISUAL entries=",export_entries.size()," errors=",errors);quit(0 if errors.is_empty() else 1)
