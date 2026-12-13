extends RefCounted
## Final campaign chapter. Joint deployment never changes original party ownership.
const STAGES=[501,502,503,504,511,533,534]
const ROOMS=["H51","H52","H53","H54","H55","H56"]
const Prior=preload("res://core/chapter3_rules.gd")
const Court=preload("res://core/forecourt_gates.gd")
static func begin(g) -> bool:
 if g.chapter!=4 or not g.flags.get("chapter4_closed",false) or not g.flags.get("D42_done",false) or not g.stage_cleared(404) or not g.stage_cleared(408):return false
 g.parties[g.route]=g.party.duplicate();g.chapter=5;g.route="alm";g.party=g.parties.alm.duplicate()
 g.world_node=13;g.previous_world_node=13;g.route_positions={"alm":13,"celica":29};g.flags.chapter5_previous={"alm":13,"celica":29}
 g.flags.chapter5_started=true;g.flags.chapter5_pending=false;g.flags.chapter5_deployment={};g.flags.chapter5_ready={"alm":false,"celica":false};g.flags.erase("active_plot")
 Prior._reset(g,501);g.mode="world";g.hub_record="H51";return true
static func can_switch(g) -> bool:return g.chapter==5 and g.mode in ["world","hub"] and not g.flags.has("active_plot") and not g.flags.get("campaign_complete",false)
static func switch_route(g) -> bool:
 if not can_switch(g):return false
 g.parties[g.route]=g.party.duplicate();g.route_positions[g.route]=g.world_node;g.flags.chapter5_previous[g.route]=g.previous_world_node
 g.route="celica" if g.route=="alm" else "alm";g.party=g.parties[g.route].duplicate();g.world_node=int(g.route_positions[g.route]);g.previous_world_node=int(g.flags.chapter5_previous[g.route])
 Prior._reset(g,maxi(stage_for_node(g,g.world_node),501 if g.route=="alm" else 503));g.mode="world";g.hub_record=room_for(g);g.flags.world_previous=g.previous_world_node;return true
static func stage_for_node(g,node:int) -> int:
 if g.flags.get("chapter5_merged",false):return int({15:533,16:534}.get(node,0))
 return int(({13:501,14:502} if g.route=="alm" else {29:503,30:504,39:511}).get(node,0))
static func allowed_nodes(g) -> Array[int]:
 if g.flags.get("campaign_complete",false):return [16]
 if g.flags.get("chapter5_merged",false):
  var merged:Array[int]=[15]
  if g.flags.get("final_access",false):merged.append(16)
  return merged
 var result:Array[int]=[];result.append(13 if g.route=="alm" else 29)
 if g.route=="alm":
  if g.flags.get("M51_confirmed",false):result.append(14)
  if g.flags.get("west_palace_gate",false):result.append(15)
 else:
  if g.flags.get("east_network_ready",false) and g.flags.get("F51_handover_seen",false):result.append(30)
  if g.flags.get("east_palace_gate",false):result.append(15)
  if g.flags.get("S51_invited",false):result.append(39)
 return result
static func room_for(g) -> String:return str({13:"H51",14:"H52",29:"H53",30:"H54",39:"H56",15:"H55",16:"H55"}.get(g.world_node,"H55"))
static func selection(g,side:String) -> Array:
 if not g.flags.chapter5_deployment.has(side):g.flags.chapter5_deployment[side]=g.parties[side].filter(func(id):return g.can_deploy(g.roster[id])).slice(0,10)
 return g.flags.chapter5_deployment[side]
static func merge(g) -> bool:
 if not g.flags.get("west_palace_gate",false) or not g.flags.get("east_palace_gate",false) or not g.flags.get("H55_letters_seen",false):return false
 if int(g.route_positions.alm)!=15 or int(g.route_positions.celica)!=15:return false
 for side in ["alm","celica"]:
  var chosen=selection(g,side);var hero="hunapu" if side=="alm" else "eileen"
  if not g.flags.chapter5_ready[side] or not chosen.has(hero) or chosen.is_empty() or chosen.size()>10:return false
  if not chosen.all(func(id):return g.parties[side].has(id) and g.can_deploy(g.roster[id])):return false
 g.flags.chapter5_merged=true;g.flags.S51_closed=not g.stage_cleared(511);g.route_positions={"alm":15,"celica":15};g.flags.chapter5_previous={"alm":15,"celica":15};g.previous_world_node=15
 Prior._reset(g,533);g.hub_record="H55";g.mode="hub";return true
static func can_start(g,id:int) -> bool:
 if not allowed_nodes(g).has(g.world_node) or stage_for_node(g,g.world_node)!=id:return false
 if id in [533,534]:
  for side in ["alm","celica"]:
   if not selection(g,side).has("hunapu" if side=="alm" else "eileen"):return false
  return g.can_deploy(g.roster.hunapu) and g.can_deploy(g.roster.eileen)
 return str(g.stages.get(id,{}).get("route",""))==g.route
static func lines(g,text:String,key:String="") -> void:Prior.lines(g,text,key)
static func done(g,id:String) -> bool:return Prior.done(g,id)
static func initialize(g) -> void:
 g.flags.quest.repair_since={"repair_1":-1,"repair_2":-1};g.flags.quest.final_phase=false;g.flags.quest.summon_wave=false
 if g.stage_id==533:Court.begin(g)
static func restore_story_map(g) -> void:
 Court.restore(g)
static func gate_wait_reason(g,id:String) -> String:
 return Court.wait_reason(g,id)
static func before_lines(g) -> void:
 # 演出 M51：赫兰从内侧抬闩，只开南门。雷蒙退回北殿，东西病房仍锁着。
 # 演出 M52：从西头沿铁索带到中央和东头三道桥锁。解除时按本次交互位置松索，最后一道在神宫西门前。
 # 演出 F51／F52：水泵断续转动，两边的工匠各等在墙后。上楼后东西两道法阵都连向神宫东门，别连到水泵。
 # 实景 J53：开场看两队站位。按动外侧机关后把镜头移到对面的门。再从门内拉开中门，已开的门保持畅通。
 # 演出 J54：艾琳用 H51 回信上的方补丁认出换粮的大帆船。航道收窄时降帆，船身仍在前滑。神躯展翼，不另演一次命中。
 lines(g,str(g.battle_data.before),str(g.battle_data.code)+"-BEGIN")

static func interact(g,id:String) -> void:
 if g.stage_id==533 and Court.enabled(g):
  Court.use(g,id);return
 if id.begins_with("bridge_"):
  var i=int(id.substr(7))
  if i>1 and not done(g,"bridge_"+str(i-1)):lines(g,"守桥工：从西向东，先解除前一段桥锁。","M52-MIDDLE-ORDER" if done(g,"bridge_1") else "M52-ORDER");return
 if id=="archive_exit" and (not done(g,"old_record") or not Prior.boss_down(g)):
  lines(g,"记录官：先取回书库记录并击败守卫，再到南门交接。","S51-ORDER");return
 g.flags.quest.objects[id]=true
 if id=="port_order":
  # 演出 M51：胡纳普到北殿的案桌前，已缴械的雷蒙在三份放船的军令上签字盖印、交兵符。岗哨回信留到 H51。
  lines(g,"胡纳普：让沿岸的岗哨放船。／雷蒙：……备三份。把印拿来。","M51-PORT")
 elif id.begins_with("ward_"):
  # 演出 M51：只开当前病房。战后南门名册照 quest.evacuated 画圈，没撤出的不画圈，遇难者另记。
  var u=g.find_unit("royal_wounded"+str(int(id.substr(5))-1));u.locked=false
  lines(g,"伤兵：门开了。我们沿医舍前的路去南口，遇敌会先等候。",id+"-OPEN")
 elif id.begins_with("repair_"):
  g.flags.quest.repair_since[id]=g.turn;g.find_unit("repair_team"+str(int(id.substr(7))-1)).locked=false
  lines(g,"工匠：开工了，帮我看着门口！",id+"-WORK")
 # 演出 S51：北柜只拍取册者、姓名和离岸日期。记录官留在南门，战胜交册后才拿两封信核对。
 elif id=="old_record":lines(g,"记录官：他确实从裂缝中救过人，也试过让各地自我调节。早年的失败令他转向集中控制。／艾琳：这些救援是真的。后来被拒绝的船和被强迁的人，也是真的。","S51-TRUTH")
static func after_phase(g) -> void:
 if g.phase!="player" or g.stage_id!=503:return
 for i in range(2):
  var key="repair_"+str(i+1);var u=g.find_unit("repair_team"+str(i))
  if done(g,key) and g.turn>int(g.flags.quest.repair_since[key]) and int(u.hp)>0:
   u.locked=true;lines(g,"工匠：这边接好了！",key+"-COMPLETE")
static func check_outcome(g) -> String:
 if not g.battle_outcome.is_empty():return g.battle_outcome
 for id in ["hunapu","eileen"]:
  var u=g.find_unit(id)
  if not u.is_empty() and int(u.hp)<=0:return g._fail(str(u.name_zh)+"濒死，无法继续作战")
 var ready=true;var q:Dictionary=g.flags.quest
 if g.stage_id==501:
  var raymond=g.find_unit(str(g.battle_data.boss_id))
  if int(raymond.hp)<=0 and not raymond.get("surrendered",false):
   raymond.hp=1;raymond.dead=false;raymond.side="neutral";raymond.surrendered=true;raymond.no_counter=true
 for o in g.battle_data.objects:
  if not o.get("optional",false) and not done(g,o.id):ready=false
 if g.stage_id==533 and Court.enabled(g):ready=Court.middle_open(g)
 if g.stage_id==503:
  for i in range(2):
   if not Prior.alive(g,"repair_team"+str(i)):return g._fail("工匠倒下了，没能接好管线。")
   if not done(g,"repair_"+str(i+1)) or g.turn<=int(q.repair_since["repair_"+str(i+1)]):ready=false
 if g.stage_id==534:
  var boss=g.find_unit(g.battle_data.boss_id)
  if int(boss.hp)>0 and int(boss.hp)*2<=int(boss.max_hp) and not q.final_phase:
   q.final_phase=true;boss.strength=int(boss.strength)+3;q.summon_wave=true
   for i in range(3):
    if g.living("enemy").size()>=20:break
    var u=g.battle_data.summon_template.duplicate(true);u.id="J54_summon"+str(i)
    var p=g.ChapterTwo.free_spawn(g,u,Vector2i(16,10));if p==Vector2i(-1,-1):break
    u.position=[p.x,p.y];u.enemy_slot=g.units.filter(func(z):return z.side=="enemy").size();g.units.append(u)
   lines(g,"乌库布·卡基：你们还没有走到岸边。／战场提示：实体强化，三名援军抵达。此次仅一波，仍可用普通武器和法术攻击。","J54-PHASE")
 if ready and Prior.boss_down(g):g.battle_outcome="victory"
 return g.battle_outcome
static func on_victory(g) -> void:
 g.Accessories.record_victory(g)
 g.flags["clear_"+str(g.battle_data.code)]=true
 match g.stage_id:
  501:
   if done(g,"port_order"):g.flags.port_order_revoked=true
   g.flags.M51_survivors={}
   for i in range(2):g.flags.M51_survivors["royal_wounded"+str(i)]=Prior.alive(g,"royal_wounded"+str(i))
  502:g.flags.west_palace_gate=true
  503:g.flags.east_network_ready=true
  504:g.flags.east_palace_gate=true;g.flags.S51_invited=true
  511:g.flags.S51_records_saved=true
  533:g.flags.final_access=true
  534:g.flags.campaign_complete=true;g.flags.chapter5_complete=true
 # 演出 F51：两处都接好后才拆掉通往神宫的旧管线，水泵连续转动，水槽溢水。
 # 演出 J54：七羽日冠暗下。岛民升帆，方补丁越过神幕，船头露出鱼筐。信使离殿后切马丁出船引路。
 lines(g,str(g.battle_data.after),str(g.battle_data.code)+"-END")

static func status(g) -> Array[String]:
 var result:Array[String]=[str(g.battle_data.goal)]
 if g.stage_id==533 and Court.enabled(g):
  result.append(Court.progress(g));return result
 for o in g.battle_data.objects:result.append(str(o.label)+("：已确认" if done(g,o.id) else "：未确认"))
 if g.stage_id==501:result.append("已有%d组伤兵撤离。两组都活着到达南门，可领取护途盾。雷蒙投降后，让胡纳普到北殿的案桌前，请雷蒙下令放船。"%g.flags.quest.evacuated.size())
 if g.stage_id==503:result.append("只在工匠开工后到下回合我方行动前，敌人能伤到他们。两边可以分开动工。")
 if g.stage_id==534:result.append("普通武器与法术都能伤到乌库布·卡基。他的生命降到一半时，会召来一次援军。")
 return result
