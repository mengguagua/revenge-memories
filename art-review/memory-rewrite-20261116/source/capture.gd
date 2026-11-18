extends SceneTree
const Rules=preload('res://core/story_memory_rules.gd')
const DEST='/private/tmp/memory-rewrite-20261116/'
class ReviewState extends 'res://core/game_state.gd':
 func save_game()->bool:return true
var ui
var phone
var screen
var profile='mobile'
var errors=[]
var manifest={'profiles':{},'entries':[],'progress':[{'id':'chapter1','label':'第一章完成'},{'id':'chapter2','label':'第二章完成'},{'id':'full','label':'全章节已亲历审阅'}]}
var checks=[]
func _initialize():
 if OS.get_environment('CHRONO_BACKGROUND_GUARD_ACTIVE')!='1':quit(1);return
 Engine.max_fps=60;create_timer(240).timeout.connect(func():quit(2));call_deferred('run')
func setup():
 screen=SubViewport.new();screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(screen);phone=null
 if profile!='pc':
  screen.size=Vector2i(2556,1179) if profile=='mobile' else Vector2i(1334,750)
  phone=load('res://scenes/phone.tscn').instantiate();phone.safe_area_override=Rect2(177,0,2202,1116) if profile=='mobile' else Rect2(0,0,1334,750);phone.journal_directory_override=DEST+'slots';screen.add_child(phone);await process_frame
  phone.set_process(false);phone.game_ui.queue_free();await process_frame
 else:
  screen.size=Vector2i(1704,960);screen.size_2d_override=Vector2i(426,240);screen.size_2d_override_stretch=true
 ui=load('res://core/main.gd').new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.set_meta('phone',profile!='pc');ui.game.slot_directory=DEST+'slots';ui.game.save_path=DEST+'unused.json'
 if phone!=null:phone.game_ui=ui;phone.game_view.add_child(ui);phone._layout()
 else:screen.add_child(ui)
 await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true;ui.set_meta('memory_no_animation',true);ui.audio.stop_all()
func grant(g,condition):
 if condition is String:
  if condition not in ['completed','unlocked']:g.flags[condition]=true
 elif condition is Dictionary:
  if condition.has('stage'):
   if not g.cleared_stages.has(int(condition.stage)):g.cleared_stages.append(int(condition.stage))
  elif condition.has('flag') and str(condition.flag)!='prometheus_outcome':g.flags[str(condition.flag)]=condition.get('value',true)
  elif condition.has('all'):
   for c in condition.all:grant(g,c)
  elif condition.has('any'):grant(g,condition.any[0])
func state(progress:String):
 var g=ReviewState.new();g.new_game();var limit=5 if progress=='full' else 2 if progress=='chapter2' else 1
 g.chapter=limit;g.route='celica' if limit==2 else 'alm';g.mode='world';g.flags.prologue_done=true
 for e in Rules.data().stories:
  if e.category=='background' or int(e.chapter)>limit:continue
  if int(e.get('stage',0))>0 and not g.cleared_stages.has(int(e.stage)):g.cleared_stages.append(int(e.stage))
  if not str(e.get('flag','')).is_empty():g.flags[str(e.flag)]=true
  for p in e.narrative:grant(g,p.get('gate','completed'))
 for e in Rules.data().stories:
  if e.category!='background' or int(e.chapter)>limit:continue
  var id=str(e.get('character',''))
  if not id.is_empty():
   g.roster[id]=g._initial_character(id)
   var route=str(g.characters[id].get('route','alm'));g.parties[route].append(id)
  if progress=='full':
   if not str(e.get('person','')).is_empty():Rules.record(g,[{'speaker':str(e.person),'text':'审阅进度'}],{'room':'H55','return':'hub'})
   for p in e.narrative:grant(g,p.get('gate','unlocked'))
 g.flags.prometheus_outcome='maintenance';g.party=g.parties[g.route].duplicate();g.flags.S41_register_saved=true if progress=='full' else false
 ui.game=g;ui.story_memories=load('res://core/story_memories.gd').new(ui);ui.view='memory_reader';ui._clear_menu();ui.notice_time=0;ui.busy=false
func frame():
 if phone!=null:phone._sync_controls();phone.queue_redraw()
 ui.queue_redraw();await process_frame;await process_frame
func rect_pixels(r:Rect2)->Array:
 var scale=float(phone.pixel_scale) if phone!=null else 4.;var offset=phone.game_rect.position if phone!=null else Vector2.ZERO
 var at=offset+(r.position+ui._canvas_offset())*scale
 return [at.x,at.y,r.size.x*scale,r.size.y*scale]
func snap(name:String):
 await frame();await RenderingServer.frame_post_draw
 var img=screen.get_texture().get_image();img.save_png(DEST+name+'.png')
 var issues=ui.layout_errors.duplicate()
 if phone!=null:issues.append_array(phone.layout_errors)
 for a in ui.story_memories.text_audit:
  if not a.safe.encloses(a.bounds):issues.append(str(a))
 if not issues.is_empty():errors.append({'file':name,'issues':issues})
 checks.append({'file':name,'errors':issues})
func readers():
 var exported={};var seen={};var states={};var directories={};var settings={};var catalog_buttons={}
 for progress in ['chapter1','chapter2','full']:
  state(progress);await frame();var m=ui.story_memories;states[progress]={}
  for e in Rules.data().stories:
   if not exported.has(e.id):exported[e.id]={}
   if not Rules.unlocked(ui.game,e):exported[e.id][progress]=[];continue
   m.entry=e;m.category=e.category;m.page=0;m.last_bounds=Rect2();m.reflow()
   var paras=Rules.paragraphs(ui.game,e);states[progress][e.id]=paras
   var identity=(str(e.id)+JSON.stringify(paras)+str(m.adjacent_story(-1).get('id',''))+str(m.adjacent_story(1).get('id',''))).sha256_text().substr(0,10)
   var key=profile+'-'+str(e.id)+'-'+identity
   if not seen.has(key):
    var pages=[]
    for p in range(m.spreads.size()):
     m.page=p;var name=key+'-%02d'%p;await snap(name)
     pages.append({'file':name+'.webp','number':p+1,'buttons':{'previous':rect_pixels(m.footer_button(false)),'next':rect_pixels(m.footer_button(true)),'directory':rect_pixels(m.header_button(true)),'settings':rect_pixels(m.header_button(false))},'previous':m.can_turn(-1),'next':m.can_turn(1)})
    seen[key]=pages
   exported[e.id][progress]=seen[key]
  m.entry=Rules.data().stories.filter(func(e):return e.id=='memory-052')[0];m.category='background';m.chapter=0;m.catalog_initialized=true;m.open_catalog();m.catalog_index=1;m.ensure_catalog_visible();await snap(profile+'-catalog-'+progress)
  directories[progress]=profile+'-catalog-'+progress+'.webp'
  catalog_buttons[progress]={'settings':rect_pixels(m.catalog_geometry().settings),'close':rect_pixels(m.catalog_geometry().close)}
  m.mouse(m.catalog_geometry().settings.get_center());await snap(profile+'-settings-'+progress)
  settings[progress]={'file':profile+'-settings-'+progress+'.webp','return':rect_pixels(m.settings_button(3))}
 manifest.profiles[profile]={'size':[screen.size.x,screen.size.y],'stories':exported,'paragraphs':states,'directories':directories,'settings':settings,'catalogButtons':catalog_buttons}
func run():
 for layout in ['mobile','pc']:
  profile=layout;await setup();await readers();ui.audio.stop_all();screen.queue_free();await process_frame;await process_frame
 # Narrow mobile samples exercise wrapped time labels and the new header pair.
 profile='compact';await setup();state('full');await frame();var m=ui.story_memories
 for id in ['memory-002','memory-053']:
  m.entry=Rules.data().stories.filter(func(e):return e.id==id)[0];m.page=0;m.last_bounds=Rect2();m.reflow();await snap('compact-'+id)
 m.open_catalog();await snap('compact-catalog');ui.audio.stop_all();screen.queue_free();await process_frame
 for e in Rules.data().stories:manifest.entries.append({'id':e.id,'code':e.code,'title':e.title,'chapter':int(e.chapter),'category':e.category,'unlock_hint':e.get('unlock_hint','')})
 var f=FileAccess.open(DEST+'reader.json',FileAccess.WRITE);f.store_string(JSON.stringify(manifest,'  '));f.close()
 f=FileAccess.open(DEST+'checks.json',FileAccess.WRITE);f.store_string(JSON.stringify({'errors':errors,'captures':checks,'scope':'current Godot rendering, synthetic completed-story review progress, no player checkpoint writes'},'  '));f.close()
 print('MEMORY_NATIVE_REVIEW ',checks.size(),' frames; ',errors.size(),' errors');quit(0 if errors.is_empty() else 1)
