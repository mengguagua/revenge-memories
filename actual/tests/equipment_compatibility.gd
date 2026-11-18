extends SceneTree
## Focused equipment admission, legacy inventory conservation and real UI actions.
const State=preload("res://core/game_state.gd")
const Items=preload("res://core/item_rules.gd")
const Inventory=preload("res://core/battle_inventory.gd")
class MemoryState extends "res://core/game_state.gd":
 func save_game()->bool:return true
var checks=0
var errors=[]
var ui
var out="/private/tmp/equipment-compatibility-check"
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 checks+=1
 if not ok:errors.append(label);push_error(label)
func same(a,b)->bool:return JSON.stringify(a)==JSON.stringify(b)
func copies(stored:Array,id:int)->int:return stored.filter(func(value):return int(value)==id).size()
func fresh(persistent:bool=false):
 var g=State.new() if persistent else MemoryState.new();g.new_game();g.mode="world";g.save_path=out+"/save.json";return g
func add_lance(g):
 g.roster.lance=g._initial_character("lance");g.party.append("lance");g.parties.alm=g.party.duplicate()
func battle():
 var g=fresh();g.world_node=2;check(g.start_battle(101),"ordinary deployment starts")
 g.story_events=[];g.find_unit("otto").position=[7,14];g.find_unit("hunapu").position=[8,14];g.selected_id="otto";return g
func inventory_checks():
 var g=fresh();var before=g.roster.duplicate(true)
 check(not g.exchange_items("hunapu","otto") and same(g.roster,before),"preparation rejects incompatible swap atomically")
 g.roster.hunapu.item_id=49;g.roster.daan.item_id=63
 check(not g.exchange_items("hunapu","daan"),"swap validates incoming item for the first participant")
 g.roster.hunapu.item_id=59;g.roster.daan.item_id=49
 check(not g.exchange_items("hunapu","daan"),"swap validates incoming item for the second participant")
 add_lance(g);g.roster.otto.item_id=61;g.roster.lance.item_id=2
 check(g.exchange_items("otto","lance") and g.roster.otto.item_id==2 and g.roster.lance.item_id==61,"compatible two-way swap is still allowed")
 g.roster.otto.item_id=0;check(g.exchange_items("otto","lance") and g.roster.lance.item_id==0,"empty slot accepts only compatible incoming gear")
 g=fresh();g.convoy.alm=[61];before=g.roster.duplicate(true)
 check(not g.equip_from_convoy("hunapu",0,61).valid and same(g.roster,before) and g.convoy.alm==[61],"bag commit rejects incompatible equipment without mutation")
 g=battle();var a=g.find_unit("otto");var b=g.find_unit("hunapu");before=g.units.duplicate(true)
 check(Inventory.exchange_available(a,b) and not Inventory.can_exchange(a,b),"incompatible adjacent partner remains inspectable but cannot exchange")
 check(not Inventory.exchange(g,a.id,b.id) and same(g.units,before) and not a.acted and g.selected_id==a.id,"failed battle exchange spends no action and preserves selection and gear")
 a.item_id=49;b.item_id=48;g.roster.otto.item_id=49;g.roster.hunapu.item_id=48;b.acted=true
 check(Inventory.exchange(g,a.id,b.id) and a.acted and b.acted and a.item_id==48 and b.item_id==49,"valid exchange spends only initiator action and keeps recipient spent")
 check(g.roster.otto.item_id==48 and g.roster.hunapu.item_id==49,"valid battle swap syncs formal roster")
 for choice in ["new","discard_old"]:
  g=battle();g.flags.pending_loot=[{"item_id":61,"unit_id":"hunapu","route":"alm"}]
  before={"units":g.units.duplicate(true),"convoy":g.convoy.duplicate(true),"pending":g.flags.pending_loot.duplicate(true)}
  check(not Inventory.resolve_loot(g,choice) and same(g.units,before.units) and same(g.convoy,before.convoy) and same(g.flags.pending_loot,before.pending),"incompatible loot replacement preserves all items: "+choice)
 check(Inventory.resolve_loot(g,"store") and g.convoy.alm.has(61) and g.find_unit("hunapu").item_id==59,"incompatible loot can still be stored")
 g=battle();g.flags.pending_loot=[{"item_id":60,"unit_id":"hunapu","route":"alm"}]
 check(Inventory.resolve_loot(g,"new") and g.find_unit("hunapu").item_id==60 and g.convoy.alm.has(59),"compatible loot can replace current weapon")
 g=battle();g.convoy.alm.resize(40);g.convoy.alm.fill(48);g.flags.pending_loot=[{"item_id":61,"unit_id":"hunapu","route":"alm"}]
 check(not Inventory.resolve_loot(g,"store") and not Inventory.resolve_loot(g,"discard_old"),"full bag cannot force incompatible replacement")
 check(Inventory.resolve_loot(g,"discard_new") and g.find_unit("hunapu").item_id==59 and g.convoy.alm.size()==40,"full bag still permits explicitly discarding incompatible new loot")
func legacy_checks():
 var g=fresh(true);g.roster.hunapu.item_id=61
 check(g.save_game(),"legacy incompatible world fixture saves")
 var h=State.new();h.save_path=g.save_path
 check(h.load_game() and h.roster.hunapu.item_id==0 and copies(h.convoy.alm,61)==1,"old world save returns unusable weapon to own bag")
 check(h.save_game() and h.load_game() and copies(h.convoy.alm,61)==1,"old equipment reconciliation is idempotent across reload")
 g=fresh(true);g.world_node=2;check(g.start_battle(101),"legacy battle fixture deploys")
 var actor=g.find_unit("hunapu");actor.item_id=61;actor.hp=19;g.roster.hunapu.item_id=61
 for timeline in [g.battle_start_snapshot,g.battle_rewind.starts[0]]:
  timeline.roster.hunapu.item_id=61
  for unit in timeline.units:
   if unit.id=="hunapu":unit.item_id=61
 check(g.save_game(),"legacy live/retry/rewind fixture saves")
 h=State.new();h.save_path=g.save_path
 check(h.load_game() and h.find_unit("hunapu").hp==19 and h.find_unit("hunapu").item_id==0 and h.roster.hunapu.item_id==0 and copies(h.convoy.alm,61)==1,"live old battle preserves wounds and returns one actual item")
 for timeline in [h.battle_start_snapshot,h.battle_rewind.starts[0]]:
  check(timeline.roster.hunapu.item_id==0 and copies(timeline.convoy.alm,61)==1,"each historical timeline keeps its own returned item")
 check(h.save_game() and h.load_game() and copies(h.convoy.alm,61)==1,"battle reload cannot duplicate returned gear")
 g=fresh(true);g.roster.hunapu.item_id=61;g.convoy.alm.resize(40);g.convoy.alm.fill(48)
 check(g.save_game(),"full legacy bag fixture saves")
 h=State.new();h.save_path=g.save_path
 check(h.load_game() and h.convoy.alm.size()==41 and copies(h.convoy.alm,61)==1 and h.roster.hunapu.item_id==0,"automatic legacy recovery preserves equipment beyond manual capacity")
 var east=g._initial_character("eileen");east.item_id=61;east.hp=0;east.dying=true
 var raw={"mode":"world","parties":{"alm":["hunapu"],"celica":["eileen"]},"roster":{"hunapu":g.roster.hunapu.duplicate(true),"eileen":east},"convoy":{"alm":[],"celica":[]},"units":[]}
 Inventory.reconcile_checkpoint(raw)
 check(raw.convoy.alm==[61] and raw.convoy.celica==[61] and raw.roster.eileen.hp==0 and raw.roster.eileen.dying,"reconciliation respects army ownership and never revives a casualty")
 g=fresh();g.roster.hunapu.class_id=14;g.roster.hunapu.level=3;g.roster.hunapu.item_id=59
 var result=g.promote_unit("hunapu",1)
 check(result.get("valid",false) and g.roster.hunapu.item_id==0 and g.convoy.alm.has(59),"promotion returns weapon incompatible with new profession")
func descriptions():
 var g=fresh();var lance=Items.equipment_compatibility(61,g.catalog.classes);var javelin=Items.equipment_compatibility(4,g.catalog.classes)
 check(lance.contains("士兵") and lance.contains("壁垒卫士") and not javelin.contains("士兵"),"profession text follows special soldier lance restriction")
 var bow=Items.equipment_compatibility(64,g.catalog.classes)
 check(bow.contains("弓箭手") and bow.contains("狙击手") and bow.contains("弓骑士") and bow.contains("破晓勇士") and not bow.contains("战士"),"bow text lists promoted protagonist without permitting base warrior")
 check(Items.equipment_compatibility(69,g.catalog.classes).contains("引光剑使"),"sword description names current advanced heroine profession")
 check(Items.equipment_compatibility(17,g.catalog.classes).contains("仅限艾琳") and Items.equipment_compatibility(18,g.catalog.classes).contains("仅限胡纳普"),"personal equipment names the actual owner")
 check(Items.equipment_compatibility(49,g.catalog.classes)=="适配职业：全职业。","unrestricted accessory says all professions")
func reset_ui(g):
 ui.game=g;ui.view="world";ui.busy=false;ui.batch_running=false;ui.notice_time=0;ui._clear_menu()
func interface_checks():
 ui=load("res://scenes/main.tscn").instantiate();root.add_child(ui);await process_frame;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
 var g=fresh();g.convoy.alm=[61];reset_ui(g);ui._camp_action("withdraw_item:0");ui.equipment_screen.accept()
 check(not ui.equipment_screen.preview().can_equip,"incompatible bag row remains inspectable")
 ui.equipment_screen.mouse(ui.equipment_screen.button_rect(1).get_center())
 check(g.roster.hunapu.item_id==59 and g.convoy.alm==[61],"actual touch confirmation cannot bypass incompatible bag restriction")
 ui.equipment_screen.toggle_details();check(ui.equipment_screen.detail_lines(ui.equipment_screen.preview(),ui.equipment_screen.panel_rect())[0].text.begins_with("适配职业"),"equipment details begin with supported professions")
 g=fresh();add_lance(g);reset_ui(g);ui._camp_action("trade_first:otto")
 var bad=ui.menu_actions.find("camp:trade_second:hunapu");var good=ui.menu_actions.find("camp:trade_second:lance")
 check(bad>=0 and not ui._menu_item_enabled(bad) and ui._menu_item_hint(bad)=="无法穿戴" and ui._menu_item_enabled(good),"preparation selection exposes unavailable and compatible choices")
 ui.menu_selected=bad;ui._accept();check(g.roster.hunapu.item_id==59 and ui.menu_context=="camp_members","keyboard cannot confirm grey preparation partner")
 ui._mouse_accept(ui._canvas_offset()+ui._menu_row_rect(bad-ui.menu_scroll).get_center());check(g.roster.hunapu.item_id==59,"touch cannot confirm grey preparation partner")
 g=fresh();reset_ui(g)
 for id in ["fula","lena","lance","beck","hervi"]:
  g.roster[id]=g._initial_character(id);g.party.append(id)
 g.parties.alm=g.party.duplicate();ui._camp_action("trade_first:otto")
 check(ui.menu_actions.size()==7 and ui._menu_capacity()==5 and ui._menu_row_height()==32,"full roster paginates two-line disabled choices")
 ui._move_menu_selection(6)
 check(ui.menu_selected==6 and ui.menu_scroll==2,"keyboard reaches last partner on next page")
 for slot in range(5):check(ui._menu_rect().grow(-8).encloses(ui._menu_row_rect(slot)),"paged partner row stays within menu frame "+str(slot))
 g=battle();reset_ui(g);ui.view="battle";g.selected_id="otto";ui._menu_action("exchange","unit_action")
 bad=ui.menu_actions.find("exchange:hunapu");check(bad>=0 and not ui._menu_item_enabled(bad) and ui._menu_item_hint(bad)=="无法穿戴","battle exchange keeps grey partner visible")
 ui.menu_selected=bad;ui._accept();check(not g.find_unit("otto").acted and g.selected_id=="otto","grey battle partner spends no action")
 for full in [false,true]:
  g=battle();reset_ui(g);g.flags.pending_loot=[{"item_id":61,"unit_id":"hunapu","route":"alm"}]
  if full:g.convoy.alm.resize(40);g.convoy.alm.fill(48)
  ui._show_loot_menu();bad=ui.menu_actions.find("discard_old" if full else "new")
  check(bad>=0 and not ui._menu_item_enabled(bad) and ui._menu_item_hint(bad)=="无法穿戴","loot replacement is grey at bag capacity "+str(full))
  ui.menu_selected=bad;ui._loot_accept();check(ui.view=="loot" and g.flags.pending_loot.size()==1 and g.find_unit("hunapu").item_id==59,"loot click cannot replace or enter discard-old confirmation "+str(full))
 ui.audio.stop_all();ui.queue_free();await process_frame;await process_frame;await create_timer(.1).timeout
func run():
 DirAccess.make_dir_recursive_absolute(out);inventory_checks();legacy_checks();descriptions();await interface_checks()
 print("EQUIPMENT_COMPATIBILITY ",checks," checks; failures=",errors)
 var f=FileAccess.open(out+"/checks.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":errors},"  "));f.close()
 quit(0 if errors.is_empty() else 1)
