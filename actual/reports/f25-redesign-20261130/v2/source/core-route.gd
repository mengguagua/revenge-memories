extends SceneTree
const State=preload("res://core/game_state.gd")
const OLD="res://reports/full-assessment-20261025/campaign-final-r4/ch2/chain-F25-entry.json"
const WITHDRAWAL=[[18,9],[15,10],[15,14],[15,18],[16,21],[19,22],[20,25]]
const ROUTES={
 "eileen":[[15,20],[15,16],[15,12],[17,10],[19,10],[20,7]],
 "shia":[[15,18],[15,11],[17,7],[22,5]],
 "carlo":[[16,20],[19,19],[19,14],[19,9],[21,6]],
 "roan":[[18,21],[19,20],[19,16],[19,12],[19,8],[20,6]],
 "mireille":[[17,21],[15,19],[15,17],[15,15]],
}
func _initialize() -> void:
 call_deferred("run")
func strike(g:State,actor:Dictionary,target:String,spell:int=-1) -> bool:
 if spell>=0:actor.weapon_index=spell
 else:actor.erase("weapon_index")
 var exchange=g.plan_combat(actor.id,target)
 if exchange.is_empty():return false
 for hit in exchange.events:g.commit_strike(hit)
 g.finish_exchange(exchange)
 g.story_events.clear()
 return true
func walk(g:State,actor:Dictionary,cell:Vector2i) -> bool:
 if not g.select_unit(actor.id) or not g.move_selected(cell):return false
 return true
func enemy_turn(g:State) -> void:
 g.next_phase()
 for guard in g.living("enemy"):
  if int(guard.hp)<=0 or not g.battle_outcome.is_empty():continue
  var action=g.ai_action(guard)
  var path=g.path_to(guard,action.destination)
  if not path.is_empty():
   guard.position=[path[-1].x,path[-1].y]
   g.observe_f25_path(guard,path,false)
  if str(action.target).is_empty() or not strike(g,guard,str(action.target),int(action.get("spell_id",-1))):g.mark_wait(guard.id)
 g.next_phase()
 g.story_events.clear()
func advance(g:State,actor:Dictionary,goal:Vector2i)->Vector2i:
 var aim=g._toward(actor,goal)
 return aim.destination
func run() -> void:
 var g=State.new()
 g.save_path=OLD
 if not g.load_game():quit(1);return
 g.save_path="/private/tmp/f25-v2-core-route-working.json"
 if not g.retry_battle():quit(2);return
 var hero=g.find_unit("eileen")
 for turn in range(1,7):
  print("watch ",turn," ",g.living("enemy").map(func(u):return [u.id,u.position,u.f25_facing]))
  for id in ROUTES:
   if turn>ROUTES[id].size():continue
   var raw=ROUTES[id][turn-1]
   var actor=g.find_unit(id)
   var defense_check=g.path_to(actor,Vector2i(raw[0],raw[1]))
   var exposed=defense_check.filter(func(p):return g.F25Infiltration.visibility(g).has(p))
   if not exposed.is_empty():print("route through vision ",id, " ", defense_check, " sees ",exposed)
   if not walk(g,actor,Vector2i(raw[0],raw[1])):
    print("BLOCK ",turn," ",id," ",actor.position," -> ",raw);quit(3);return
   if turn==6 and id=="eileen":
    if not g.interact("myth_box"):quit(4);return
   else:g.mark_wait(actor.id)
   if g.F25Infiltration.alerted(g): print("caught", id," ",actor.position," round ",turn)
  if g.F25Infiltration.alerted(g):
   print("EXPOSED ",turn);quit(5);return
  enemy_turn(g)
 print("F25_AMBUSH approach success ",g.turn)
 var boss=g.find_unit(g.battle_data.boss_id)
 for turn in range(7,23):
  if g.turn!=turn:quit(6);return
  for id in ["roan","shia","carlo","mireille","eileen","lord"]:
   var a=g.find_unit(id)
   if a.is_empty() or int(a.hp)<=0 or a.acted:continue
   if int(boss.hp)>0:
    if strike(g,a,boss.id):continue
    if id=="eileen" and g.F25Infiltration.alerted(g):
     var place=Vector2i(21,6)
     if not g.can_stop(a,place):place=Vector2i(20,6)
     if walk(g,a,place):
      if strike(g,a,boss.id,25):continue
    g.mark_wait(id)
   else:
    var goal=Vector2i(20,25) if id=="eileen" else Vector2i(21,21)
    if id=="mireille" and int(hero.hp)<int(hero.max_hp)-3:
     for spell in g.Items.spells(a):
      if not g.Items.is_support(spell) or not g.support_targets(a,spell).has(hero):continue
      if not g.use_support(a.id,spell,hero.id).is_empty():break
     if a.acted:continue
    var route_point=WITHDRAWAL[mini(turn-7,WITHDRAWAL.size()-1)]
    var implied_goal=Vector2i(route_point[0],route_point[1]) if id=="eileen" else goal
    var new_position=advance(g,a,implied_goal)
    if walk(g,a,new_position) and id=="eileen" and g.pos(a)==goal and g.interact("f25_departure"):
     print("F25_AMBUSH_PASS turn=",g.turn," survivors=",g.living("enemy").size()," hero_hp=",hero.hp);quit(0);return
    g.mark_wait(id)
  print("F25_AMBUSH turn=",g.turn," boss=",boss.hp," hero=",hero.hp," at=",hero.position," active_enemies=",g.living("enemy").size())
  enemy_turn(g)
  if not g.battle_outcome.is_empty():
   print("F25_AMBUSH_FAILED ",g.battle_outcome," hero=",hero.hp);quit(7);return
 quit(8)
