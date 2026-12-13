extends RefCounted
const L=preload("res://core/late_dialogue.gd")
## Third-chapter conversations share the existing room/input and plot controllers.
static func pages(h,lines: Array,callback: String="") -> void:
	var list=[]
	for line in lines:
		var parts=str(line).split("：",true,1);list.append({"speaker":parts[0],"text":parts[1]})
	await h.ui.play_pages(list,"hub",callback)

# The battlefield may have been cleared or replaced by the other route. Use
# recruitment and injury records for people physically present in a hub.
static func available(g,id:String)->bool:
	return (g.parties.alm.has(id) or g.parties.celica.has(id)) and g.can_deploy(g.roster.get(id,{}))

static func invitation(h,area:String,title:String,id:String,ready:bool,unavailable:int,offer:int,joined:int)->void:
	var g=h.ui.game
	var name=str(g.characters[id].name_zh)
	if g.party.has(id):
		if available(g,id):await L.say(h,L.lines(area,title,joined))
		else:await L.say(h,["医者："+name+"还在养伤，等好些了再来吧。"])
	elif ready and not g.roster.get(id,{}).get("dead",false):
		# A living, local recruit need not still be in the last battle's units.
		await L.say(h,L.lines(area,title,offer),"late_invite:"+id,{name:name})
	else:
		await L.say(h,L.lines(area,title,unavailable))

static func action(h,key: String) -> void:
	var ui=h.ui;var g=ui.game
	if key.begins_with("promote_"):
		await h._east_action(key);return
	if key.begins_with("third_transfer_"):
		var result=g.ChapterThree.transfer_supply(g,int(key.substr(15)))
		ui._notice("已交给本队行囊" if result.valid else str(result.reason));return
	match key:
		"third_prologue":await ui.prologue_scene.reprise()
		"third_altar":
			await L.say(h,L.lines("H30","仍在",0))

		"third_reunion":
			if not g.stage_cleared(301) or not g.stage_cleared(304):await L.say(h,L.lines("H31","D32",4));return
			if g.flags.get("D32_done",false):await L.say(h,L.lines("H31","D32",3));return
			# 演出 D32：旧街檐下，胡纳普扶秤，岛民拿鱼干换麦子。运输工放下扁担才答话，信使当面指明会合营站。
			var rows=L.lines("H31","D32")
			if not g.flags.get("ch2_h25_handover",false):rows=rows.map(L.without_beth_request)
			if available(g,"mireille"):rows+=L.lines("H31","D32",1)
			elif g.parties.celica.has("mireille"):rows+=L.lines("H31","D32",2)
			await L.say(h,rows,"third_reunion")

		"third_people":
			await L.say(h,L.lines("H31","留守",0))

		"third_supply":
			# 演出 H32：初访时拿量尺的人上车回家，另一名工匠留下来辨认回执，带队去沿海石堡。
			await L.say(h,L.lines("H32","清点",1 if g.flags.get("M32_confirmed",false) else 0),"late:M32_confirmed")

		"third_s31":
			if g.stage_cleared(311) or g.flags.get("S31_invited",false):
				await L.say(h,["旁白：那张押送单上还盖着蕾娜的军印。"]);return
			await L.say(h,L.lines("H32","山村",0),"late:S31_invited")

		"third_records_w":
			# 演出 H33：老工匠指出凯尔的签名。胡纳普搬完工具折回来坐下，最后同时收起剑和押送单副本。
			# 证词由老工匠当面说。格曼可以缺席，此时也还没有黑钟村名册。
			var first=not g.flags.get("M33_confirmed",false)
			var rows=L.lines("H33","确认",0 if first else 1)
			if g.Armaments.claimed(g,18):rows=L.narrative(rows)
			await L.say(h,rows,"late:M33_confirmed" if first else "")

		"third_german":
			await invitation(h,"H33","格曼","german",g.flags.chapter3_recruits.get("german",false),2,0,1)

		"third_route_e":
			# 演出 H34：抄本上是描下来的印，正本上才有印泥。居民另取出玛尔塔签署的征调令。
			if g.flags.get("F32_confirmed",false):
				await L.say(h,L.lines("H34","盐商辨认",2));return
			var papers=["copy","original"].find(g.flags.get("salt_papers",""))
			await L.say(h,L.lines("H34","盐商辨认",papers if papers>=0 else 2)+L.lines("H34","井台"),"late:F32_confirmed")

		"third_s32":
			if g.stage_cleared(312) or g.flags.get("S32_invited",false):
				await L.say(h,["旁白：诺娅在信里提醒船家，别往盐原营地西边的水湾去。"]);return
			await L.say(h,L.lines("H34","盐原",0),"late:S32_invited")

		"third_records_e":
			# 演出 H35：铁扣对准名册的四十七号。翻页再核海灯岛三人，照护者只留这三个名字，艾琳带走原册。
			# 想回乡的病人跟马丁走，邻床的病人按住包袱要留下。缇可仍在开着门的医舍里送药。
			if g.flags.get("F33_confirmed",false):
				await L.say(h,L.lines("H35","确认",2));return
			var rows=L.join_groups("H35","确认",[0,1])
			if not g.flags.get("ch2_h25_handover",false):
				for i in range(rows.size()):
					rows[i]=L.without_beth_request(str(rows[i]))
			await L.say(h,rows,"late:F33_confirmed")

		"third_families":
			var evidence=["witness","counterfoil"].find(g.flags.get("s31_evidence",""))
			var rows=L.lines("H36","村里查验",evidence if evidence>=0 else 2)
			if available(g,"lena"):rows+=L.lines("H36","村里查验",3)
			await L.say(h,rows)

		"third_noya":
			await invitation(h,"H37","诺娅：","noya",g.flags.chapter3_recruits.get("noya",false),2,0,1)

		"third_recruit_german","third_recruit_noya":
			var id=key.substr(14)
			if g.flags.chapter3_recruits.get(id,false) and not g.roster.get(id,{}).get("dead",false):g.recruit(id);h.enter_room(h.room,true)
		"third_brother":
			if not g.flags.has("noya_brother_survived"):
				await L.say(h,["留守医者：我还得去查查东营的名册。"]);return
			await L.say(h,L.lines("H37","诺娅弟弟",1 if g.flags.get("noya_brother_survived",false) else 0)+L.lines("H37","诺娅弟弟",2))

		"third_council":
			# 演出 D33：会谈时对照沿海石堡账册的抄本、研究院的读数和北境日塔旧图。观测台的记录还没拿到。
			if int(g.route_positions.alm)!=9 or int(g.route_positions.celica)!=9:await L.say(h,L.lines("H10","D33",2));return
			if g.flags.get("D33_done",false):await L.say(h,L.lines("H10","D33",1))
			else:await L.say(h,L.lines("H10","D33"),"third_council")

		"third_messenger":
			if not g.flags.get("D33_done",false):await L.say(h,L.lines("H10","确认本章",0));return
			var missing=[]
			if not g.stage_cleared(311):missing.append("山村地牢")
			if not g.stage_cleared(312):missing.append("盐原营地")
			if not missing.is_empty():await L.say(h,["界面提示：尚有支路未走："+"、".join(missing)+"。确认分兵后，本章支线关闭。"])
			ui._open_menu("third_end",["继续整备","确认第三章收束"],["close","hub:third_finish"],Vector2(36,88))
		"third_finish":
			if not g.flags.get("D33_done",false):return
			g.flags.chapter3_complete=true;g.flags.chapter4_pending=true;g.mode="chapter_end";ui.view="chapter_end"
		"third_training":
			if not g.flags.get("D33_done",false):ui._notice("先完成两队会谈");return
			ui._open_menu("camp_training",["职业进阶","接收另一队物资","离开"],["hub:third_promotions","hub:third_exchange","close"],Vector2(32,80))
		"third_promotions":await h._east_action("east_promotions")
		"third_exchange":
			if int(g.route_positions.alm)!=9 or int(g.route_positions.celica)!=9:ui._notice("两队都在营站才能当面交接");return
			var other="alm" if g.route=="celica" else "celica";var labels=[];var actions=[]
			for i in range(g.convoy[other].size()):
				labels.append(str(g.Items.item(int(g.convoy[other][i])).name_zh));actions.append("hub:third_transfer_"+str(i))
			if labels.is_empty():ui._notice("另一队行囊为空，可先切队存入装备");return
			ui._open_menu("camp_exchange",labels,actions,Vector2(40,64))
		"third_relations":await relations(h)

static func finish(h,key: String) -> void:
	var g=h.ui.game
	match key:
		"third_prologue":g.flags.D31_done=true;h.ui._continue_world()
		"third_reunion":g.flags.D32_done=true
		"third_council":g.flags.D33_done=true;g.ensure_treatment_sources();h.enter_room("H10",true)

static func relations(h) -> void:
	var g=h.ui.game;var rows=[];var seen=[]
	if not g.flags.get("D33_done",false) or int(g.route_positions.alm)!=9 or int(g.route_positions.celica)!=9:
		await L.say(h,L.lines("H10","R01",0));return
	var source=L.lines("H10","R01",2)
	for item in [["R01","daan","mireille",0,4],["R04","fula","hervi",4,6],["R08","german","otto",6,8],["R07","lisa","noya",8,10]]:
		if available(g,item[1]) and available(g,item[2]) and not g.flags.get("seen_"+item[0],false):
			rows+=source.slice(item[3],item[4]);seen.append("seen_"+item[0])
	if rows.is_empty():await L.say(h,L.lines("H10","R01",1));return
	await L.say(h,rows,"late:"+",".join(seen) if not seen.is_empty() else "")
