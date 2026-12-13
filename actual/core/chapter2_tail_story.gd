extends RefCounted
## The approved second-half script. Scene selection stays separate from rescue,
## recruitment, rewards and campaign closure. All state lives in checkpoints.
const L=preload("res://core/late_dialogue.gd")
const F25Scene=preload("res://core/f25_scene.gd")
const STAGES=[203,204,205,206,212]
const TALKS={203:"roan",204:"shia",205:"sailors1",212:"old_sailor"}
const ALIASES={"roan":"持弓的渔民","shia":"女骑士"}
const REEF_CLASP_CARRIER="F23_e4"
static var cache:Dictionary={}

static func valid_flags(flags:Dictionary)->bool:
	for field in ["ch2_reef_departure","ch2_reef_welcome","ch2_s22_handover","ch2_s22_carlo_helped","ch2_h25_handover","ch2_harbor_pilot_alive","S22_speed_ring_received"]:
		if flags.has(field) and not flags[field] is bool:return false
	if flags.has("ch2_s22_revision") and flags.ch2_s22_revision!=1:return false
	var quest=flags.get("quest",{})
	if quest is Dictionary and quest.has("f25_pilot_testimony") and not quest.f25_pilot_testimony is bool:return false
	for value in [flags.get("ch2_known",{}),flags.get("quest",{}).get("ch2_talk_done",{}) if flags.get("quest",{}) is Dictionary else {}]:
		if not value is Dictionary:return false
		for id in value:
			if id not in ["roan","shia","old_sailor","sailors1"] or not value[id] is bool:return false
	return true

static func data()->Dictionary:
	if cache.is_empty():cache=JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue_ch2_tail.json")).sections
	return cache
static func rows(area:String,heading:String,index:int=0)->Array:
	for key in data().get(area,{}):
		if str(key).begins_with(heading):return data()[area][key][index].lines.duplicate()
	assert(false,"Missing chapter-two dialogue: "+area+" / "+heading)
	return []
static func known(g,id:String)->bool:
	return bool(g.flags.get("ch2_known",{}).get(id,false)) or g.party.has(id)
static func alive(g,id:String)->bool:
	var u=g.find_unit(id)
	if not u.is_empty():return int(u.hp)>0 and not u.get("dead",false)
	if id=="sailors1":return bool(g.flags.get("ch2_harbor_pilot_alive",false))
	return bool(g.flags.get("east_recruit_ready",{}).get(id,false)) if id in ALIASES else false
static func harbor_pilot_available(g)->bool:
	return alive(g,"sailors1") and not g.find_unit("sailors1").get("locked",false)
static func f25_area(g)->String:
	if g.F25Infiltration.enabled(g):return "F25"
	return "F25_CITY_LEGACY" if g.ChapterTwo.f25_city(g) else "F25_LEGACY"
static func member(g,id:String)->bool:
	return g.party.has(id) and g.speaker_alive(str(g.characters[id].name_zh))
static func name_units(g)->void:
	if g.stage_id==203:
		var carrier=g.find_unit(REEF_CLASP_CARRIER)
		if not carrier.is_empty():carrier.name_zh="戴铁扣的魔物"
	if g.stage_id==212:
		var sailor=g.find_unit("old_sailor")
		if not sailor.is_empty():sailor.name_zh="费恩"
	if g.stage_id not in TALKS:return
	var id=str(TALKS[g.stage_id]);var u=g.find_unit(id)
	if u.is_empty() or not ALIASES.has(id) or g.party.has(id):return
	u.name_zh=str(g.characters[id].name_zh) if known(g,id) else str(ALIASES[id])
static func prepare(g)->void:
	if g.stage_id not in STAGES:return
	if not g.flags.has("ch2_known"):g.flags.ch2_known={}
	if TALKS.has(g.stage_id) and not g.stage_cleared(g.stage_id):g.flags.ch2_known.erase(str(TALKS[g.stage_id]))
	if TALKS.has(g.stage_id):g.flags.erase("seen_CH2-TALK:"+str(TALKS[g.stage_id]))
	if g.stage_id==212:g.flags.ch2_s22_revision=1
	name_units(g)
static func restore(g)->void:
	var plot: Dictionary=g.flags.get("active_plot",{})
	if g.chapter==2 and g.mode=="hub" and g.hub_record in ["H25","H26"]:
		if str(plot.get("callback","")) in ["late:seen_R05","late:R05_promise_seen,seen_R05"] or plot.get("pages",[]).any(func(page):return page.get("ch2_scene","")=="R05"):
			g.flags.erase("active_plot")
	if g.stage_id==205 and plot.get("return","")=="victory":
		var saved_pages: Array=plot.pages
		var boat_pending := saved_pages.any(func(page):return page.get("ch2_scene","")=="F25-END")
		var has_capital := saved_pages.any(func(page):return page.get("ch2_scene","")==F25Scene.CAPITAL)
		if boat_pending and not has_capital:saved_pages.append_array(capital_pages(g))
	if g.stage_id not in STAGES:return
	if g.stage_id==212 and g.battle_data.get("open_shelter_route",false):
		for unit in g.units:
			if unit.get("quest_kind","")=="sailor":unit.locked=false
	# Legacy battles already introduced these two in their old opening. Keep
	# their known identities without replaying or inventing an optional talk.
	if not g.flags.has("ch2_known"):
		g.flags.ch2_known={}
		var opening_pending=g.story_events.any(func(event):return event.get("key","")==str(g.battle_data.code)+"-BEGIN")
		if g.stage_id in [203,204] and not opening_pending and g.flags.get("seen_"+str(g.battle_data.code)+"-BEGIN",false):
			g.flags.ch2_known[str(TALKS[g.stage_id])]=true
	name_units(g)
	for event in g.story_events:
		var key=str(event.get("key",""))
		if handles(g,key):event.pages=resolve(g,key)
static func recognize(g,id:String)->void:
	if not g.flags.has("ch2_known"):g.flags.ch2_known={}
	g.flags.ch2_known[id]=true
	name_units(g)
static func page_read(g,page:Dictionary)->void:
	var id=str(page.get("ch2_introduces",""))
	if not id.is_empty():recognize(g,id)
	if g.F25Infiltration.enabled(g) and page.get("f25_pilot_testimony",false):
		g.flags.quest.f25_pilot_testimony=true
static func pages(g,lines:Array,scene:String="")->Array:
	var resolved=[]
	for line in lines:
		resolved.append(str(line).replace("米蕾或地方医者：",("米蕾" if member(g,"mireille") else "地方医者")+"："))
	var result=L.pages(g,L.narrative(resolved))
	for index in range(result.size()):
		var page: Dictionary = result[index]
		page.ch2_scene=scene
		if scene=="F25-END" and g.F25Infiltration.enabled(g):page.f25_boat_closeup=index>=2
		if scene=="F23-END" and member(g,"mireille"):
			var rest_index=rows("F23","胜利",2).find(str(page.speaker)+"："+str(page.text))
			page.reef_rest=rest_index>=0
			if rest_index>=0:page.reef_rest_frame=[0,1,3,3][rest_index]
		var text=str(page.text)
		if text.contains("我叫罗恩") or (page.speaker=="渔村长者" and text.contains("叫罗恩")):page.ch2_introduces="roan"
		if text.contains("我叫希雅") or (page.speaker=="女骑士" and text.begins_with("希雅。")) or (page.speaker=="留守骑士" and text.contains("叫希雅")):page.ch2_introduces="shia"
	if g.F25Infiltration.enabled(g) and scene=="CH2-TALK:sailors1" and not result.is_empty():
		# An older journal may have heard the previous talk without the new testimony.
		result[-1].f25_pilot_testimony=true
	return result

static func capital_pages(g) -> Array:
	var result = pages(g,rows("F25","王都侧写"),F25Scene.CAPITAL)
	var shots := ["capital-caption","dispatch","report","report","report","report","report","permit","permit","handoff","warehouse-caption"]
	assert(result.size() == shots.size(),"F25 capital dispatch timing must match the approved scene")
	for index in range(result.size()):
		result[index].f25_capital_shot = shots[index]
	return result
static func replace_speaker(lines:Array,who:String,replacement:Array)->Array:
	var result=[]
	for line in lines:
		if str(line).begins_with(who+"："):result.append_array(replacement)
		else:result.append(line)
	return result
static func opening(g,code:String)->Array:
	# 演出 F26 开场：船主揭开装鱼干的竹筐，艾琳摊开母亲的航图。切到断航古道，涨潮淹过礁尖。
	# 两条居民船分走内外水道。士兵来夺图抓人时，艾琳已在岸上，马丁收起跳板。
	# 首领下令后弓手才转向水面。给后船打旗号的人按莉莎能否到场选择。
	var area="F24_LEGACY" if code=="F24" and not g.ChapterTwo.f24_defense(g) else code
	if code=="F25":area=f25_area(g)
	var lines=rows(area,"开场")
	if area=="F24_LEGACY" and not g.battle_data.get("beacon_retake",false):
		var original=g.SaveValidation.campaign_stage(g,204,"0.10.6-ch2")
		lines=Array(str(original.before).split("／",false))
		lines.append("战场提示："+str(original.goal))
	elif area=="F24" and not g.F24Lamp.enabled(g):
		lines=lines.filter(func(line):return not str(line).begins_with("战场提示："))
		lines.append("战场提示：击退守在中央石坪的士兵，击败海灯岛防卫首领。艾琳与女骑士相邻时可选择「对话」。")
	if code=="F23" and not member(g,"carlo"):lines=replace_speaker(lines,"卡洛",rows(code,"开场",1))
	if code=="F24" and not member(g,"lisa"):lines=replace_speaker(lines,"莉莎",rows(area,"开场",1))
	if code=="F26":
		# The reply is an addition to the common opening, not a replacement in it.
		lines+=rows(area,"开场",1 if member(g,"lisa") and alive(g,"lisa") else 2)
	if code=="S22":
		if not member(g,"carlo"):lines=rows(code,"开场",1)
		if g.battle_data.has("tides"):lines.append("战场提示：第3回合南口将被潮水淹没。请先离开南口，第5回合可从西洞口撤离。")
		if g.battle_data.has("cave_altar"):lines.append("战场提示：首领在岩泉祭台上会恢复生命，前三回合将召来飞行魔物。")
	if code=="F25":
		var substitutions=rows(area,"开场",1)
		if area=="F25":
			if not member(g,"lisa") or not alive(g,"lisa"):
				var replacement=str(substitutions[0])
				if not member(g,"shia") or not alive(g,"shia"):replacement="甲板护卫："+replacement.trim_prefix("希雅：")
				lines=replace_speaker(lines,"莉莎",[replacement])
		elif not member(g,"lisa"):lines=replace_speaker(lines,"莉莎",[substitutions[0]])
		if area=="F25_LEGACY" and not member(g,"mireille"):lines=replace_speaker(lines,"米蕾",[substitutions[1]])
		if g.units.any(func(u):return g.Mechanical.is_titan(u)):lines+=rows(area,"开场",2)
	return lines
static func ending(g,code:String)->Array:
	var heading="胜利";var lines=[]
	match code:
		"F23":
			lines=rows(code,heading)
			if alive(g,"roan"):lines+=rows(code,heading,1)
			if member(g,"mireille"):lines+=rows(code,heading,2)
		"F24":
			if g.ChapterTwo.f24_defense(g):
				lines=rows(code,heading)
				if alive(g,"shia"):lines+=rows(code,heading,1 if g.flags.quest.get("ch2_talk_done",{}).get("shia",false) else 2)
				return lines
			var legacy="F24_LEGACY"
			if alive(g,"shia"):
				if not known(g,"shia"):lines+=rows(legacy,heading)
				lines+=rows(legacy,heading,1)
			else:lines=rows(legacy,heading,3 if known(g,"shia") else 2)+rows(legacy,heading,4)
			# Equipment claims retain their existing transaction and presentation.
		"S22":
			var rescued=bool(g.flags.get("old_sailor_rescued",false));var carlo=member(g,"carlo")
			if rescued and not known(g,"old_sailor"):
				lines=rows(code,"漏过战中交谈",0 if carlo else 1)+rows(code,"漏过战中交谈",2)
			lines+=rows(code,heading,(0 if carlo else 1)+(0 if rescued else 2))
		"F25":
			var area=f25_area(g)
			var common={"F25":0,"F25_CITY_LEGACY":1,"F25_LEGACY":2}[area]
			lines=rows(area,heading,common)
			if member(g,"mireille"):lines+=rows(area,heading,common+1)
			elif area=="F25":lines+=rows(area,heading,common+2)
		# 演出 F26 战后：只画已抵达的居民船。第一筐鱼干刚上岸，守卫就抽走跳板，把其余人留在船上。
		# 守卫查过船牌交还马丁。水手拎着鱼干去西街报信，拖船等号角，尚未接缆。
		# 两人走上石阶，告示上要能读到昨日旧塔堡日返、今日表彰胡纳普，再进入 H27。
		"F26":lines=rows(code,heading)
	return lines
static func handles(g,key:String)->bool:
	if g.stage_id not in STAGES:return false
	var code=str(g.battle_data.get("code",""))
	# S22 now gives its tide hint through Talk. A pending visit from an older
	# checkpoint can keep its saved pages without looking up the removed scene.
	if key.ends_with("-VISIT"):return code!="S22"
	if key in ["F24-EYE-HEAL","KNOCKBACK-SUPPLY-204","EQUIPMENT-204"]:return g.ChapterTwo.f24_defense(g)
	return key in [code+"-BEGIN",code+"-END",code+"-MID","F23-CLASP","D22-FIRST","D22-DEFEAT","F24-BEACON-WARNING","F26-BOAT-HIT","F26-OWL-CHASE"] or key.begins_with("CH2-TALK:")
static func resolve(g,key:String)->Array:
	var code=str(g.battle_data.get("code",""));var lines=[]
	if key==code+"-BEGIN":lines=opening(g,code)
	elif key==code+"-END":lines=ending(g,code)
	elif key.begins_with("CH2-TALK:"):
		lines=talk_rows(g,key.trim_prefix("CH2-TALK:"))
	elif key.ends_with("-VISIT"):
		var area="F24_LEGACY" if code=="F24" and not g.ChapterTwo.f24_defense(g) else code
		if code=="F25":area=f25_area(g)
		lines=rows(area,"战场访问")
	elif key=="KNOCKBACK-SUPPLY-204":return L.pages(g,rows(code,"胜利",3).slice(0,2))
	elif key=="EQUIPMENT-204":return L.pages(g,rows(code,"胜利",3).slice(2))
	elif key=="F24-EYE-HEAL":
		lines=rows(code,"战中推进")
		if not member(g,"mireille"):lines=replace_speaker(lines,"米蕾",[str(lines[0]).replace("米蕾：","船医：")])
	elif key=="F23-MID":
		return []
	elif key=="F23-CLASP":
		lines=rows(code,"发现戴铁扣",0 if alive(g,REEF_CLASP_CARRIER) else 1)
	elif key=="S22-MID":return [] # The rescued sailor speaks only when approached.
	elif key=="F25-MID":
		if not g.ChapterTwo.f25_city(g) and alive(g,"sailors1") and not known(g,"sailors1"):lines=["引航者：我还能走。主楼那只箱子也得带走。"]
	elif key=="F24-MID":
		if g.ChapterTwo.f24_defense(g):return []
		if g.battle_data.get("beacon_retake",false):lines=rows("F24_LEGACY","战中推进",1)
		else:lines=Array(str(g.SaveValidation.campaign_stage(g,204,"0.10.6-ch2").during).split("／",false))
	elif key=="F24-BEACON-WARNING":
		if g.ChapterTwo.f24_defense(g):return []
		lines=rows("F24_LEGACY","战中交互")
	elif key=="F26-MID":lines=rows(code,"战中推进",1 if member(g,"carlo") and alive(g,"carlo") else 2)
	elif key=="F26-BOAT-HIT":lines=rows(code,"战中交互")
	# 实景 F26 追船：只跟随已出发且尚未过弯的船。待出发的船不会画在战场上，不能提前触发。
	elif key=="F26-OWL-CHASE":lines=rows(code,"战中推进")
	elif key=="D22-FIRST":lines=rows(f25_area(g),"D22_FIRST")
	elif key=="D22-DEFEAT":
		var area=f25_area(g)
		if area=="F25":
			var heard=g.flags.quest.get("f25_pilot_testimony",false)
			lines=rows(area,"D22_DEFEAT")+rows(area,"D22_DEFEAT",1 if heard else 2)+rows(area,"D22_DEFEAT",3)
		else:
			lines=rows(area,"胜利")
			if area=="F25_LEGACY" and alive(g,"sailors1") and bool(g.find_unit("sailors1").get("locked",false)):lines+=rows(area,"胜利",1)
	# Explicit substitutions keep private experience with the right person.
	var result = pages(g,lines,key)
	if key == "F25-END":result.append_array(capital_pages(g))
	return result
static func observe_reef_clasp(g)->void:
	if g.stage_id!=203 or g.mode!="battle" or not g.battle_outcome.is_empty() or g.flags.get("seen_F23-CLASP",false):return
	var carrier=g.find_unit(REEF_CLASP_CARRIER)
	if carrier.is_empty():return
	var near=g.living("player").any(func(u):return g.party.has(str(u.id)) and absi(g.pos(u).x-g.pos(carrier).x)+absi(g.pos(u).y-g.pos(carrier).y)<=3)
	if int(carrier.hp)>=int(carrier.max_hp) and not near:return
	g.queue_pages(resolve(g,"F23-CLASP"),"F23-CLASP")
static func talk_rows(g,id:String)->Array:
	if id=="roan":return rows("F23","首次靠近")
	if id=="shia":
		return rows("F24","艾琳靠近") if g.ChapterTwo.f24_defense(g) else rows("F24_LEGACY","首次靠近")
	if id=="old_sailor":return rows("S22","首次靠近",0 if member(g,"carlo") else 1)
	if id=="wounded":return rows("S22","战场对话")
	if id=="sailors1":return rows(f25_area(g),"战中推进")
	return []
static func interactions(g,actor:Dictionary)->Array:
	if g.chapter!=2 or g.stage_id not in TALKS or not g.battle_outcome.is_empty() or g.phase!="player":return []
	# Story introductions require a formal member. The tide warning is
	# available to every friendly unit that can use the action menu.
	if int(actor.get("hp",0))<=0 or actor.get("side","")!="player":return []
	var result=[]
	if g.party.has(str(actor.get("id",""))):
		var id=str(TALKS[g.stage_id])
		if not (id=="sailors1" and g.F25Infiltration.enabled(g)) and _adjacent_talk(g,actor,id,false):
			result.append({"id":"CH2-TALK:"+id,"kind":"ch2_talk","label":"对话"})
	if g.stage_id==212 and g.battle_data.has("tides") and _adjacent_talk(g,actor,"wounded",true):
		result.append({"id":"CH2-TALK:wounded","kind":"ch2_talk","label":"对话"})
	return result
static func _adjacent_talk(g,actor:Dictionary,id:String,allow_locked:bool)->bool:
	var target=g.find_unit(id)
	var enemy_shia=id=="shia" and g.ChapterTwo.f24_defense(g)
	if enemy_shia and actor.get("id","")!="eileen":return false
	if target.is_empty() or int(target.hp)<=0 or target.get("hidden",false) or target.side!=("enemy" if enemy_shia else "player"):return false
	if target.get("locked",false) and not allow_locked:return false
	if g.flags.get("quest",{}).get("ch2_talk_done",{}).get(id,false) or g.flags.get("seen_CH2-TALK:"+id,false):return false
	return absi(g.pos(actor).x-g.pos(target).x)+absi(g.pos(actor).y-g.pos(target).y)==1
static func interact(g,id:String)->bool:
	if not id.begins_with("CH2-TALK:"):return false
	var who=id.trim_prefix("CH2-TALK:")
	var withdraw=who=="shia" and g.ChapterTwo.f24_defense(g)
	var actor:Dictionary=g.find_unit(g.selected_id)
	if withdraw and (actor.get("acted",false) or not interactions(g,actor).any(func(choice):return choice.id==id)):return false
	queue_talk(g,who)
	return true
static func queue_talk(g,who:String)->void:
	var id := "CH2-TALK:"+who
	var queued: int = g.story_events.size()
	g.queue_pages(pages(g,talk_rows(g,who),id),id)
	if who!="wounded" and g.story_events.size()>queued:g.story_events[-1].callback="ch2:met:"+who
static func h25_handover_pending(g)->bool:
	# A pre-update save already at the military harbor may continue there.
	return g.chapter==2 and g.stage_cleared(204) and not g.stage_cleared(205) and g.world_node!=22 and not g.flags.get("ch2_h25_handover",false)
static func departure(h)->bool:
	var g=h.ui.game
	if h.room=="H23" and g.flags.get("F22_confirmed",false) and not g.stage_cleared(203) and not g.flags.get("ch2_reef_departure",false):
		await say(h,rows("H23","起航前往"),"ch2:leave_h23","H23:departure")
		return true
	if h.room=="H25" and g.flags.get("islanders_settled",false) and h25_handover_pending(g):
		await say(h,rows("H25","贝丝托艾琳"),"ch2:leave_h25","H25:departure")
		return true
	return false
static func say(h,lines:Array,callback:String="",scene:String="")->void:
	await h.ui.play_pages(pages(h.ui.game,lines,scene),"hub",callback)

static func harbor_picture(g, lines: Array, scene: String, picture: String) -> Array:
	var result := pages(g, lines, scene)
	if result.is_empty():
		result.append({"speaker":"", "text":"", "ch2_scene":scene})
	for page in result:
		page.h26_picture=picture
	return result

static func harbor_chart(g) -> Array:
	const SCENE := "H26:chart"
	var result := harbor_picture(g, [], SCENE, "warehouse")
	if harbor_pilot_available(g):
		var heard := known(g,"sailors1") or bool(g.flags.get("quest",{}).get("f25_pilot_testimony",false))
		result += harbor_picture(g, rows("H26","取回",1 if heard else 0), SCENE, "warehouse")
		result += harbor_picture(g, rows("H26","取回",2), SCENE, "chart")
	result += harbor_picture(g, rows("H26","取回",3), SCENE, "chart")
	var handover := rows("H26","取回",4)
	if not g.flags.get("ch2_h25_handover",false):
		handover[0]="艾琳：海灯岛托我们找的那三个人，有消息吗？"
	result += harbor_picture(g, handover.slice(0,-1), SCENE, "chart")
	result += harbor_picture(g, handover.slice(-1), SCENE, "warehouse")
	return result

static func harbor_departure(g) -> Array:
	const SCENE := "H26:departure"
	var lines := rows("H26","确认西渡")
	if not g.flags.get("ch2_h25_handover",false):
		lines[0]=str(lines[0]).replace("贝丝的名单","海灯岛托他们查的名单")
	var result := harbor_picture(g, rows("H26","古道西渡").slice(0,1), SCENE, "warehouse")
	result += harbor_picture(g, lines.slice(0,1), SCENE, "reef")
	result.append({"speaker":"", "text":str(lines[1]).trim_prefix("转场字幕："), "ch2_scene":SCENE,
		"h26_picture":"dockyard", "h26_caption":true})
	result += harbor_picture(g, lines.slice(2,5), SCENE, "dockyard")
	result += harbor_picture(g, lines.slice(5), SCENE, "stone_gate")
	result += harbor_picture(g, [], SCENE, "chart")
	return result

static func arrival(h)->void:
	# Deferred entry lets pending saved dialogue restore first. Its persistent
	# completion callback owns the gate and treatment source exactly once.
	var g=h.ui.game
	if h.ui.view!="hub" or h.ui.busy or g.flags.has("active_plot"):return
	if h.room=="H24" and g.stage_cleared(203) and not g.flags.get("ch2_reef_welcome",false):
		if g.flags.get("F23_holy_sword_taken",false):g.flags.ch2_reef_welcome=true;g.save_game();return
		await say(h,rows("H24","首次进入据点"),"ch2:reef_welcome","H24:welcome")
	elif h.room=="H25" and g.stage_cleared(204) and not g.flags.get("islanders_settled",false):await hub_action(h,"islanders_settle")
	elif h.room=="H26" and g.flags.get("sea_chart_collected",false) and not g.flags.get("harbor_patients_treated",false):await hub_action(h,"harbor_patients")
static func supports(action:String)->bool:
	return action in ["reef_route","invite_s22","roan","shia","islanders_settle","h25_bess","h25_ruben","chart_recover","harbor_patients","east_sail_confirm","arrival_captain","east_recruit_roan","east_recruit_shia","ch2_decline_roan","ch2_decline_shia"]
static func hub_action(h,action:String)->void:
	var g=h.ui.game
	match action:
		"h25_bess","h25_ruben":
			var heading := "与贝丝闲谈" if action=="h25_bess" else "与鲁本闲谈"
			var branch := 1 if g.flags.get("ch2_h25_handover",false) else 0
			await say(h,rows("H25",heading,branch))
		"reef_route":
			if h.room=="H24" and g.stage_cleared(212) and not g.flags.get("S22_speed_ring_received",false):
				await say(h,rows("S22","遗物奖励"),"ch2:s22_speed_ring","H24:s22_reward")
				return
			var lines=rows("H24","渔村岸线")
			if not g.flags.get("F23_confirmed",false):lines+=rows("H24","渔村岸线",1)
			await say(h,lines,"late:F23_confirmed","H24:route")
		"invite_s22":
			var done=g.stage_cleared(212)
			var index=(2 if g.flags.get("old_sailor_rescued",false) else 3) if done else (0 if member(g,"carlo") else 1)
			await say(h,rows("H24","海洞遗物",index),"ch2:s22_handover" if done else "late:S22_invited","H24:s22")
		"roan","shia":
			var area="H24" if action=="roan" else "H25";var heading="罗恩的" if action=="roan" else "希雅的"
			if g.party.has(action):
				var injured=g.is_dying(g.roster.get(action,{})) or not member(g,action)
				await say(h,rows(area,heading,3 if injured else 2));return
			if not g.flags.get("east_recruit_ready",{}).get(action,false) or g.roster.get(action,{}).get("dead",false):h.ui._notice("这位同伴未能获救");return
			if action=="shia" and not g.flags.get("islanders_settled",false):h.ui._notice(str(rows("H25","希雅的",4)[0]).get_slice("：",1));return
			await say(h,rows(area,heading),"ch2:invite:"+action,area+":invite:"+action)
		"ch2_decline_roan","ch2_decline_shia":
			var id=action.trim_prefix("ch2_decline_")
			await say(h,rows("H24" if id=="roan" else "H25","罗恩的" if id=="roan" else "希雅的",1))
		"east_recruit_roan","east_recruit_shia":
			var id=action.trim_prefix("east_recruit_")
			if not g.flags.get("east_recruit_ready",{}).get(id,false) or g.roster.get(id,{}).get("dead",false) or g.party.has(id):return
			if id=="shia" and not g.flags.get("islanders_settled",false):return
			g.recruit(id);recognize(g,id)
			if id=="shia":await say(h,rows("H25","希雅接受"))
		"islanders_settle":
			if g.flags.get("islanders_settled",false):await say(h,rows("H25","灯屋问路",2));return
			var lines=rows("H25","灯屋问路",0)+rows("H25","灯屋问路",1)
			await say(h,lines,"late:islanders_settled","H25:arrival")
		"chart_recover":
			if g.flags.get("sea_chart_collected",false):
				await say(h,rows("H26","取回",5))
				return
			await h.ui.play_pages(harbor_chart(g),"hub","ch2:chart")
		"harbor_patients":
			var lines := rows("H26","军港撤离") if member(g,"mireille") else []
			await h.ui.play_pages(harbor_picture(g,lines,"H26:patients","gangway"),"hub","late:harbor_patients_treated")
		"east_sail_confirm":
			if not g.flags.get("sea_chart_collected",false) or not g.flags.get("harbor_patients_treated",false):return
			if g.flags.get("east_departure_confirmed",false):return
			await h.ui.play_pages(harbor_departure(g),"hub","ch2:leave_h26")
		"arrival_captain":
			if not g.flags.get("chapter2_complete",false):await say(h,rows("H27","广场外的"))
static func finish(h,callback:String)->bool:
	if not callback.begins_with("ch2:"):return false
	var g=h.ui.game
	if callback.begins_with("ch2:met:"):
		var id=callback.trim_prefix("ch2:met:")
		if id=="shia" and g.ChapterTwo.f24_defense(g):
			var shia:Dictionary=g.find_unit(id)
			if shia.is_empty() or int(shia.hp)<=0:return true
			shia.side="neutral"
			shia.hidden=true
			shia.no_counter=true
		else:recognize(g,id)
		if not g.flags.quest.has("ch2_talk_done"):g.flags.quest.ch2_talk_done={}
		g.flags.quest.ch2_talk_done[id]=true
	elif callback=="ch2:reef_welcome":g.flags.ch2_reef_welcome=true
	elif callback.begins_with("ch2:invite:"):
		var id=callback.trim_prefix("ch2:invite:")
		h.ui._open_menu("recruit",["邀请同行","暂不邀请"],["hub:east_recruit_"+id,"hub:ch2_decline_"+id],Vector2(48,88))
	elif callback=="ch2:s22_handover":
		g.flags.S22_invited=true;g.flags.ch2_s22_handover=true
		g.flags.carlo_promise_completed=g.flags.get("old_sailor_rescued",false) and g.flags.get("ch2_s22_carlo_helped",member(g,"carlo"))
	elif callback=="ch2:s22_speed_ring":
		if h.room!="H24" or not g.stage_cleared(212) or g.flags.get("S22_speed_ring_received",false):return true
		var receipt=g.receive_equipment(56,false)
		if not receipt.valid:
			h.ui._notice("行囊已满，整理后再来领取")
			return true
		g.flags.S22_speed_ring_received=true
		if not g.save_game():
			g.convoy[g.route].pop_back()
			g.flags.erase("S22_speed_ring_received")
			h.ui._notice("保存失败，稍后可重新领取")
			return true
		h.ui._notice("获得速度戒，已放入东队行囊",4)
	elif callback=="ch2:leave_h23":
		g.flags.ch2_reef_departure=true;h.ui._continue_world()
	elif callback=="ch2:leave_h25":
		g.flags.ch2_h25_handover=true;h.ui._continue_world()
	elif callback=="ch2:leave_h26":
		g.flags.east_departure_confirmed=true;h.ui._continue_world()
	elif callback=="ch2:chart":
		g.flags.sea_chart_collected=true
		if harbor_pilot_available(g):recognize(g,"sailors1")
		h.call_deferred("_chapter_two_arrival",true)
	return true
