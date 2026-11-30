extends RefCounted
## Permanent choices are stored on formal members; transient combat fields never
## become permanent attributes. This module deliberately has no Items dependency.
const PATH="res://data/progression_traits.json"
const CHAINS={2:["2"],22:["2","22"],4:["4"],7:["4","7"],9:["9"],10:["9","10"],13:["13"],20:["13","20"],5:["5"],19:["19"],11:["11"],17:["17"]}
const TRANSIENT=["trait_action_done","trait_skill","trait_stationary","trait_moved","trait_rear_used","trait_canto_pending","trait_near_ally","trait_bow_ally","trait_isolated_target"]
static var cache:Dictionary={}
static func data()->Dictionary:
 if cache.is_empty():cache=JSON.parse_string(FileAccess.get_file_as_string(PATH))
 return cache
static func formal(u:Dictionary)->bool:
 return u.get("side","")=="player" and not u.get("temporary",false) and not u.get("neutral",false) and not u.get("event_object",false)
static func nodes(u:Dictionary)->Array:
 if not formal(u):return []
 if str(u.get("id","")) in ["hunapu","eileen"]:
  return [str(u.hero_profession)] if u.get("hero_profession","") in ["dawn_warrior","light_guide"] else []
 return CHAINS.get(int(u.get("class_id",0)),[])
static func has(u:Dictionary,key:String)->bool:
 if not formal(u):return false
 for node in nodes(u):
  if u.get("progression_traits",{}).get(node,"")==key:return true
 return false
static func missing(u:Dictionary)->Array:
 return nodes(u).filter(func(n):return not u.get("progression_traits",{}).has(n))
static func valid_choice(node:String,key:String)->bool:
 return data().has(node) and data()[node].choices.any(func(c):return c.id==key)
static func choose(u:Dictionary,node:String,key:String)->bool:
 if not formal(u) or not valid_choice(node,key) or u.get("progression_traits",{}).has(node):return false
 if not u.has("progression_traits"):u.progression_traits={}
 u.progression_traits[node]=key
 return true
static func valid_save(u:Dictionary)->bool:
 if u.has("progression_traits"):
  if not u.progression_traits is Dictionary or not formal(u):return false
  for n in u.progression_traits:
   if not n is String or not u.progression_traits[n] is String or not n in nodes(u) or not valid_choice(n,u.progression_traits[n]):return false
 for field in ["trait_action_done","trait_stationary","trait_moved","trait_rear_used"]:
  if u.has(field) and not u[field] is bool:return false
 for field in ["trait_skill","trait_canto_pending"]:
  if u.has(field) and (not (u[field] is int or u[field] is float) or float(u[field])!=floorf(float(u[field])) or int(u[field])<0 or int(u[field])>(10 if field=="trait_skill" else 3)):return false
 if int(u.get("trait_skill",0))>0 and not has(u,"practice"):return false
 if int(u.get("trait_canto_pending",0))>0 and (canto(u)<=0 or int(u.trait_canto_pending)>canto(u)):return false
 return true
static func summary(u:Dictionary)->String:
 var names=[]
 for n in nodes(u):
  for c in data()[n].choices:
   if has(u,str(c.id)):names.append(str(c.name))
 return "、".join(names)
static func clear_map(u:Dictionary):
 for field in TRANSIENT:u.erase(field)
static func dist(a:Dictionary,b:Dictionary)->int:
 var x=a.get("position",[0,0]);var y=b.get("position",[0,0])
 return absi(int(x[0])-int(y[0]))+absi(int(x[1])-int(y[1]))
static func context(g,u:Dictionary,cell:Vector2i)->Dictionary:
 var v=u.duplicate(true);v.position=[cell.x,cell.y]
 var allies=g.living("player").filter(func(o):return o.id!=u.id and formal(o))
 v.trait_near_ally=allies.any(func(o):return dist(v,o)<=2)
 v.trait_bow_ally=allies.any(func(o):return dist(v,o)==1 and int(o.get("class_id",0)) in [12,13,20])
 return v
static func physical(u:Dictionary)->int:
 return (1 if has(u,"escort") else 0)+(3 if has(u,"raider") and not u.get("trait_near_ally",true) else 0)+hold_bonus(u)
static func hold_bonus(u:Dictionary)->int:
 return 2 if has(u,"hold") and u.get("trait_stationary",false) else 0
static func resistance(u:Dictionary)->int:
 return (2 if has(u,"escort") else 0)+(3 if has(u,"holy") else 0)+(3 if has(u,"ward") and u.get("trait_stationary",false) else 0)
static func skill(u:Dictionary)->int:return int(u.get("skill",0))+int(u.get("trait_skill",0))
static func canto(u:Dictionary)->int:
 return 3 if has(u,"canto_knight") or has(u,"canto_bow") else 2 if has(u,"dawn") else 0
static func humanoid(u:Dictionary)->bool:
 if u.get("side","")=="enemy":return int(u.get("class_id",0)) not in [3,5,18,21,25,26,27,28,29]
 return true
static func damage(a:Dictionary,b:Dictionary,base:int,distance:int)->int:
 if base<=0:return base
 var value=base;var active=bool(a.get("trait_initiator",false));var first=not a.get("trait_landed",false);var weapon=int(a.get("weapon_index",0));var bow=weapon in [1,20,21,22];var magic=weapon>=23
 if has(a,"dawn") and not humanoid(b):value+=3
 if has(a,"warrior") and humanoid(b):value+=2
 if first:
  if active:
   if has(a,"breach") and int(a.get("class_id",0)) in [2,22] and not bow and not magic:value+=3
   if has(a,"pursue") and b.get("trait_initial_half",false):value+=3
   if has(a,"duel") and b.get("trait_isolated_target",false):value+=2
   if has(a,"sword") and not bow and not magic:value+=3
  elif has(a,"riposte") and distance==1:value+=3
 if b.get("trait_initiator",false) and has(b,"swordguard") and not int(b.get("weapon_index",0)) in [1,20,21,22] and int(b.get("weapon_index",0))<23:value-=3
 if not b.get("trait_initiator",true) and has(b,"rear") and not b.get("trait_rear_used",false):value-=3
 return clampi(value,1,120)
static func end_action(u:Dictionary):
 if not formal(u) or u.get("trait_action_done",false):return
 u.trait_action_done=true
 u.trait_stationary=not u.get("trait_moved",false)
 if has(u,"selfcare") and u.trait_stationary and int(u.get("hp",0))>0:u.hp=mini(int(u.max_hp),int(u.hp)+3)
static func support_bonus(c:Dictionary,t:Dictionary,single:bool)->int:
 var bonus=4 if has(t,"holy") else 0
 if single:
  if has(c,"aid"):bonus+=4
  if has(c,"rescue") and int(t.hp)*2<=int(t.max_hp):bonus+=5
 return bonus
