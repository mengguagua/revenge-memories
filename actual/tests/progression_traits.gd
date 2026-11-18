extends SceneTree
const State=preload("res://core/game_state.gd")
const T=preload("res://core/progression_traits.gd")
const Review=preload("res://core/promotion_review.gd")
var checks=[]
var errors=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 checks.append(label)
 if not ok:errors.append(label);push_error(label)
func fresh():
 var g=State.new();g.new_game();g.save_path="/private/tmp/progression-qa/rules.json";g.slot_directory="/private/tmp/progression-qa/slots";return g
func unit(g,id,cid,node,key):
 var u=g._initial_character(id);u.class_id=cid;u.item_id=0;u.progression_traits={};u.position=[6,13];T.choose(u,str(node),key);return u
func fixture():
 var g=fresh();g.world_node=2;g.start_battle(101);g.story_events.clear();return g
func run():
 DirAccess.make_dir_recursive_absolute("/private/tmp/progression-qa")
 var g=fresh()
 check(T.data().size()==14,"14 advancement nodes")
 for node in T.data():
  check(T.data()[node].choices.size()==2,"two options: "+node)
  for c in T.data()[node].choices:check(T.valid_choice(node,c.id),"defined choice: "+str(c.name))
 var u=unit(g,"otto",6,2,"hold");u.progression_traits={};u.level=7;g.roster.otto=u;g.mode="hub"
 var preview=Review.preview(g,"otto",2);check(preview.valid,"eligible promotion preview")
 check(not Review.commit(g,preview).valid and g.roster.otto.class_id==6,"cannot promote without choosing")
 check(Review.commit(g,preview,"hold").valid,"promotion and permanent choice commit together")
 check(T.has(g.roster.otto,"hold") and not T.choose(g.roster.otto,"2","guard"),"permanent choice cannot be overwritten")
 check(g.load_game() and T.has(g.roster.otto,"hold"),"choice survives save/load")
 var bad=g.roster.otto.duplicate(true);bad.progression_traits["2"]="invalid";check(not T.valid_save(bad),"invalid saved trait rejected")
 var phantom=g.roster.otto.duplicate(true);phantom.temporary=true;check(not T.has(phantom,"hold"),"phantoms never inherit member traits")
 var sword=unit(g,"carlo",10,10,"focus");sword.level=20
 check(g.Progression.promotion_options(sword).is_empty() and Review.choices(sword).is_empty(),"swordmaster has no return-to-villager route")
 check(not g.Progression.promote(sword,14).valid,"direct return-to-villager request rejected")
 var lord=g._initial_character("lord");check(T.missing(lord)==["2"],"prepromoted Lord receives first tier choice")
 check(T.missing(g._initial_character("celine"))==["17"],"prepromoted Celine receives choice")
 check(T.missing(g._initial_character("eileen")).is_empty(),"Eileen gets no ordinary priestess trait")
 var eileen=g._initial_character("eileen");g.HeroProfessions.apply(eileen);T.choose(eileen,"light_guide","light")
 for spell in g.Items.spells(eileen):
  check(g.Items.cost_for(eileen,spell)==maxi(0,g.Items.cost(spell)-(1 if not g.Items.is_support(spell) and g.Items.cost(spell)>0 else 0)-1),"condensed light cost: "+str(spell))
 check(g.Items.cost_for(eileen,23)==0,"fireball is free")
 eileen.hp=1;eileen.weapon_index=23;check(g.Rules.can_attack(eileen,1),"free fireball remains usable at 1 HP")
 eileen.magic_flags=int(eileen.magic_flags)|128
 var support=g.Items.support_effect(eileen,dict_target(),40);check(support.valid and support.hp_cost==0,"learned recovery can be free")
 var knight=unit(g,"lance",4,4,"escort");check(g.Items.physical_defence_bonus(knight)==1 and g.Items.magic_defence(knight)==int(knight.resistance)+2,"escort adds exact constant defenses")
 var falcon=unit(g,"shia",5,5,"raider");falcon.trait_near_ally=false
 check(T.physical(falcon)==3 and g.EquipmentComparison.stats(falcon).power==int(falcon.strength)+1,"isolated raider bonuses")
 falcon.trait_near_ally=true;check(T.physical(falcon)==0 and g.Rules.attack_strength(falcon)==int(falcon.strength),"raider switches off near allies")
 var holy=unit(g,"shia",5,5,"holy");check(T.resistance(holy)==3 and T.support_bonus({},holy,false)==4,"holy resistance and healing")
 var healer=unit(g,"mireille",17,17,"selfcare");healer.hp=5;T.end_action(healer);check(healer.hp==8,"stationary selfcare heals 3")
 T.end_action(healer);check(healer.hp==8,"selfcare cannot trigger twice per action")
 T.clear_map(healer);healer.trait_moved=true;T.end_action(healer);check(healer.hp==8,"moving prevents selfcare")
 var aid=unit(g,"hervi",19,19,"aid");check(T.support_bonus(aid,dict_target(),true)==4,"single-target aid bonus")
 var rescue=unit(g,"mireille",17,17,"rescue");check(T.support_bonus(rescue,dict_target(),true)==5,"emergency healing threshold")
 g=fixture();var a=g.find_unit("daan");var b=g.living("player").filter(func(o):return o.id!=a.id and T.formal(o))[0]
 a.class_id=13;a.item_id=0;a.progression_traits={"13":"crossfire"};a.position=[6,13];b.class_id=12;b.position=[7,13]
 check(g.Rules.attack_range(g.combatant_at(a,g.pos(a))).y==4,"adjacent archer increases range exactly one")
 b.position=[8,13];check(g.Rules.attack_range(g.combatant_at(a,g.pos(a))).y==3,"range updates immediately when ally leaves")
 b.position=[7,13];b.temporary=true;check(g.Rules.attack_range(g.combatant_at(a,g.pos(a))).y==3,"phantom archer grants no adjacency range")
 # Actual planner / commit / persistence / rewind with temporary technique.
 g=fixture();a=g.find_unit("daan");var enemy=g.living("enemy")[0]
 a.class_id=9;a.progression_traits={"9":"practice"};a.skill=1;a.strength=10;a.speed=40;a.item_id=59;a.position=[6,13]
 enemy.position=[7,13];enemy.hp=200;enemy.max_hp=200;enemy.speed=0;enemy.defence=30;enemy.strength=1
 var exchange={}
 for seed in range(256):
  g.rng_state=seed;exchange=g.plan_combat(a.id,enemy.id)
  if exchange.get("events",[]).filter(func(e):return e.attacker==a.id and e.hit).size()==2:break
 check(int(a.get("trait_skill",0))==0,"planning does not mutate skill stacks")
 var hits=0
 for e in exchange.events:
  if e.attacker==a.id and e.hit:hits+=1
  g.commit_strike(e)
 check(hits==2 and a.get("trait_skill",0)==2 and a.skill==1,"two genuine hits stack technique without changing permanent skill")
 for i in range(12):
  var e=exchange.events.filter(func(v):return v.attacker==a.id)[0].duplicate(true);e.trait_skill_after=mini(10,int(a.get("trait_skill",0))+1);g.commit_strike(e)
 check(a.trait_skill==10,"technique stack cap is ten")
 check(g.save_game(),"battle with stacks saves")
 var loaded=fresh();loaded.save_path=g.save_path
 check(loaded.load_game() and loaded.find_unit(a.id).trait_skill==10,"in-map stacks survive reload")
 T.clear_map(a);check(not a.has("trait_skill") and a.skill==1,"map end clears stacks without reducing permanent skill")
 # Canto uses a fresh independent budget, original terrain cost and no second attack.
 g=fixture();a=g.find_unit("hunapu");g.HeroProfessions.apply(a);T.choose(a,"dawn_warrior","dawn");a.acted=true;a.trait_canto_pending=2;g.selected_id=a.id
 check(g.canto_actor().id==a.id and g.Items.movement(a)==2,"dawn canto grants a separate two-point budget")
 check(not g.select_unit(a.id),"canto never grants an extra action")
 check(not g.finish_canto(Vector2i(-1,-1)),"canto rejects illegal destinations")
 check(g.save_game(),"pending canto saves")
 loaded=fresh();loaded.save_path=g.save_path;check(loaded.load_game() and loaded.canto_actor().id==a.id,"pending canto resumes after load")
 check(g.finish_canto(g.pos(a)) and g.canto_actor().is_empty() and a.acted,"canto may end in place and remains spent")
 check(not g.finish_canto(g.pos(a)),"canto cannot be repeated")
 var atk=unit(g,"hunapu",21,"dawn_warrior","dawn");atk.hero_profession="dawn_warrior";atk.progression_traits={"dawn_warrior":"dawn"}
 check(T.damage(atk,{"side":"enemy","class_id":26},10,1)==13,"dawn adds damage to mechanical nonhumans")
 check(T.damage(atk,{"side":"enemy","class_id":6},10,1)==10,"dawn does not add damage against humans")
 check(T.canto(unit(g,"lance",4,4,"canto_knight"))==3 and T.canto(unit(g,"daan",20,20,"canto_bow"))==3,"both cavalry canto options grant three")

 # Follow-up critical chance gains exactly five points, never on the opener.
 g=fixture();a=g.find_unit("daan");enemy=g.living("enemy")[0]
 a.class_id=10;a.progression_traits={"10":"focus"};a.speed=40;a.skill=20;a.item_id=59;a.position=[6,13]
 enemy.position=[7,13];enemy.hp=200;enemy.max_hp=200;enemy.speed=0;enemy.defence=30
 exchange=g.plan_combat(a.id,enemy.id)
 var strikes=exchange.events.filter(func(e):return e.attacker==a.id)
 check(strikes.size()==2 and int(strikes[1].critical_chance)==int(strikes[0].critical_chance)+5,"focus adds five points only to existing follow-up")
 a.speed=0;enemy.speed=0
 check(g.plan_combat(a.id,enemy.id).events.filter(func(e):return e.attacker==a.id).size()==1,"focus cannot create a follow-up")
 # Skill stacks and canto are genuine rewind state, not a permanent modifier.
 g=fixture();a=g.find_unit("daan");a.class_id=9;a.progression_traits={"9":"practice"};g.Rewind.reset(g)
 a.trait_skill=7;g.next_phase();g.next_phase()
 check(g.Rewind.commit(g) and int(g.find_unit("daan").get("trait_skill",0))==0,"rewind restores earlier skill stacks")
 # Shared cover keeps the protected half while reducing the guard's part.
 g=fixture();a=g.find_unit("otto");b=g.find_unit("daan");a.class_id=2;a.progression_traits={"2":"guard"};a.position=[6,13];b.position=[7,13];b.acted=true;g.selected_id=a.id
 check(g.begin_cover(b.id),"guard trait uses ordinary cover action")
 var split=g.Cover.split(g,b,9,{})
 check(split.damage==2 and split.remaining_damage==4,"guard reduces its five-point share by three without returning damage")
 # Stationary defenses expire at next allied phase.
 g=fixture();a=g.find_unit("otto");a.class_id=22;a.progression_traits={"2":"hold","22":"ward"};g.mark_wait(a.id)
 check(T.physical(a)==2 and T.resistance(a)==3,"stationary traits activate on action completion")
 g.next_phase();check(T.physical(a)==2 and T.resistance(a)==3,"stationary defenses remain through enemy phase")
 g.next_phase();check(T.physical(a)==0 and T.resistance(a)==0,"stationary defenses expire at next allied phase")
 # A failed write rolls back both the member and any reconciled inventory.
 var fail=FailingSave.new();fail.new_game();fail.roster.otto.level=7
 var original=fail.roster.otto.duplicate(true);var bag=fail.convoy.duplicate(true)
 check(not Review.commit(fail,Review.preview(fail,"otto",2),"guard").valid and fail.roster.otto==original and fail.convoy==bag,"save failure rolls back promotion, trait and inventory")
 var report={"passed":errors.is_empty(),"checks":checks,"errors":errors,"count":checks.size()}
 var f=FileAccess.open("res://reports/progression-traits-20261114/rules-checks.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("PROGRESSION_TRAITS ",checks.size()," checks; errors ",errors);quit(0 if errors.is_empty() else 1)
func dict_target():return {"id":"test","side":"player","hp":3,"max_hp":40,"class_id":6,"progression_traits":{}}

class FailingSave extends State:
 func save_game()->bool:return false
