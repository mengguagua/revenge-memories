extends SceneTree
## Headless branch checks against the runtime dialogue files. No save slots or
## historical report fixtures are opened, altered or created.
const State=preload("res://core/game_state.gd")
const Battle=preload("res://core/late_battle_dialogue.gd")
const Dialogue=preload("res://core/late_dialogue.gd")
const Third=preload("res://core/chapter3_hub.gd")
const Fourth=preload("res://core/chapter4_hub.gd")
const Fifth=preload("res://core/chapter5_hub.gd")
const Endings=preload("res://core/chapter5_endings.gd")
const Prometheus=preload("res://core/prometheus_story.gd")

class Probe extends RefCounted:
	var game
	var spoken=[]
	var callback=""
	func play_pages(rows:Array,_return_to:String,completion:String=""):
		spoken.append_array(rows)
		callback=completion
	func _notice(_message:String,_duration:float=0):pass

class Room extends RefCounted:
	var ui=Probe.new()
	var room=""

var g=State.new()
var hub=Room.new()
var count=0
var errors=[]

func _initialize():call_deferred("run")

func check(ok:bool,label:String):
	count+=1
	if not ok:
		errors.append(label)
		push_error(label)

func reset():
	g.new_game()
	g.parties.alm=["hunapu","daan","otto","fula","hervi","lena","lance","german","beck"]
	g.parties.celica=["eileen","lisa","carlo","mireille","noya","roan","shia","celine"]
	for id in g.parties.alm+g.parties.celica:g.roster[id]=g._initial_character(id)
	g.party=g.parties.alm.duplicate()
	g.flags.chapter3_recruits={"german":true,"noya":true}
	g.flags.ch2_h25_handover=true
	g.flags.celine_ready=true
	g.flags.quest={"witness_cart":true,"linked_gates":true}
	g.flags.east_recruit_ready={"lord":true}
	g.flags.chapter5_ready={"alm":false,"celica":false}
	g.route_positions={"alm":9,"celica":9}
	hub.ui.game=g

func words(rows:Array)->String:
	return "／".join(rows.map(func(p):return str(p.speaker)+"："+str(p.text)))

func visit(controller,room:String,key:String)->String:
	hub.room=room
	hub.ui.spoken.clear()
	hub.ui.callback=""
	await controller.action(hub,key)
	if hub.ui.callback.begins_with("late:"):Dialogue.finish(hub,hub.ui.callback)
	return words(hub.ui.spoken)

func deploy(id:int):
	g.stage_id=id
	g.battle_data=g.stages[id].duplicate(true)
	g.chapter=int(g.battle_data.chapter)
	g.route=str(g.battle_data.route)
	g.party=(g.parties.alm if g.route=="alm" else g.parties.celica).duplicate()
	g.units=g.battle_data.enemies.duplicate(true)+g.battle_data.npc_units.duplicate(true)
	for who in g.party:
		if g.find_unit(who).is_empty():g.units.append(g.roster[who].duplicate(true))

func page(key:String)->String:return words(Battle.resolve(g,[],key))

func ending(name:String)->String:
	for item in Endings.entries(g):
		if item.title==name:return item.text
	return ""

func battles():
	reset()
	for id in [206]+g.ChapterThree.STAGES+g.ChapterFour.STAGES+g.ChapterFive.STAGES:
		deploy(id)
		var code=str(g.battle_data.code)
		var start=page(code+"-BEGIN")
		var finish=page(code+"-END")
		check(not start.is_empty() and not finish.is_empty() and not (start+finish).contains("演出说明"),code+" resolves both scenes without directions")
	deploy(206)
	check(page("F26-BEGIN").contains("莉莎：") and not page("F26-BEGIN").contains("甲板护卫："),"F26 Lisa replies once")
	check(page("F26-MID").begins_with("卡洛："),"F26 Carlo directs the turn")
	g.find_unit("lisa").hp=0
	g.find_unit("carlo").hp=0
	check(page("F26-BEGIN").contains("甲板护卫：") and not page("F26-BEGIN").contains("莉莎："),"F26 deck guard reply")
	check(page("F26-MID").begins_with("舵手：") and page("F26-BEGIN").contains("鱼干") and page("F26-END").contains("接货"),"F26 helmsman and cargo")
	deploy(301)
	g.units=g.units.filter(func(u):return u.id not in ["daan","lena"])
	check(page("M31-BEGIN").begins_with("城外军官：") and page("M31-MID").begins_with("居民："),"M31 absent witnesses replaced")
	deploy(312)
	check(page("S32-BROTHER").contains("还活着") and page("S32-END").contains("请你把"),"S32 sister and brother alive")
	g.find_unit("noya_brother").hp=0
	check(page("S32-BROTHER").contains("已经死了") and page("S32-END").contains("请你把"),"S32 brother lost, sister alive")
	g.find_unit("noya").hp=0
	check(page("S32-END").contains("没能出来"),"S32 sister lost")
	deploy(402)
	g.find_unit("lance").hp=0
	check(not page("M42-BEGIN").contains("兰斯") and not page("M42-BEGIN").contains("去吧"),"M42 absent request removes its answer")
	check(page("M42-TACTICAL-INTRO").is_empty() and page("M42-TACTICAL-COMMAND").begins_with("铁骑统领："),"M42 no duplicate tactical intro")
	deploy(406)
	check(page("F42-NOYA").begins_with("诺娅："),"F42 recruited witness speaks")
	g.units=g.units.filter(func(u):return u.id!="noya")
	check(page("F42-NOYA").is_empty(),"F42 witness in reserve does not speak")
	deploy(408)
	g.flags.quest.transfer_cut_snapshot=false
	check(page("F44-SNAPSHOT").contains("两名援军"),"F44 east first")
	g.flags.quest.transfer_cut_snapshot=true
	check(not page("F44-SNAPSHOT").contains("两名援军") and page("F44-SNAPSHOT").contains("停了"),"F44 west first")
	deploy(502)
	check(page("M52-END").contains("切换东队"),"M52 west gate first")
	g.flags.east_palace_gate=true
	check(not page("M52-END").contains("切换东队"),"M52 both gates open")
	g.story_events.clear()
	g.flags.quest.objects={}
	g.ChapterFive.interact(g,"bridge_3")
	g.ChapterFive.interact(g,"bridge_1")
	g.ChapterFive.interact(g,"bridge_3")
	check(g.story_events.size()==2 and words(g.story_events[0].pages).contains("西边的锁") and words(g.story_events[1].pages).contains("中间的锁"),"M52 two different locks block the east end")
	deploy(534)
	var intent=Battle.resolve(g,[{"speaker":"旧","text":"旧"},{"speaker":"战场提示","text":"动态范围"}],"J54-INTENT-J54_boss-2")
	check(words(intent).contains("退下！") and words(intent).ends_with("动态范围"),"J54 preserves dynamic attack information")

func repair_choice():
	for destroy_first in [true,false]:
		reset()
		deploy(408)
		g.story_events.clear()
		g.phase="player";g.turn=3
		g.flags.quest={"objects":{"regulator_1":true,"regulator_2":true,"regulator_3":true},"repair_since":2}
		var boss=g.find_unit(g.battle_data.boss_id)
		g.find_unit("repairer0").position=[8,13]
		if destroy_first:
			boss.hp=0
			Prometheus.death(g,boss)
		var viser=g.find_unit("F44_viser")
		viser.hp=0
		Prometheus.death(g,viser)
		var capture=words(g.story_events.back().pages)
		check(capture.contains("照护者：") and not capture.contains("普罗米修斯："),"F44 transfer key after capture")
		Prometheus.interact(g,"maintenance_panel")
		Prometheus.interact(g,"maintenance_panel")
		if destroy_first:
			check(g.story_events.back().key=="F44-TOO-LATE" and g.flags.prometheus_outcome=="destroyed","F44 key cannot undo destruction")
		else:
			check(g.story_events.size()==2 and g.story_events.back().key=="F44-MAINTENANCE" and not g.flags.has("prometheus_outcome"),"F44 single maintenance request, pending until reply")
			Prometheus.accept(g)
			Prometheus.interact(g,"maintenance_panel")
			check(g.story_events.size()==2 and boss.maintenance and g.flags.prometheus_outcome=="maintenance","F44 consent persists")

func third_chapter():
	reset()
	g.chapter=3
	g.cleared_stages=[301,303,304,306]
	var reunion=await visit(Third,"H31","third_reunion")
	check(reunion.contains("米蕾：") and not reunion.contains("看看米蕾"),"H31 healthy companion answers")
	g.roster.mireille.dying=true
	reunion=await visit(Third,"H31","third_reunion")
	check(not reunion.contains("米蕾：") and reunion.contains("看看米蕾"),"H31 visit injured companion")
	g.roster.mireille.dying=false
	g.flags.D33_done=true
	g.route_positions.celica=25
	await visit(Third,"H10","third_relations")
	check(not g.flags.has("seen_R01"),"A departed party cannot have a fireside meeting")
	g.route_positions.celica=9
	g.roster.lisa.dying=true
	var fire=await visit(Third,"H10","third_relations")
	check(fire.contains("米蕾：") and g.flags.seen_R04 and g.flags.seen_R08 and not g.flags.has("seen_R07"),"Each pair requires available companions")
	g.roster.lisa.dying=false
	fire=await visit(Third,"H10","third_relations")
	check(fire.begins_with("莉莎：") and not fire.contains("米蕾：") and g.flags.seen_R07,"Only the recovered pair is new")
	var first=await visit(Third,"H33","third_records_w")
	var repeat=await visit(Third,"H33","third_records_w")
	check(first.contains("凯尔") and not repeat.contains("守约剑") and g.convoy.alm.count(18)==1,"One testimony and one sword")
	g.route="celica"
	g.party=g.parties.celica.duplicate()
	for spec in [["copy","照着描"],["original","正本"],["","船民："]]:
		g.flags.salt_papers=spec[0];g.flags.erase("F32_confirmed")
		var papers=await visit(Third,"H34","third_route_e")
		check(papers.contains(spec[1]) and papers.contains("玛尔塔") and g.flags.F32_confirmed,"H34 document "+spec[0])
	first=await visit(Third,"H35","third_records_e")
	repeat=await visit(Third,"H35","third_records_e")
	check(first.contains("四十七号") and first.contains("贝丝") and first.contains("普罗米修斯") and not repeat.contains("四十七号"),"H35 separate records and revisit")
	for spec in [["H32","third_s31",311,"明早"],["H34","third_s32",312,"来找我"]]:
		first=await visit(Third,spec[0],spec[1])
		g.cleared_stages.append(spec[2])
		repeat=await visit(Third,spec[0],spec[1])
		check(first.contains(spec[3]) and not repeat.contains(spec[3]),spec[0]+" no repeat summons")
	for spec in [["H33","third_german","german","格曼"],["H37","third_noya","noya","诺娅"],["H50","fourth_celine","celine","赛琳"]]:
		g.party.erase(spec[2]);g.parties.alm.erase(spec[2]);g.parties.celica.erase(spec[2]);g.roster.erase(spec[2])
		var dialogue=await visit(Fourth if spec[0]=="H50" else Third,spec[0],spec[1])
		check(dialogue.contains(spec[3]+"：") and hub.ui.callback=="late_invite:"+spec[2],spec[0]+" eligible local speaks after old units are cleared")
	var unknown=await visit(Third,"H37","third_brother")
	check(not unknown.contains("死") and not unknown.contains("活着"),"Unknown east-camp outcome stays unknown")
	g.flags.erase("ch2_h25_handover");g.flags.erase("F33_confirmed")
	var records=await visit(Third,"H35","third_records_e")
	check(not records.contains("贝丝") and not records.contains("她弟弟") and records.contains("这三个人都从这儿转走了"),"H35 legacy inquiry names no unseen relative")

func fourth_chapter():
	reset()
	g.chapter=4
	deploy(411)
	for facts in [[false,false,true,0],[true,false,false,1],[false,true,false,2],[false,true,true,3],[true,true,false,1]]:
		g.flags.S41_register_saved=facts[0];g.flags.S41_witness_heard=facts[1];g.flags.S41_register_burned=facts[2]
		var report=await visit(Fourth,"H49","fourth_black_report")
		var idx=int(facts[3])
		check(report=="／".join(Dialogue.lines("H49","名册",idx)),"H49 witness/record "+str(facts))
		var end_idx=1-idx if idx<2 else idx
		check(page("S41-END")==Dialogue.lines("S41","胜利",end_idx)[0],"S41 witness/record "+str(facts))
	for entry in [[411,"S41","witness_cart",2],[533,"J53","linked_gates",1]]:
		deploy(entry[0])
		g.flags.quest[entry[2]]=false
		check(Battle.begin(g,entry[1])==Dialogue.lines(entry[1],"开场",entry[3]),entry[1]+" legacy objectives")
		g.flags.quest[entry[2]]=true
		check(Battle.begin(g,entry[1])==Dialogue.lines(entry[1],"开场",0),entry[1]+" new objectives")
	reset()
	g.chapter=4
	g.cleared_stages=[402,403,406,408]
	g.roster.lena.dying=true
	var letter=await visit(Fourth,"H42","fourth_letters")
	check(g.flags.seen_R02 and g.flags.seen_R06_care and not g.flags.has("seen_R06") and not letter.contains("蕾娜："),"Letter and injured companion are separate")
	g.roster.lena.dying=false
	letter=await visit(Fourth,"H42","fourth_letters")
	check(g.flags.seen_R06 and not letter.contains("达恩：") and letter.contains("蕾娜："),"Recovered knight's talk remains available")
	await visit(Fourth,"H43","fourth_tower_shutdown")
	check(not g.flags.get("west_tower_safe",false),"No stop without the east's letter")
	await visit(Fourth,"H46","fourth_obs_report")
	await visit(Fourth,"H43","fourth_tower_shutdown")
	check(g.flags.west_tower_safe and g.HeroProfessions.advanced(g.roster.hunapu),"Tower stopped only after delivery")
	var progress=await visit(Fourth,"H43","fourth_progress")
	check(progress.contains("盐原观测台") and not g.flags.get("chapter4_final_plan_seen",false),"H43 progress is local")
	g.flags.D42_done=true
	progress=await visit(Fourth,"H43","fourth_progress")
	check(progress.begins_with("信使：") and not g.flags.get("chapter4_final_plan_seen",false),"H43 completed progress is local")
	g.flags.prometheus_outcome="maintenance"
	g.flags.erase("ch2_h25_handover")
	g.parties.celica.append("lord");g.roster.lord=g._initial_character("lord")
	var repair="／".join(Fourth.handover(g))
	check(repair.contains("洛德：缇可") and not repair.contains("贝丝"),"H48 hired repairer and legacy inquiry")
	g.roster.lord.dying=true
	check("／".join(Fourth.handover(g)).contains("工匠：缇可"),"H48 injured repairer stays behind")
	for outcome in ["maintenance","destroyed"]:
		for letter_first in [true,false]:
			reset()
			g.chapter=4;g.route="celica";g.party=g.parties.celica.duplicate()
			g.flags.west_tower_safe=true;g.flags.island_loop_safe=true;g.flags.prometheus_outcome=outcome
			g.cleared_stages=[408]
			var sequence=["fourth_d42","fourth_island_verify"]
			if not letter_first:sequence.reverse()
			var full=""
			for event in sequence:full+=await visit(Fourth,"H48",event)
			check(full.count("玛尔塔：海灯岛")==1 and not full.contains("洛德：") and full.contains("工匠：缇可"),"H48 one handover without Lord "+str(sequence))
			check(full.contains("我们把它击毁了")== (outcome=="destroyed") and full.contains("等它醒了")== (outcome=="maintenance"),"H48 one result "+outcome)
			check(g.flags.D42_done and g.convoy.celica.count(17)==1 and g.HeroProfessions.advanced(g.roster.eileen),"H48 sword and promotion once")

func final_chapter():
	reset()
	g.chapter=5
	g.route_positions={"alm":15,"celica":15}
	var order=await visit(Fifth,"H51","fifth_ward_report")
	check(order.contains("请你签字") and g.flags.port_order_revoked,"Legacy H51 order signed")
	order=await visit(Fifth,"H51","fifth_ward_report")
	check(not order.contains("签字") and order.contains("回信"),"H51 signature happens once")
	g.flags.erase("ch2_h25_handover")
	var inquiry=await visit(Fifth,"H53","fifth_repair_report")
	check(not inquiry.contains("贝丝") and not inquiry.contains("她弟弟") and not inquiry.contains("普罗米修斯"),"H53 old file without previous requests or outcome")
	var offer=await visit(Fifth,"H54","fifth_archive_invite")
	g.cleared_stages.append(511);g.Armaments.award_clear(g,511,false)
	var delivered=await visit(Fifth,"H54","fifth_archive_invite")
	check(offer.contains("请帮我带") and delivered.contains("已经交给你们") and g.convoy.celica.count(7)==1,"H54 receipt agrees with optional archive")
	g.flags.seen_R01=true;g.flags.seen_R02=true
	await visit(Fifth,"H55","fifth_relationship")
	check(g.flags.seen_R03 and ending("达恩").contains("找到店面"),"R03 unlocks the shop")
	g.roster.mireille.dying=true
	check(not ending("达恩").contains("找到店面") and not ending("米蕾").contains("找到店面"),"Either wound delays the shop")
	g.roster.beck.class_id=20;g.roster.beck.treatment_count=1
	check(ending("贝克").contains("伤好后") and ending("贝克").contains("骑马"),"Recovered special class")
	check(not ending("诺娅").contains("弟弟") and ending("诺娅").contains("船伴"),"Old journey has no inferred sibling death")
	g.flags.noya_brother_survived=false
	check(ending("诺娅").contains("遇难"),"Confirmed sibling death")
	g.flags.noya_brother_survived=true
	check(ending("诺娅").contains("活了下来"),"Confirmed sibling survival")
	g.flags.S41_witness_heard=true
	check(not ending("墓前与医舍").contains("黑钟村"),"Witness cannot stand in for the register")
	g.flags.S41_register_saved=true
	check(ending("墓前与医舍").contains("黑钟村"),"Saved register appears in final visit")
	for outcome in ["maintenance","destroyed"]:
		g.flags.prometheus_outcome=outcome
		g.flags.erase("F51_handover_seen");g.flags.erase("H55_letters_seen")
		var report=await visit(Fifth,"H53","fifth_repair_report")
		var letters=await visit(Fifth,"H55","fifth_merge")
		check(report.contains("等它醒了")== (outcome=="maintenance") and letters.contains("击毁")== (outcome=="destroyed"),"H53/H55 retain actual choice "+outcome)
		check(ending("普罗米修斯").contains("醒来")== (outcome=="maintenance"),"One matching epilogue "+outcome)

func run():
	battles()
	repair_choice()
	await third_chapter()
	await fourth_chapter()
	await final_chapter()
	print("LATE_STORY_BRANCHES ",count," checks, ",errors.size()," failures.")
	quit(0 if errors.is_empty() else 1)
