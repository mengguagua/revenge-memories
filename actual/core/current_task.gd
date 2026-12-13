extends RefCounted
# Destinations and motives are authored independently of battle titles.
static func route_task(stage_id:int)->String:
	var tasks=JSON.parse_string(FileAccess.get_file_as_string("res://data/current_tasks_20261103.json"))
	return str(tasks.get(str(stage_id),""))

static func entry(g)->Dictionary:
	var title="当前任务";var text="";var f=g.flags
	if f.get("campaign_complete",false):return {"title":"旅程已完成","text":"最后的战斗已经结束。可以回顾队伍与旅程记录。"}
	if g.chapter==1:
		if not f.get("prologue_done",false):text="走向海峡城广场的传光台，与艾琳或赫兰交谈。"
		elif not f.get("village_ready",false):text="回雪原村，到凯尔墓前与达恩交谈，再从村南出发。"
		elif not g.stage_cleared(101):text="沿村外林路前进，击退追兵，护送流民离开。"
		elif not g.stage_cleared(102):text="前往丘堡粮站，夺回被扣下的粮食。林路营地还可打听矿道和诊所的求助。"
		elif not f.get("grain_shared",false):text="回到丘堡粮站，调查粮车，把粮食送回雪原村。分粮后再向东去押送所。"
		elif not g.stage_cleared(103):text="向东前往南岗押送所，救出被扣押的劳工，寻找凯尔的军令。"
		elif not f.get("orders_collected",false):text="进入南岗押送所的战后据点，调查军令箱，取走押送名单和凯尔的军令。"
		elif not f.get("cooperation_done",false):text="从押送所东侧入口进入旧塔教堂，与赫兰确认合作。兰斯会带领队伍继续前进。"
		elif not g.stage_cleared(104):text="离开教堂，沿新开放的道路前往旧塔外营，拿下两处哨卡。祭台可查看同伴的职业进阶条件。"
		elif not g.stage_cleared(105):text="前往海峡城内的旧塔堡，救出劳工，截断科兰的退路。"
		elif not f.get("workers_treated",false):text="进入旧塔内院，先与女医者交谈，安置获救的劳工。"
		elif not f.get("chapter1_complete",false):text="在旧塔内院与赫兰确认日返仪式。仪式会收束本章未完成的支线，可先完成矿道和送药求助。"
		else:text="第一章已经结束。返回当前地点，继续章节交接。"
	else:
		var route_ids={2:[201,202,203,204,205,206],3:[301,302,303] if g.route=="alm" else [304,305,306],4:[401,402,403,404] if g.route=="alm" else [405,406,407,408],5:[533,534] if f.get("chapter5_merged",false) else [501,502] if g.route=="alm" else [503,504]}
		var followups={
			201:["F21_confirmed","回船团停泊栈桥，跟马丁确认押送舰的航路。"],
			202:["F22_confirmed","去救护栈桥安置伤者，向母亲船上的舵手问清当年的事。"],
			203:["F23_confirmed","回到礁岛渔村，向长者打听经海灯岛去军港的航路。"],
			204:["islanders_settled","回到海灯岛灯屋，向守灯骑士打听潮狩军港的上岸路线。"],
			205:["east_departure_confirmed","回潮狩军港的神教仓院取回母亲的航图，再跟马丁确认离港。"],
			206:["chapter2_complete","海峡城的拖船就要收缆了。去广场入口找教团守卫，请赫兰准许船团过夜。"],
			302:["M32_confirmed","回军需大道的转运站，把量尺还给工匠，请他认一认回执上的印。"],
			303:["M33_confirmed","去沿海石堡的工房核对账册，问问工匠当年谁把人押走了。"],
			305:["F32_confirmed","回盐路的船民井台，请盐商辨认收货人的印，打听研究院后门的位置。"],
			306:["F33_confirmed","回研究院的记录庭。核对仪表读数，查查铁扣和海灯岛的三个名字。"],
			401:["M41_confirmed","回雪峡村南口的粮仓，把麦种还给各家，找人上山查井和田。"],
			403:["west_tower_safe","去北境日塔的控制室，和工匠对照东岸送来的记录，再安排停塔。"],
			404:["herlan_handover_seen","去王都的伤兵后撤门，跟赫兰核对守门骑士的去向。"],
			405:["F41_confirmed","回沙城的井台，查看萨弥留下的军令。"],
			406:["obs_steps_ready","去盐原观测台东楼，把当年改动装置的记录连同事故经过抄给西队。"],
			407:["F43_confirmed","回亡潮沼泽的船口，向船家打听去沉没祭所东门的路。"],
			408:["D42_done","回沉没祭所的调节庭，核对北境日塔的来信和祭所的读数。"],
			501:["M51_confirmed","回王都内廷的伤兵照护处，查看三处岗哨的回信。"],
			503:["F51_handover_seen","去沉没祭所底层的修复间，查看水泵，问技术员从哪儿上日宫下层。"],
		}
		for id in route_ids.get(g.chapter,[]):
			if not g.stage_cleared(id):
				text=route_task(id);break
			if followups.has(id) and not f.get(followups[id][0],false):text=followups[id][1];break
			if id==204 and g.ChapterTwoStory.h25_handover_pending(g):text="从航灯院南侧栈桥离开，准备前往潮狩军港。";break
		if g.chapter==2 and not f.get("east_departure_ready",false):
			text="母亲薇娅出海后失踪。卡洛刚回到风灯岛，说有那条船的消息。去船坞见他。"
			if f.get("east_martin_pending",false):text="到南边跳板旁和马丁谈谈，准备出海。"
		if text.is_empty():text="本队当前路段已完成。前往两队会合地点，与同伴核对带回的消息；另一队尚未完成时，可在菜单切换队伍。"
	if g.chapter==2 and f.get("chapter2_complete",false):text="返回海峡城，继续与胡纳普会合后的故事。"
	if g.chapter==3:
		if not f.get("D31_done",false):text="到海峡城广场的传光台前找赫兰，听艾琳把话说完。"
		elif g.stage_cleared(301) and not g.stage_cleared(304):
			text="在菜单切换到东队，去海峡城码头找马丁。" if g.route=="alm" else route_task(304)
		elif g.stage_cleared(304) and not f.get("D32_done",false):text="到海峡城西门外的旧街见面，商量怎样查清日光的去向。"
		elif f.get("D33_done",false):text="在会合营站找信使，确认两队出发前还有哪些事要办。"
		elif f.get("M33_confirmed",false) and f.get("F33_confirmed",false):text="两队都到会合营站后，把沿海石堡的账和研究院的读数摆在一起核对。"
		elif f.get("M33_confirmed" if g.route=="alm" else "F33_confirmed",false):text="这一路已经查完。在菜单切换队伍，等另一队也查完再到会合营站碰头。"
	if g.chapter==4:
		if g.route=="alm" and g.stage_cleared(403) and not f.get("west_tower_safe",false) and not f.get("obs_steps_ready",false):
			text="北境日塔已守住。切换到东队，把盐原观测台的记录送出后，再回控制室。"
		elif g.route=="celica" and g.stage_cleared(408) and not f.get("west_tower_safe",false):
			text="沉没祭所的试验已经完成。切换到西队，在北境日塔的控制室确认停塔。"
		elif f.get("herlan_handover_seen",false) and f.get("D42_done",false):text="回会合营站找信使，听两队去神宫的安排。"
		elif g.route=="alm" and f.get("herlan_handover_seen",false):text="切换到东队，办完沉没祭所的事，去调节庭看回信。"
		elif g.route=="celica" and f.get("D42_done",false):text="切换到西队，去王都城门见赫兰。"
	if g.chapter==5 and not f.get("chapter5_merged",false):
		if (g.route=="alm" and g.stage_cleared(502)) or (g.route=="celica" and g.stage_cleared(504)):
			text="前往神宫前庭，两队分别确认出阵名单，交换回信后一起出发。"
	return {"title":title,"text":text,"chapter":g.chapter,"route":g.route}
