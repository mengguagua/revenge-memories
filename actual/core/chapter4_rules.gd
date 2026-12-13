extends RefCounted
## Fourth chapter: independent routes, reversible waiting points, explicit objective state.
const STAGES=[401,402,403,404,405,406,407,408,411,412]
const ROOMS=["H10","H41","H42","H43","H44","H45","H46","H47","H48","H49","H50"]
const Prometheus=preload("res://core/prometheus_story.gd")
const Witness=preload("res://core/black_bell_witness.gd")
const Prior=preload("res://core/chapter3_rules.gd")
static func begin(g) -> bool:
 if g.chapter!=3 or not g.flags.get("chapter3_complete",false) or not g.flags.get("D33_done",false):return false
 g.parties[g.route]=g.party.duplicate();g.chapter=4;g.route="alm";g.party=g.parties.alm.duplicate()
 g.world_node=9;g.previous_world_node=9;g.route_positions={"alm":9,"celica":9};g.flags.chapter4_previous={"alm":9,"celica":9}
 g.flags.chapter4_started=true;g.flags.chapter4_pending=false;g.flags.erase("active_plot")
 Prior._reset(g,401);g.mode="world";g.hub_record="H10"
 return true
static func can_switch(g) -> bool:return g.chapter==4 and g.mode in ["world","hub","chapter_end"] and not g.flags.has("active_plot")
static func switch_route(g) -> bool:
 if not can_switch(g):return false
 g.parties[g.route]=g.party.duplicate();g.route_positions[g.route]=g.world_node;g.flags.chapter4_previous[g.route]=g.previous_world_node
 g.route="celica" if g.route=="alm" else "alm";g.party=g.parties[g.route].duplicate();g.world_node=int(g.route_positions[g.route]);g.previous_world_node=int(g.flags.chapter4_previous[g.route])
 Prior._reset(g,maxi(stage_for_node(g,g.world_node),401 if g.route=="alm" else 405));g.mode="world";g.hub_record=room_for(g);g.flags.world_previous=g.previous_world_node
 return true
static func stage_for_node(g,node:int) -> int:return int(({10:401,11:402,12:403,13:404,37:411} if g.route=="alm" else {26:405,27:406,28:407,29:408,38:412}).get(node,0))
static func allowed_nodes(g) -> Array[int]:
 var result:Array[int]=[9]
 if g.route=="alm":
  result.append(10)
  if g.flags.get("M41_confirmed",false):result.append(11)
  if g.flags.get("S41_invited",false):result.append(37)
  if g.stage_cleared(402):result.append(12)
  if g.flags.get("west_tower_safe",false):result.append(13)
 else:
  result.append(26)
  if g.flags.get("F41_confirmed",false):result.append(27)
  if g.flags.get("obs_steps_ready",false):result.append(28)
  if g.flags.get("F43_confirmed",false):result.append(29)
  if g.flags.get("S42_invited",false):result.append(38)
 return result
static func room_for(g) -> String:return str({9:"H10",10:"H41",11:"H42",12:"H43",13:"H44",26:"H45",27:"H46",28:"H47",29:"H48",37:"H49",38:"H50"}.get(g.world_node,"H10"))
static func lines(g,text:String,key:String="") -> void:Prior.lines(g,text,key)
static func done(g,id:String) -> bool:return Prior.done(g,id)
static func alive(g,id:String) -> bool:return Prior.alive(g,id)
static func boss_down(g) -> bool:return Prior.boss_down(g)
static func initialize(g) -> void:
 var q:Dictionary=g.flags.quest
 q.wells={"well_n":true,"well_s":true};q.well_since={"well_n":-1,"well_s":-1};q.record_lost=false;q.burn_count=0;q.summon_wave=false;q.repair_since=-1;q.old_comrades_talked=false
 q.transfer_cut_snapshot=bool(g.flags.get("transfer_cut",false))
 if g.stage_id==408 and q.transfer_cut_snapshot:g.battle_data.reinforcements=[];g.battle_data.reinforcement_turn=0
 if g.stage_id==411:Witness.begin(g)
static func restore_story_map(g) -> void:
 Witness.restore(g)
static func witness_wait_reason(g,id:String) -> String:
 return Witness.wait_reason(g,id)
static func before_lines(g) -> void:
 # 演出 M41：村民抓住缝了三针红线的麦袋，士兵把他推下车。H41、H43 沿用同一人和袋口记号。
 # 演出 M44：赫兰出示拨粮文书，胡纳普拿出村民分粮的清单。赫兰退回门内，骑士才封路。
 # 演出 F41：士兵拿名册拦住提桶人。玛尔塔下令停止征调，传令兵带回原封未拆的信。战后只拍守住的井。
 # 演出 F44：同一条手臂先托梁等担架过去，再拦住提行李的病人。此人是祭所病人，区别于 H45 已回乡者。
 lines(g,str(g.battle_data.before),str(g.battle_data.code)+"-BEGIN")
 if g.stage_id==408:lines(g,"信使：西队已经关掉了铁骑关的投送站。" if g.flags.quest.transfer_cut_snapshot else "战场提示：第 5 回合，有两名援军从东侧平台赶来。","F44-SNAPSHOT")

static func ai_action(g,u:Dictionary) -> Dictionary:
 var escort=Prometheus.action(g,u)
 if not escort.is_empty():return escort
 if u.has("advance_after") and g.turn<int(u.advance_after):
  var guard=u.duplicate(true);guard.behavior="guard_exit";return g.CampaignTactics.action(g,guard)
 if u.get("quest_kind","")=="escort":
  return g._safe_escort_move(u,Vector2i(g.battle_data.exit[0],g.battle_data.exit[1]))
 if u.get("ch4_burner",false):
  if done(g,"observatory_record") or done(g,"black_register") or g.flags.quest.record_lost:return {}
  if g.turn<int(g.battle_data.burn_start):return {"destination":g.pos(u),"target":""}
  return g._toward(u,Vector2i(g.battle_data.burn_target[0],g.battle_data.burn_target[1]))
 if u.has("well_target"):
  for o in g.battle_data.objects:
   if o.id==u.well_target:
    var at=Vector2i(o.position[0],o.position[1]);var occupant=g.unit_at(at)
    if occupant.is_empty() or occupant.side=="enemy":return g._toward(u,at)
 if u.get("surrendered",false):return {"destination":g.pos(u),"target":""}
 return {}
static func extra_interactions(g,u:Dictionary) -> Array:
 if g.stage_id==402 and u.id=="lance" and not g.flags.quest.old_comrades_talked and alive(g,"old_comrade") and Prior._distance(g.pos(u),g.pos(g.find_unit("old_comrade")))==1:
  return [{"id":"lance_parley","kind":"parley","label":"劝旧同袍停手"}]
 return []
static func interact(g,id:String) -> void:
 if g.stage_id==411 and id==Witness.CART:
  Witness.ask(g);return
 if Prometheus.interact(g,id):return
 if id=="lance_parley":
  g.flags.quest.old_comrades_talked=true
  for u in g.living("enemy"):
   if u.get("old_comrade_group",false):u.side="neutral";u.surrendered=true;u.no_counter=true
  lines(g,"兰斯：投送过去的军队会把船上的人赶回海里。交出武器，留下来作证。／旧同袍：我们这一队停手。统领还在北营，不肯接受。","M42-PARLEY");return
 if id=="observation_device" and not done(g,"observatory_record"):
  lines(g,"技术员：先去东楼取回记录。没那本册子，我怎么核对读数？","F42-ORDER");return
 g.flags.quest.objects[id]=true
 # 演出 S42：clinic_note 对照试航日期与后补的水深。到 landing 才照礁尖改图，舵手撤下旧图，不要求赛琳生还。
 if g.stage_id==407 and id=="dry_3":
  # 演出 F43：高台亮灯、船尾闪灯回应、船头转向马丁。战后才露出水井烙印，对照两份货单的箱号和维瑟签名。
  lines(g,"缇可：船尾那盏小灯还亮着。那是给病房送零件的船。／艾琳：马丁，回他们的灯！让船靠你那一边。","F43-SIGNAL")
 if g.stage_id==407 and id in ["dry_1","dry_2"] and done(g,"dry_1") and done(g,"dry_2") and not g.flags.quest.summon_wave and not boss_down(g):
  lines(g,"守灯兵：木栈上也黑了！北台收不到灯号了！","F43-LIGHTS-OUT")
 match id:
  "south_gate":lines(g,"车夫：南口开了！各家的袋子分车装，别把留种的往王都送！","M41-GRAIN-SOUTH")
  "transfer_station":g.flags.transfer_cut=true;lines(g,"工匠：投送站关了。我这就写信告诉东岸。已经过去的士兵，还得请他们留心。","M42-CUT")
  "tower_control":lines(g,"工匠：控制室拿下来了。等东岸送来记录，咱们再看看怎么关塔。","M43-CONTROL")
  "observatory_record":lines(g,"艾琳：记录保住了。拿到中央那台仪器旁边，照着查一遍。","F42-RECORD")
  "observation_device":
   lines(g,"技术员：先修好村里的装置，接上水泵和灯。都试过了，才能关塔。／艾琳：把接不上的地方也标出来。胡纳普要照着查村里的管子。","F42-MYTH")
   if g.speaker_alive("诺娅"):lines(g,"诺娅：我曾把藏船的地方告诉他们。这次我会把完整记录交出来，也继续接受船团的追问。","F42-NOYA")
  # 配图 S41：保住名册后才并排展示押送与放回的记录。沿海石堡老工匠一家只出现在前一份。
  "black_register":lines(g,str(g.battle_data.during),"S41-TRUTH")
  "clinic_note":lines(g,"医者：薇娅当年急着证明航线，带准备不足的船队离港。后来她一趟趟接人，也没能把所有人带回来。／艾琳：把失去的人也记在航图旁。不能只留下成功的那一趟。","S42-TRUTH")
static func after_wait(g,u:Dictionary) -> void:
 var q:Dictionary=g.flags.quest
 if u.get("ch4_burner",false) and g.turn>=int(g.battle_data.burn_start) and not done(g,"observatory_record") and not done(g,"black_register"):
  q.burn_count=int(q.burn_count)+1 if u.position==g.battle_data.burn_target else 0
  if int(q.burn_count)==1:lines(g,"焚毁兵：把火把递过来！／战场提示：趁他还在门前，拦住他或抢先取回屋里的记录。","CH4-FIRE-FIRST")
  if int(q.burn_count)>=2:q.record_lost=true
static func after_phase(g) -> void:
 var q:Dictionary=g.flags.quest
 if g.stage_id==411:Witness.next_turn(g)
 if g.phase=="player" and g.battle_data.has("burn_start") and g.turn==int(g.battle_data.burn_start)-1:lines(g,"战场提示：下回合，焚毁兵会赶往南门。要是他连续两回合在那里点火，屋里的记录就会烧毁。",str(g.battle_data.code)+"-FIRE-WARNING")
 if g.stage_id==401 and done(g,"rest_station"):
  for obj in g.battle_data.objects:
   if obj.id!="rest_station":continue
   var guard=g.unit_at(Vector2i(obj.position[0],obj.position[1]))
   var guard_id=str(guard.get("id","")) if guard.get("side","")=="player" and g.party.has(guard.get("id","")) and int(guard.hp)>0 else ""
   if g.phase=="enemy":q.grain_guard=guard_id
   elif g.phase=="player" and not q.get("grain_stored",false) and not done(g,"south_gate") and not guard_id.is_empty() and guard_id==q.get("grain_guard",""):
    q.grain_stored=true
    lines(g,"村民：每家的袋口都有记号，都点齐了。我留在仓里看着。","M41-GRAIN-STORED")
 if g.stage_id==405:
  for o in g.battle_data.objects:
   var u=g.unit_at(Vector2i(o.position[0],o.position[1]))
   if not u.is_empty() and u.side=="enemy":
    if g.phase=="player":
     if int(q.well_since[o.id])>=0:q.wells[o.id]=false
     else:q.well_since[o.id]=g.turn
   else:
    q.well_since[o.id]=-1
    if not u.is_empty() and u.side=="player":q.wells[o.id]=true
 if g.stage_id==407 and g.phase=="enemy" and g.turn>=int(g.battle_data.get("signal_wave_turn",4)) and not q.summon_wave and not (done(g,"dry_1") and done(g,"dry_2")) and alive(g,str(g.battle_data.boss_id)):
  q.summon_wave=true
  for i in range(3):
   if g.living("enemy").size()>=20:break
   var u=g.battle_data.summon_template.duplicate(true);u.id="F43_summon"+str(i)
   var p=g.ChapterTwo.free_spawn(g,u,Vector2i(26,6));if p==Vector2i(-1,-1):break
   u.position=[p.x,p.y];u.enemy_slot=g.units.filter(func(z):return z.side=="enemy").size();g.units.append(u)
  lines(g,"神官：让亡潮守住古道。／战场提示：这些召唤物与神官相连；天然魔物不会随他退去。","F43-SUMMON")
static func check_outcome(g) -> String:
 if g.battle_outcome=="defeat":return g.battle_outcome
 for id in ["hunapu","eileen"]:
  var u=g.find_unit(id)
  if not u.is_empty() and int(u.hp)<=0:return g._fail(str(u.name_zh)+"濒死，无法继续作战")
 var q:Dictionary=g.flags.quest;var ready=false
 if g.stage_id==404:
  var herlan=g.find_unit(str(g.battle_data.boss_id))
  if int(herlan.hp)*2<=int(herlan.max_hp) and not q.mid_done:
   q.mid_done=true;lines(g,"赫兰：伤兵先退到医舍！后撤门留开。／胡纳普：愿意放下武器的人，不要再攻击。","M44-MID")
  if int(herlan.hp)<=0 and not herlan.get("surrendered",false):
   herlan.hp=1;herlan.dead=false;herlan.side="neutral";herlan.surrendered=true;herlan.no_counter=true
   for e in g.living("enemy"):e.side="neutral";e.surrendered=true;e.no_counter=true
   g.battle_data.reinforcements=[];q.reinforced=true
   lines(g,"赫兰：我交出指挥权。／胡纳普：先照看你带来的伤兵。投降不等于此前的责任就过去了。","M44-SURRENDER")
 match g.stage_id:
  401:ready=done(g,"rest_station") and (done(g,"south_gate") or q.get("grain_stored",false))
  407:ready=done(g,"dry_3")
  412:ready=done(g,"clinic_note") and done(g,"landing")
  402:ready=done(g,"transfer_station")
  403:ready=done(g,"outer_court") and done(g,"tower_control")
  404:ready=done(g,"gatehouse")
  405:
   if not q.wells.well_n and not q.wells.well_s:return g._fail("两口井都被敌军占了")
   ready=g.turn>=6
  406:
   if q.record_lost:return g._fail("观测记录烧毁了，无法确认怎样安全关停北境日塔")
   ready=done(g,"observatory_record") and done(g,"observation_device")
  408:
   if not alive(g,"repairer0") and not alive(g,"repairer1"):return g._fail("两名工匠都遇难了")
   ready=done(g,"regulator_1") and done(g,"regulator_2") and done(g,"regulator_3")
   if ready and int(q.repair_since)<0:q.repair_since=g.turn;lines(g,"工匠：三处都接好了。我来试试水泵和灯。／战场提示：保护工匠，直到下回合轮到我方行动。","F44-TEST")
   ready=ready and g.turn>int(q.repair_since)
   if Prometheus.applies(g):ready=Prometheus.ready(g)
  411:ready=q.record_lost or done(g,"black_register") or Witness.heard(g)
 if g.stage_id==407 and boss_down(g):
  for u in g.units:
   if u.get("summoner_id","")==g.battle_data.boss_id:u.side="evacuated";u.hidden=true
 if ready and boss_down(g):g.battle_outcome="victory"
 return g.battle_outcome
static func on_victory(g) -> void:
 g.Accessories.record_victory(g)
 g.flags["clear_"+str(g.battle_data.code)]=true
 var survivors={}
 for u in g.units:
  if u.get("neutral",false):survivors[u.id]=int(u.hp)>0
 g.flags["survivors_"+str(g.battle_data.code)]=survivors
 match g.stage_id:
  401:g.flags.snow_grain="south" if done(g,"south_gate") else "store"
  403:g.flags.m43_seized=true
  406:g.flags.observatory_captured=true
  408:g.flags.island_loop_safe=true
  411:
   g.flags.S41_register_saved=done(g,"black_register") and not g.flags.quest.record_lost
   g.flags.S41_witness_heard=Witness.heard(g)
   g.flags.S41_register_burned=g.flags.quest.record_lost
  412:g.flags.celine_ready=alive(g,"celine");g.flags.S42_settled=true
 # 配图 F42：萨弥下令时东楼的书还完好。预警看门前的焚毁兵。胜利后原册仍在东楼，维瑟只带走仪器。
 lines(g,str(g.battle_data.after),str(g.battle_data.code)+"-END")

static func status(g) -> Array[String]:
 var q:Dictionary=g.flags.quest;var result:Array[String]=[str(g.battle_data.goal)]
 if g.stage_id==411 and q.get("witness_cart",false):
  result.append_array(Witness.progress(g));return result
 if g.stage_id==401:
  if done(g,"south_gate"):result.append("南口已开，车夫可以把麦种送回各村了。")
  elif q.get("grain_stored",false):result.append("仓里的麦种已经点清，可以留在粮仓。")
  else:result.append("揭开封条后，打开南口就能把麦种运走。要把麦种留在仓里，让同一名正式队员站在粮仓插旗的那一格，守到下回合轮到我方行动。")
 if g.stage_id==407:
  if boss_down(g):result.append("神官已倒下。他召来的魔物已散去。" if q.get("summon_wave",false) else "神官已倒下，不能再召来魔物。")
  elif q.get("summon_wave",false):result.append("神官已经召来了魔物。击败他，就能让他召来的魔物散去。")
  elif done(g,"dry_1") and done(g,"dry_2"):result.append("两盏军灯都已熄灭，高台上的神官收不到信号了。")
  else:result.append("第 4 回合敌军行动前，熄灭南岸和中央的两盏军灯，就能阻止高台上的神官召来魔物。")
 if g.stage_id==412:
  if done(g,"landing"):result.append("艾琳已经核对过礁石的位置。")
  elif done(g,"clinic_note"):result.append("艾琳已拿到航海簿。让她回到西南船口的木台上，核对礁石的位置。")
  else:result.append("先让艾琳到东边诊疗屋的南门取航海簿。")
 if g.stage_id==405:
  var north="北井还在我方手里。" if q.wells.well_n else "北井已被敌军占领。"
  var south="南井还在我方手里。" if q.wells.well_s else "南井已被敌军占领。"
  result.append(north+south+"至少守住一口井，直到第 6 回合轮到我方行动。还要击败强迁队长。")
 if g.stage_id in [406,411]:
  var record="东楼的观测记录" if g.stage_id==406 else "黑钟村的名册"
  if q.record_lost:result.append(record+"已经烧毁。")
  elif done(g,"observatory_record") or done(g,"black_register"):result.append(record+"已经保住了。")
  elif not g.living("enemy").any(func(u):return u.get("ch4_burner",false)):result.append("焚毁兵已被击退。到南门取回"+record+"。")
  elif int(q.get("burn_count",0))==1:result.append("焚毁兵已经点过一次火了。赶在他再次点火前，拦住他或取回"+record+"。")
  else:result.append("焚毁兵第 %d 回合出发。要是让他连续两回合在南门点火，%s就会烧毁。"%[int(g.battle_data.burn_start),record])
 if g.stage_id==403:result.append("先夺下北境日塔。等东队从盐原观测台送来记录，西队再回控制室核对关塔的步骤，不用重打一遍。")
 if g.stage_id==408:
  if Prometheus.applies(g):
   if g.flags.get("prometheus_outcome","")=="destroyed":
    result.append("普罗米修斯已经被击毁，不能再检修了。" if Prometheus.captured(g) else "普罗米修斯已经被击毁。还要制服维瑟，拿到检修门的钥匙。")
   elif g.flags.get("prometheus_outcome","")=="maintenance":result.append("普罗米修斯已同意停机检修。")
   else:result.append("制服维瑟后，工匠会沿西边的通道赶往检修台。试验完成后，等一名工匠到台旁，再去检修台请普罗米修斯停机。也可以直接击毁它。")
   if q.transfer_cut_snapshot:result.append("铁骑关的投送站已经关闭，守军不会有援军。")
   elif not q.get("reinforced",false):result.append("开战时铁骑关的投送站还开着。第 5 回合，会有两名援军从东侧平台赶来。")
  if int(q.repair_since)<0:result.append("接好三处装置后，保护工匠到下回合轮到我方行动。至少要有一名工匠活下来。")
  elif g.turn==int(q.repair_since):result.append("三处装置都已接好。保护工匠到下回合轮到我方行动。")
  else:result.append("试验已经完成。战斗结束前，至少要有一名工匠活下来。")
 for o in g.battle_data.objects:
  if g.stage_id!=405 and not o.get("optional",false):result.append(str(o.label)+("：已完成" if done(g,str(o.id)) else "：未完成"))
 return result
static func missing(g) -> Array[String]:
 var result:Array[String]=[]
 if not g.flags.get("west_tower_safe",false):result.append("西队去北境日塔的控制室，核对记录后关塔" if g.flags.get("obs_steps_ready",false) else "东队先从盐原观测台送出记录，西队再到北境日塔的控制室关塔")
 if not g.stage_cleared(404):result.append("西队到王都城门，击败赫兰并占领门楼")
 elif not g.flags.get("herlan_handover_seen",false):result.append("西队到王都的伤兵后撤门，问赫兰伤兵去了哪里")
 if not g.flags.get("island_loop_safe",false):result.append("东队到沉没祭所，试过三处装置并击退守军")
 if not g.flags.get("D42_done",false):result.append("东队去沉没祭所的调节庭，查看两岸的回信")
 return result
static func promote_hero(g,id:String) -> Dictionary:
 var key="chapter4_promoted_"+id
 if g.flags.get(key,false):return {}
 var u:Dictionary=g.roster.get(id,{})
 var old:=u.duplicate(true)
 if g.is_dying(u) or not g.HeroProfessions.apply(u):return {}
 if id=="eileen":g.flags.eileen_local_cycle_understood=true
 g.flags[key]=true
 return old
