extends "/private/tmp/hub-memory-compare-20261116/capture.gd"
const DEST="/private/tmp/hub-memory-refine-20261116/"
var reader={"profiles":{},"entries":[],"progress":[{"id":"chapter2","label":"到第二章结束"},{"id":"full","label":"完整解锁审阅"}]}
var revision_shots=[]
var current_before=false
func reset(before:bool):
 ui.game=fresh();ui.review_before=before;current_before=before
 ui.world_ambient=load(DEST+"before_ambient.gd").new() if before else load("res://core/world_ambient.gd").new()
 ui.story_memories=load("res://core/story_memories.gd").new(ui)
 ui.view="hub";ui.ui_mode="inspect";ui.busy=false;ui.batch_running=false;ui._clear_menu();ui.notice_time=0;ui.phase_time=0;ui.elapsed=.5
func snap(name:String,before:bool=false):
 await frame();await RenderingServer.frame_post_draw
 var img=screen.get_texture().get_image();img.save_png(DEST+profile+"-"+name+".png")
 var issues=ui.layout_errors.duplicate()
 if phone!=null:issues.append_array(phone.layout_errors)
 if not before and not issues.is_empty():errors.append({"name":name,"issues":issues})
 revision_shots.append({"name":profile+"-"+name,"before":before,"size":[img.get_width(),img.get_height()],"errors":issues})
func hub(before:bool,room:String):
 reset(before);ui.hub_controller.enter_room(room,false,false)
 await snap(("before-" if before else "after-")+room,before)
 if room=="H23":
  ui.plot_pages=ui._paginate_plot({"speaker":"薇娅的舵手","text":"是我。岛上买不到药，有几个伙计重病。薇娅船长带他们上船，想去西大陆的海峡城试试。"});ui.plot_index=0;ui.plot_persistent=false;ui.plot_return="hub";ui.dialogue_reveal=999;ui.view="plot"
  await snap(("before-" if before else "after-")+"sailor",before)
func rect_pixels(rect:Rect2)->Array:
 var scale=float(phone.pixel_scale) if phone!=null else 4.
 var offset=phone.game_rect.position if phone!=null else Vector2.ZERO
 var at=offset+(rect.position+ui._canvas_offset())*scale
 return [at.x,at.y,rect.size.x*scale,rect.size.y*scale]
func readers():
 var entries=Rules.data().stories.filter(func(e):return int(e.chapter)<=2 and e.category in ["main","side"])
 var exported={};var seen={}
 for progress in ["chapter2","full"]:
  reset(false);unlock();ui.game.flags.D31_done=progress=="full";ui.view="memory_reader";ui.game.mode="world"
  await frame()
  var m=ui.story_memories
  for e in entries:
   m.entry=e;m.page=0;m.last_bounds=Rect2();m.reflow()
   var identity=(str(e.id)+JSON.stringify(Rules.paragraphs(ui.game,e))+str(m.adjacent_story(-1).get("id",""))+str(m.adjacent_story(1).get("id",""))).sha256_text().substr(0,10)
   var key=str(e.code)+"-"+identity
   if not seen.has(key):
    var pages=[]
    for page in range(m.spreads.size()):
     m.page=page
     var name="reader-"+key+"-%02d"%page;await snap(name)
     pages.append({"file":profile+"-"+name+".webp","number":page+1,"buttons":{"previous":rect_pixels(m.footer_button(false)),"next":rect_pixels(m.footer_button(true)),"directory":rect_pixels(m.header_button(true))},"previous":m.can_turn(-1),"next":m.can_turn(1)})
    seen[key]=pages
   if not exported.has(str(e.id)):exported[str(e.id)]={}
   exported[str(e.id)][progress]=seen[key]
 reader.profiles[profile]={"size":[screen.size.x,screen.size.y],"stories":exported}
 if reader.entries.is_empty():
  for e in entries:reader.entries.append({"id":e.id,"code":e.code,"title":e.title,"chapter":int(e.chapter),"category":e.category})
func setup(before:bool):
 phone=null;screen=SubViewport.new();screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen)
 if profile!="pc":
  screen.size=Vector2i(2556,1179) if profile=="mobile" else Vector2i(1334,750)
  phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(177,0,2202,1116) if profile=="mobile" else Rect2(0,0,1334,750);phone.journal_directory_override=DEST+"slots";screen.add_child(phone);await process_frame
  phone.set_process(false);phone.game_ui.queue_free();await process_frame
 else:
  screen.size=Vector2i(1704,960);screen.size_2d_override=Vector2i(426,240);screen.size_2d_override_stretch=true
 ui=load(DEST+("prior_ui.gd" if before else "current_ui.gd")).new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.set_meta("phone",profile!="pc");ui.game.slot_directory=DEST+"slots";ui.game.save_path=DEST+"unused.json"
 if phone!=null:phone.game_ui=ui;phone.game_view.add_child(ui);phone._layout()
 else:screen.add_child(ui)
 await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
func dispose():
 ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
func run():
 create_timer(150).timeout.connect(func():quit(2))
 for layout in ["mobile","pc","compact"]:
  profile=layout
  for before in [true,false]:
   await setup(before)
   if OS.get_environment("READERS_ONLY")!="1":
    for room in ["H23","H04","H22"]:await hub(before,room)
    await world(before)
    if not before and layout!="compact":
     for n in range(32):ui.elapsed=float(n)/4.;await snap("world-frame-%02d"%n)
   if not before and layout!="compact":await readers()
   await dispose()
 var f=FileAccess.open(DEST+"reader.json",FileAccess.WRITE);f.store_string(JSON.stringify(reader,"  "));f.close()
 f=FileAccess.open(DEST+"checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"errors":errors,"captures":revision_shots,"scope":"prior delivered version vs current revision; all reader pages rendered by Godot in mobile and PC layouts"},"  "));f.close()
 print("REFINED_READER ",revision_shots.size()," frames; errors=",errors);quit(0 if errors.is_empty() else 1)
