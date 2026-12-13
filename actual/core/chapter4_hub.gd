extends RefCounted
const L=preload("res://core/late_dialogue.gd")
const Rules=preload("res://core/chapter4_rules.gd")
const Prior=preload("res://core/chapter3_hub.gd")
static func pages(h,lines:Array) -> void:await Prior.pages(h,lines)

# H48 can be entered at either marker first. Only the initial visit carries
# the optional outcome. A pre-Prometheus save has no event to recount.
static func handover(g)->Array:
 if g.flags.get("island_handover_seen",false) or not g.flags.has("prometheus_outcome"):return []
 var rows=L.lines("H48","维瑟")
 var speaker="洛德" if Prior.available(g,"lord") else "工匠"
 for i in range(rows.size()):
  rows[i]=str(rows[i]).replace("洛德或固定工匠：",speaker+"：")
  if not g.flags.get("ch2_h25_handover",false):
   rows[i]=L.without_beth_request(str(rows[i]))
 return rows+L.outcome(g,"H48","维瑟",1,2)

static func action(h,key:String) -> void:
 var ui=h.ui;var g=ui.game
 # The training menu is shared with chapter three, including the callbacks
 # it generates. Forward confirmations as well as the menu-opening actions.
 if key.begins_with("promote_") or key.begins_with("third_transfer_"):
  await Prior.action(h,key);return
 match key:
  "fourth_snow_settle":
   if g.flags.get("M41_confirmed",false):
    var reply="南口那几袋麦种，我替大家收着。" if g.flags.get("west_tower_safe",false) else "那位师傅上山看井去了。"
    await L.say(h,["村民："+reply]);return
   var result_index=["south","store"].find(g.flags.get("snow_grain",""))
   var rows=L.join_groups("H41","交还种粮",[result_index if result_index>=0 else 2,3 if Prior.available(g,"otto") else 4,5])
   await L.say(h,rows,"late:M41_confirmed")

  "fourth_s41":
   if g.stage_cleared(411) or g.flags.get("S41_invited",false):
    await L.say(h,["村民：要查当年押走了谁，去黑钟村的避难院问问吧。"]);return
   await L.say(h,L.lines("H41","黑钟"),"late:S41_invited")

  "fourth_transfer_report":
   await L.say(h,L.lines("H42","投送"))

  "fourth_tower_shutdown":
   if g.flags.get("west_tower_safe",false):await L.say(h,L.lines("H43","等待",4));return
   if not g.flags.get("obs_steps_ready",false):await L.say(h,L.lines("H43","等待",0));return
   # 演出 H43：副本与雪峡村图并排。缝红线的麦种留在南口，另装一车口粮，村民递上清单。
   # 先搬人、接管线、查井水和地缝，再停塔。塔顶熄灭后保留医舍窗里的灯光。
   await L.say(h,L.join_groups("H43","等待",[1,2,3]),"late:west_tower_safe")

  "fourth_herlan":
   if g.flags.get("herlan_handover_seen",false):
    await L.say(h,["医者：赫兰大人去王都内廷了。他说要去病房认一认守过外门的骑士。"]);return
   await L.say(h,L.lines("H44","赫兰"),"late:herlan_handover_seen")

  "fourth_well_report":
   if g.flags.get("F41_confirmed",false):
    var reminder="送铜管的船已往沙城来了。" if g.stage_cleared(407) else "货箱两头都烙着水井的记号。"
    await L.say(h,["获救者："+reminder]);return
   await L.say(h,L.lines("H45","井台"),"late:F41_confirmed")

  "fourth_obs_report":
   # 演出 H46：对照同日两村的记录，原册归柜，副本连同事故记录交给信使。此处不切到停塔画面。
   if g.flags.get("obs_steps_ready",false):
    await L.say(h,["技术员：原册收在东楼。给北境日塔的那份，信使已经带走了。"]);return
   await L.say(h,L.lines("H46","将观测"),"late:obs_steps_ready")

  "fourth_marsh_report":
   if g.flags.get("F43_confirmed",false):
    await L.say(h,["船家：去沉没祭所东门，到了岔口往东北走。"]);return
   await L.say(h,L.lines("H47","沼泽"),"late:F43_confirmed")

  "fourth_s42":
   if g.stage_cleared(412):
    await L.say(h,["船家：图换过了。你看，这儿画的就是那片礁。"]);return
   if g.flags.get("S42_invited",false):
    await L.say(h,["船家：那张草图是从沼泽孤岛捎来的。航海簿还在岛上。"]);return
   await L.say(h,L.lines("H47","赛琳"),"late:S42_invited")

  "fourth_island_verify":
   # 演出 H48：玛尔塔带来沙城接人的名册。缇可点头后才换零件。先读两岸确认信时，交接镜头随补谈播放一次。
   if g.flags.get("island_handover_seen",false):await L.say(h,L.lines("H48","局部",1));return
   var rows=L.lines("H48","局部",2 if g.Armaments.claimed(g,17) else 0)
   await L.say(h,rows+handover(g),"late:island_handover_seen")

  "fourth_d42":
   if g.flags.get("D42_done",false):await L.say(h,L.lines("H48","D42",5));return
   if not g.flags.get("west_tower_safe",false):await L.say(h,L.lines("H48","D42",0));return
   if not g.flags.get("island_loop_safe",false):return
   # 演出 D42：北境日塔回信与祭所读数并排，马丁带来扣船消息，技术员画出东门的路，信使把图装进信封。
   var rows=handover(g)
   rows+=L.lines("H48","D42",1)
   var outcome=str(g.flags.get("prometheus_outcome",""))
   if outcome in ["maintenance","destroyed"]:rows.append(L.lines("H48","D42",2)[0 if outcome=="maintenance" else 1])
   rows+=L.lines("H48","D42",3)
   if not g.Armaments.claimed(g,17):rows+=L.lines("H48","D42",4)
   await L.say(h,rows,"late:island_handover_seen,D42_done")

  "fourth_ring_keeper":await g.Accessories.talk(h,55)
  "fourth_black_report":
   var report=1 if g.flags.get("S41_register_saved",false) else 0
   if report==0 and g.flags.get("S41_witness_heard",false):
    report=3 if g.flags.get("S41_register_burned",false) else 2
   await L.say(h,L.lines("H49","名册",report))

  "fourth_celine":
   await Prior.invitation(h,"H50","赛琳","celine",g.flags.get("celine_ready",false),0,1,2)

  "fourth_recruit_celine":
   if g.flags.get("celine_ready",false):g.recruit("celine");h.enter_room(h.room,true)
  "fourth_vya":
   await L.say(h,L.lines("H50","薇娅"))

  "fourth_spring":
   var left=3-int(g.flags.get("fourth_strength_uses",0));var labels=[];var actions=[]
   if left<=0:await pages(h,["旁白：祭所的三次力量泉份额已用尽。"]);return
   for id in g.party:
    if not g.is_dying(g.roster[id]):labels.append(str(g.roster[id].name_zh));actions.append("hub:fourth_strength_"+id)
   ui._open_menu("spring",labels,actions,Vector2(40,48))
  "third_training","third_promotions","third_exchange":await Prior.action(h,key)
  "third_relations","fourth_letters":await relations(h)
  "third_council","fourth_progress":
   if h.room=="H43":
    await L.say(h,L.lines("H43","核对",1 if g.flags.get("D42_done",false) else 0));return
   var missing=Rules.missing(g)
   if not missing.is_empty():
    await L.say(h,L.lines("H10","D33",3));ui._notice("；".join(missing),8);return
   await L.say(h,L.lines("H10","D33",4),"late:chapter4_final_plan_seen")

  "third_messenger":
   if not Rules.missing(g).is_empty():await action(h,"fourth_progress");return
   if not g.flags.get("chapter4_final_plan_seen",false):await action(h,"fourth_progress")
   var unfinished=[]
   if not g.stage_cleared(411):unfinished.append("黑钟村名册")
   if not g.stage_cleared(412):unfinished.append("沼泽孤岛的航图")
   if not unfinished.is_empty():ui._notice("未完成支线："+"、".join(unfinished)+"。本章收束后不可折返。",6)
   ui._open_menu("fourth_end",["继续整备","确认第四章收束"],["close","hub:fourth_finish"],Vector2(36,88))

  "fourth_finish":
   if Rules.missing(g).is_empty() and g.flags.get("chapter4_final_plan_seen",false):g.flags.chapter4_closed=true;g.flags.chapter4_complete=true;g.flags.chapter5_pending=true;g.mode="chapter_end";ui.view="chapter_end"

  _:
   if key.begins_with("fourth_strength_"):
    var id=key.substr(16)
    if g.party.has(id) and not g.is_dying(g.roster[id]) and int(g.flags.get("fourth_strength_uses",0))<3:
     g.roster[id].strength=mini(40,int(g.roster[id].strength)+1);g.flags.fourth_strength_uses=int(g.flags.get("fourth_strength_uses",0))+1
     await pages(h,["旁白："+str(g.roster[id].name_zh)+"力量提升1。祭所剩余"+str(3-int(g.flags.fourth_strength_uses))+"次。"])

static func deliver_light_sword(h) -> void:
 var g=h.ui.game
 if g.Armaments.claim(g,17,false):await h.ui.play_pages(g.Armaments.delivery_pages(17),"hub","")

static func relations(h) -> void:
 var g=h.ui.game;var rows=[];var flags=[]
 if g.route=="alm" and g.stage_cleared(402):
  if Prior.available(g,"daan") and not g.flags.get("seen_R02",false):
   if not g.parties.celica.has("mireille"):rows+=L.lines("H42","R02",5).slice(0,1)
   elif not Prior.available(g,"mireille"):rows+=L.lines("H42","R02",2).slice(0,2)
   else:rows+=L.lines("H42","R02",0).slice(0,3)
   flags.append("seen_R02")
  if g.parties.alm.has("lena") and g.parties.alm.has("lance") and not g.flags.get("seen_R06",false):
   if Prior.available(g,"lena") and Prior.available(g,"lance"):
    rows+=L.lines("H42","R02",0).slice(3);flags.append("seen_R06")
   elif not g.flags.get("seen_R06_care",false):
    if Prior.available(g,"lance"):rows+=L.lines("H42","R02",3);flags.append("seen_R06_care")
    elif Prior.available(g,"lena"):rows+=L.lines("H42","R02",4);flags.append("seen_R06_care")
 if rows.is_empty():await L.say(h,L.lines("H42","R02",1));return
 await L.say(h,rows,"late:"+",".join(flags))
