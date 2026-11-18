extends "/Users/gcc/gaocc/project/revenge-memories/art-review/phantom-20261113/source/round1.gd"
const Faces=preload("res://core/portrait_library.gd")
const PHANTOM_PORTRAIT_OUT="/private/tmp/phantom-portraits-20261113/"
func shot(name:String)->void:
 await process_frame;await RenderingServer.frame_post_draw
 phantom_screen.get_texture().get_image().save_png(PHANTOM_PORTRAIT_OUT+name+".png")
func run()->void:
 DirAccess.make_dir_recursive_absolute(PHANTOM_PORTRAIT_OUT)
 phantom_screen=SubViewport.new();phantom_screen.size=Vector2i(1334,750);phantom_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(phantom_screen)
 phantom_phone=Phone.new();phantom_phone.journal_directory_override=PHANTOM_PORTRAIT_OUT;phantom_screen.add_child(phantom_phone);await process_frame
 ui=phantom_phone.game_ui;ui.instant_mode=true
 var original="res://reports/phantom-20261113/round1-after-summon.json";var original_hash=FileAccess.get_sha256(original)
 ui.game.save_path=original;assert(ui.game.load_game());ui.game.save_path=PHANTOM_PORTRAIT_OUT+"working.json"
 ui._resume_journey();await settle();ui.set_physics_process(false)
 var g=ui.game;var caster=g.find_unit("mireille")
 var donor=g.units.filter(func(u):return g.Phantoms.is_phantom(u))[0]
 var index=g.units.find(donor);var coordinate=donor.position.duplicate();var identifier=str(donor.id)
 var normal_before=Faces.unit(g,caster);var records=[];var paths=[]
 for cid in g.Phantoms.pool(3):
  var unit=g.Phantoms.body(g,caster,cid);unit.id=identifier;unit.position=coordinate.duplicate();unit.phantom_slot=0;g.units[index]=unit
  cursor_to(g.pos(unit));key(KEY_TAB);assert(ui.ui_mode=="status")
  ui.portrait_compare_legacy=true;await shot("class-%d-before"%cid)
  var old=ui._unit_portrait(unit)
  ui.portrait_compare_legacy=false;await shot("class-%d-after"%cid)
  var face=ui._unit_portrait(unit)
  assert(face.key=="phantom_class_"+str(cid) and not paths.has(face.path));paths.append(face.path)
  assert(load(face.path).get_size()==Vector2(48,48))
  assert(str(ui.presentation_audit.status_unit)==identifier)
  assert(phantom_phone.layout_errors.is_empty() and ui.layout_errors.is_empty())
  records.append({"class_id":cid,"profession":str(ui.presentation_audit.status_profession),"before":old,"after":face,"stats":unit,"phone_errors":phantom_phone.layout_errors,"layout_errors":ui.layout_errors})
  key(KEY_X)
 assert(records.size()==14 and Faces.unit(g,caster)==normal_before)
 var result={"passed":true,"count":records.size(),"source_unchanged":original_hash==FileAccess.get_sha256(original),"normal_portrait_unchanged":Faces.unit(g,caster)==normal_before,"inputs":inputs,"screen":[1334,750],"pixel_scale":phantom_phone.pixel_scale,"game_rect":str(phantom_phone.game_rect),"records":records,"scope":"Controlled profession fixtures using current phantom body rules in the same real F32 summoned checkpoint. Status opened with ordinary keyboard input. Before switches only portrait lookup to prior behavior; after uses current source. No save writes or combat changes."}
 var f=FileAccess.open("res://reports/phantom-20261113/portraits.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("PHANTOM_PORTRAITS14 unique48px class portraits;28 before/after status screenshots;layout and formal portrait PASS")
 phantom_phone.queue_free();await process_frame;quit()
