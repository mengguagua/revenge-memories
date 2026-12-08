extends SceneTree
const State=preload("res://core/game_state.gd")
var errors=[]
var checks=[]
func check(ok:bool,label:String):
 checks.append({"passed":ok,"label":label})
 if not ok:errors.append(label)
func flood(g,unit:Dictionary)->Dictionary:
 var start=Vector2i(21,22);var seen={start:0};var q=[start]
 while not q.is_empty():
  var p=q.pop_front()
  for delta in g.DIRECTIONS:
   var at=p+delta
   if not g.in_bounds(at) or seen.has(at) or g.movement_cost(unit,at)>=255:continue
   seen[at]=int(seen[p])+1;q.append(at)
 return seen
func _initialize():call_deferred("run")
func run():
 var g=State.new();g.save_path="/private/tmp/f25-redesign-geometry.json";g.slot_directory="/private/tmp/f25-redesign-geometry-slots"
 g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
 check(g.begin_chapter_two(),"chapter-two setup");g.world_node=int(g.stages[205].node);check(g.start_battle(205),"current F25 starts")
 var foot=flood(g,{"class_id":6});var horse=flood(g,{"class_id":1})
 check(g.ChapterTwo.f25_city(g),"current city objective retained")
 check(g.battle_data.enemies.size()==g.stages[205].enemies.size(),"current authored enemy formation loads")
 for cell in g.battle_data.player_positions:check(foot.has(Vector2i(cell[0],cell[1])) and horse.has(Vector2i(cell[0],cell[1])),"deployment reachable "+str(cell))
 for unit in g.battle_data.enemies:check(foot.has(g.pos(unit)),"enemy approachable "+str(unit.id))
 for y in range(8,24):
  for x in range(20,23):check(g.movement_cost({"class_id":1},Vector2i(x,y))==1,"avenue remains three clear road cells "+str(Vector2i(x,y)))
 for m in g.battle_data.art_modules:
  if m.get("logic","")!="#":continue
  for p in m.cells:
   var at=Vector2i(p[0],p[1]);check(g.movement_cost({"class_id":6},at)>=255,"visible structure blocks foot "+str(at))
 check(foot.has(Vector2i(14,4)),"ledger office south-door approach reachable")
 var visit=g.battle_data.objects.filter(func(o):return o.id=="F25_visit_0")[0]
 check(visit.label=="与账房交谈" and g.interaction_hint(Vector2i(14,4)).text=="可交谈 · 门前行动","ledger has a concrete talk action and doorstep hint")
 check(g.VisitBuildings.markers(g.battle_data,{}).size()==1 and g.VisitBuildings.markers(g.battle_data,{"F25_visit_0":true}).is_empty(),"only the available resident has a dialogue marker; completed visit removes it")
 check(g.VisitBuildings.entrances(g.battle_data).is_empty(),"custom ledger facade keeps its own complete entrance artwork")
 for p in [Vector2i(16,15),Vector2i(27,16),Vector2i(4,15),Vector2i(5,16)]:check(g.movement_cost({"class_id":6},p)>=255,"recognizable crate or well is a solid physical object "+str(p))
 for p in [Vector2i(17,15),Vector2i(28,16)]:check(g.movement_cost({"class_id":6},p)<255 and g.terrain_avoid(p)==20,"cover is adjacent to the crate and remains walkable "+str(p))
 check(foot.has(Vector2i(26,22)) and not foot.has(Vector2i(25,19)),"jail approach accessible while prisoners remain enclosed")
 var actor=g.find_unit("eileen");actor.position=[26,22];actor.acted=false;g.selected_id="eileen"
 check(g.interact("pilot_prison"),"normal door interaction opens jail")
 check(not g.find_unit("sailors1").locked and flood(g,{"class_id":6}).has(Vector2i(27,19)),"both physical doorway and witness unlock agree")
 check(g.save_game(),"current formation saves");var loaded=State.new();loaded.save_path=g.save_path;check(loaded.load_game(),"current formation reloads")
 g.find_unit("F25_boss").hp=0;check(g.check_outcome().is_empty(),"defeated Pesa still requires document box")
 actor.position=[21,8];actor.acted=false;g.selected_id="eileen";check(g.interact("myth_box"),"document box interaction works")
 if g.F25Infiltration.enabled(g):
  actor.position=[20,25];actor.acted=false;g.selected_id="eileen"
  check(g.interact("f25_departure") and g.check_outcome()=="victory","new story extraction uses connected south landing")
 else:check(g.check_outcome()=="victory","document completes city objective")
 var result={"passed":errors.is_empty(),"checks":checks.size(),"errors":errors,"items":checks,"scope":"Controlled current-engine geometry, movement, door, goal and save checks; not a player-input playthrough."}
 var f=FileAccess.open("res://reports/f25-redesign-20261130/geometry.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close();print("F25_GEOMETRY ",checks.size()," ",errors);quit(0 if errors.is_empty()else 1)
