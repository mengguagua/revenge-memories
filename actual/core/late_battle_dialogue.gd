extends RefCounted
const L=preload("res://core/late_dialogue.gd")
const Tail=preload("res://core/chapter2_tail_story.gd")
const FALLBACKS={"米蕾":"船医","莉莎":"甲板护卫","卡洛":"固定舵手","洛德":"引航者","罗恩":"舵手","希雅":"留守骑士","蕾娜":"城外军官","达恩":"居民","兰斯":"运输工","芙拉":"工匠","奥托":"村民"}

static func deployed(g,id:String)->bool:
 var unit=g.find_unit(id)
 return g.party.has(id) and g.can_deploy(unit) and not unit.get("hidden",false)

static func begin(g,code:String)->Array:
 if code in ["F23","F24","F25","F26","S22"]:return Tail.opening(g,code)
 # 演出 M31：两辆粮车已被赶出西门，两户推车的人却被关在院里。出城后让车夫在原处等他们。
 # 演出 F31：在军队扣船的码头，士兵拆舵，岛民从另一边下船。队长在北院发令，士兵领命后才赶到跳板。
 # 演出 M33：沿海石堡门外，工匠认出装量具的长箱。格曼此时守着工房，等堡主战败再看他是否缴械。
 # 演出 S32：诺娅隔着西营的栅栏认信。艾琳退回南边才开战，弟弟的下落要等东营另查。
 var rows=L.lines(code,"开场")
 # A pre-update battle (including a retry) keeps the objectives of its map.
 if code=="S41" and not g.flags.quest.get("witness_cart",false):rows=L.lines(code,"开场",2)
 if code=="J53" and not g.flags.quest.get("linked_gates",false):rows=L.lines(code,"开场",1)
 if code in ["F23","F25","F42","F51"]:rows+=L.lines(code,"开场",1)
 if code=="F21":
  if g.units.any(func(u):return g.Mechanical.is_water(u)):rows+=L.lines(code,"开场",1)
  rows+=L.lines(code,"开场",2)
 if code=="S21" and not g.speaker_alive("米蕾"):rows=L.lines(code,"开场",1)
 if code=="S22" and not g.speaker_alive("卡洛"):rows=L.lines(code,"开场",1)
 if code=="F22":
  if g.battle_data.get("arrow_platforms",[]).is_empty():
   rows=rows.filter(func(s):return not str(s).begins_with("战场提示："))
   rows.append("战场提示：登上押送舰，打开绿旗旁的总闸，护送三名俘虏到绿旗。")
   if g.battle_data.has("battlefield_tactics"):
    rows.append("战场提示：封桥射击会提前标出落点。离开标记格或推开弓手都能避开。")
  if g.battle_data.has("hook_bridge"):
   rows.append(L.lines(code,"战场提示 · 船尾钩索")[0])
  if not g.speaker_alive("卡洛"):
   for i in range(rows.size()):
    if str(rows[i]).begins_with("艾琳：") and str(rows[i]).contains("卡洛，"):rows[i]=L.lines(code,"开场",1)[0]
 if code=="M42" and not deployed(g,"lance"):
  # Omit Lance's request and the immediate answer as a pair.
  var request=rows.find_custom(func(s):return str(s).begins_with("兰斯："))
  if request>=0:rows=rows.slice(0,request)+rows.slice(request+2)
 if code=="S31" and not deployed(g,"lena"):rows=L.lines(code,"开场",1)
 if code in ["M31","M43","S41"]:
  var id={"M31":"lena","M43":"fula","S41":"otto"}[code]
  if not deployed(g,id):
   var who=str(g.characters[id].name_zh)
   for i in range(rows.size()):
    if str(rows[i]).begins_with(who+"："):rows[i]=L.lines(code,"开场",1)[0]
 var substitutes={"M32":"lance","M41":"otto","F41":"lisa","M44":"lena"}
 if substitutes.has(code) and not deployed(g,substitutes[code]):
  var speaker=str(g.characters[substitutes[code]].name_zh)
  for i in range(rows.size()):
   var name=str(rows[i]).get_slice("：",0)
   if name.get_slice("或",0)==speaker:rows[i]=FALLBACKS[speaker]+str(rows[i]).trim_prefix(name)
 return rows
static func ending(g,code:String)->Array:
 if code in ["F23","F24","F25","F26","S22"]:return Tail.ending(g,code)
 var index=0
 if code=="F23" and not g.speaker_alive("罗恩"):index=1
 if code=="F25":index=1
 if code=="S21" and g.flags.get("seen_S21_visit_0-REWARD",false):index=1
 if code=="S32" and not g.speaker_alive("诺娅"):index=1
 if code=="S41" and not g.flags.get("S41_register_saved",false):
  index=1
  if g.flags.get("S41_witness_heard",false):index=3 if g.flags.get("S41_register_burned",false) else 2
 if code=="S42" and not g.speaker_alive("赛琳"):index=1
 if code=="S22":
  index=(0 if g.speaker_alive("卡洛") else 1)+(0 if g.flags.get("old_sailor_rescued",false) else 2)
 var rows=L.lines(code,"胜利",index)
 # Armament presentation is queued by the actual reward transaction.
 if code in ["F24","F33","S42","S51"]:rows=rows.slice(0,1)
 if code=="F24" and not g.speaker_alive("希雅"):rows=L.lines(code,"胜利",1)
 if code=="M52":rows=rows.slice(0,1 if g.flags.get("east_palace_gate",false) else 2)
 if code=="M31":rows+=L.lines(code,"胜利",1)
 # 演出 F33：沿铜管切到医舍。七号挡住板车，等医者走近才让开。洛德只在回忆里被提到。
 if code=="F33":rows+=L.lines(code,"医舍")
 if code=="F42":rows+=L.lines(code,"维瑟")
 return L.narrative(rows)
static func resolve(g,original:Array,key:String)->Array:
 if g.chapter<2 or key.is_empty():return original
 if Tail.handles(g,key):return Tail.resolve(g,key)
 var code=str(g.battle_data.get("code",""));var rows=[];var found=true
 if not L.data().has(code):return original
 if code=="F44" and not g.Mechanical.is_prometheus(g.find_unit(str(g.battle_data.boss_id))):return original
 if key==code+"-BEGIN":rows=begin(g,code)
 elif key==code+"-END":rows=ending(g,code)
 # Opening pages already contain these instructions. Keep the turn-specific
 # warning and the real target cells calculated by battlefield_tactics.
 elif key in ["M42-TACTICAL-INTRO","M42_breakable_palisade-BREAKABLE-INTRO","J54-TACTICAL-INTRO"]:return []
 elif key=="M42-TACTICAL-COMMAND":rows=L.lines(code,"协同命令")
 elif key=="M52-MIDDLE-ORDER":rows=L.lines("M52","战中交互",1)
 elif key.begins_with("J54-INTENT-"):
  return L.pages(g,L.lines(code,"特殊攻击预告"))+original.slice(1)
 elif key=="F42-NOYA" and not deployed(g,"noya"):return []
 elif key=="M31-MID" and not deployed(g,"daan"):
  rows=L.lines("M31","战中交互")
  rows[0]=str(rows[0]).replace("达恩：","居民：")
 elif key=="F22-ARROW-PLATFORMS":rows=L.lines("F22","战场提示 · 固定箭台")
 elif key.ends_with("-ENEMY-ROLES") or key in ["F21-MID","D41","M42-LANCE","411-ACCESSORY-HINT","501-ACCESSORY-HINT","M52-ARMAMENT-HINT","S51-ARMAMENT-HINT"]:return []
 elif key.ends_with("-VISIT"):
  for heading in L.data().get(code,{}):
   if str(heading).begins_with("战场访问"):rows=L.lines(code,heading);break
  if rows.is_empty():return original
 elif key in ["F22-MID","F23-MID","F25-MID","S21-MID","S22-MID"]:
  var i=0
  if code=="F22" and not g.speaker_alive("洛德"):i=1
  if code in ["S21","S22"] and not g.speaker_alive("米蕾" if code=="S21" else "卡洛"):i=1
  if code=="S22" and not g.ChapterThree.alive(g,"old_sailor"):return []
  rows=L.lines(code,"战中推进",i)
  if code=="F22":rows+=L.lines(code,"囚舱开启提示")
 elif key=="F24-MID":rows=L.lines(code,"战中推进",1)
 elif key=="F26-MID":rows=L.lines(code,"战中推进",1 if g.speaker_alive("卡洛") else 2)
 elif key=="D22-FIRST":rows=L.lines("F25","D22_FIRST")
 elif key=="D22-DEFEAT":rows=L.lines("F25","胜利",0)
 elif key=="F44-SNAPSHOT":
  var list=L.lines("F44","开场",1)
  rows=list.slice(2) if g.flags.quest.get("transfer_cut_snapshot",false) else list.slice(0,2)
 elif key=="S32-BROTHER":rows=[L.lines("S32","战中交互")[0 if g.ChapterThree.alive(g,"noya_brother") else 1]]
 elif key.begins_with("old_unit:"):rows=L.lines("S31","战中交互")
 elif key.begins_with("ward_") and key.ends_with("-OPEN"):rows=L.lines("M51","战中交互")
 elif key.begins_with("repair_") and key.ends_with("-WORK"):rows=L.lines("F51","战中交互",0)
 elif key.begins_with("repair_") and key.ends_with("-COMPLETE"):rows=L.lines("F51","战中交互",1)
 elif key=="CH4-FIRE-FIRST":
  # 第一次到门前只是预警。原件还在，敌方指挥官可能已退场。
  var target=L.pages(g,L.lines(code,"战中交互",1 if code=="S41" else 4))
  for page in target:page.focus_cell=g.battle_data.burn_target.duplicate()
  return target
 elif key.ends_with("-FIRE-WARNING") and code in ["S41","F42"]:rows=L.lines(code,"战中交互",2 if code=="S41" else 5)
 else:
  var events={"F24-BEACON-WARNING":["F24",0],"F26-BOAT-HIT":["F26",0],"M31-MID":["M31",0],"M32-MID":["M32",0],"M32-RELEASE":["M32",1],"M33-SURRENDER":["M33",0],"M33-OFFER":["M33",1],"F31-MID":["F31",0],"F32-MID":["F32",0],"F33-MID":["F33",0],"F33-RECORD":["F33",1],"M42-PARLEY":["M42",0],"M42-CUT":["M42",1],"M43-CONTROL":["M43",0],"F42-ORDER":["F42",0],"F42-RECORD":["F42",1],"F42-MYTH":["F42",2],"F42-NOYA":["F42",3],"S41-TRUTH":["S41",0],"S42-TRUTH":["S42",0],"M44-MID":["M44",0],"M44-SURRENDER":["M44",1],"M41-GRAIN-STORED":["M41",0],"M41-GRAIN-SOUTH":["M41",1],"F43-LIGHTS-OUT":["F43",2],"F43-SIGNAL":["F43",0],"M51-PORT":["M51",1],"F43-SUMMON":["F43",1],"F44-TEST":["F44",1],"M52-ORDER":["M52",0],"S51-ORDER":["S51",0],"S51-TRUTH":["S51",1],"J54-PHASE":["J54",0]}
  if events.has(key):rows=L.lines(events[key][0],"战中交互",events[key][1])
  else:found=false
 if not found:return original
 return L.pages(g,rows,FALLBACKS)

static func after_action(g)->void:
 if g.stage_id==203:
  Tail.observe_reef_clasp(g);return
 if g.stage_id!=206 or g.flags.get("seen_F26-OWL-CHASE",false):return
 for u in g.units:
  if not g.Mechanical.is_owl(u) or int(u.hp)<=0 or u.get("escaped",false):continue
  for boat in g.flags.quest.get("boats",[]):
   if g.turn<=int(boat.get("delay",0)) or int(boat.hp)<=0 or boat.get("arrived",false) or int(boat.path_index)>=boat.path.size()/2:continue
   var cell=Vector2i(boat.position[0],boat.position[1])
   if maxi(absi(g.pos(u).x-cell.x),absi(g.pos(u).y-cell.y))<=3:
    # 飞枭首次逼近仍在前半程的居民船时定格。船可能已在下一步移动，不能按序号重找。
    g.queue_pages([],"F26-OWL-CHASE",boat.position)
    return
