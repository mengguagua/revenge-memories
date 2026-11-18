extends RefCounted
## The approved second-half script. Scene selection stays separate from rescue,
## recruitment, rewards and campaign closure. All state lives in checkpoints.
const L=preload("res://core/late_dialogue.gd")
const STAGES=[203,204,205,206,212]
const TALKS={203:"roan",204:"shia",205:"sailors1",212:"old_sailor"}
const ALIASES={"roan":"持弓的渔民","shia":"女骑士"}
const REEF_CLASP_CARRIER="F23_e4"
static var cache:Dictionary={}

static func valid_flags(flags:Dictionary)->bool:
	for field in ["ch2_reef_departure","ch2_reef_welcome","ch2_s22_handover","ch2_s22_carlo_helped","ch2_harbor_pilot_alive"]:
		if flags.has(field) and not flags[field] is bool:return false
	if flags.has("ch2_s22_revision") and flags.ch2_s22_revision!=1:return false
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
	if g.stage_id not in STAGES:return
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
static func pages(g,lines:Array,scene:String="")->Array:
	var resolved=[]
	for line in lines:
		resolved.append(str(line).replace("米蕾或地方医者：",("米蕾" if member(g,"mireille") else "地方医者")+"："))
	var result=L.pages(g,L.narrative(resolved))
	for page in result:
		page.ch2_scene=scene
		if scene=="F23-END" and member(g,"mireille"):
			var rest_index=rows("F23","胜利",2).find(str(page.speaker)+"："+str(page.text))
			page.reef_rest=rest_index>=0
			if rest_index>=0:page.reef_rest_frame=[0,1,3,3][rest_index]
		var text=str(page.text)
		if text.contains("我叫罗恩") or (page.speaker=="渔村长者" and text.contains("叫罗恩")):page.ch2_introduces="roan"
		if text.contains("我叫希雅") or (page.speaker=="女骑士" and text.begins_with("希雅。")) or (page.speaker=="留守骑士" and text.contains("叫希雅")):page.ch2_introduces="shia"
	return result
static func replace_speaker(lines:Array,who:String,replacement:Array)->Array:
	var result=[]
	for line in lines:
		if str(line).begins_with(who+"："):result.append_array(replacement)
		else:result.append(line)
	return result
static func opening(g,code:String)->Array:
	var lines=rows(code,"开场")
	if code=="F23" and not member(g,"carlo"):lines=replace_speaker(lines,"卡洛",rows(code,"开场",1))
	if code in ["F24","F26"] and not member(g,"lisa"):lines=replace_speaker(lines,"莉莎",rows(code,"开场",1))
	if code=="S22" and not member(g,"carlo"):lines=rows(code,"开场",1)
	if code=="F25":
		var substitutions=rows(code,"开场",1)
		if not member(g,"lisa"):lines=replace_speaker(lines,"莉莎",[substitutions[0]])
		if not member(g,"mireille"):lines=replace_speaker(lines,"米蕾",[substitutions[1]])
		if g.units.any(func(u):return g.Mechanical.is_titan(u)):lines+=rows(code,"开场",2)
	return lines
static func ending(g,code:String)->Array:
	var heading="胜利";var lines=[]
	match code:
		"F23":
			lines=rows(code,heading)
			if alive(g,"roan"):lines+=rows(code,heading,1)
			if member(g,"mireille"):lines+=rows(code,heading,2)
		"F24":
			if alive(g,"shia"):
				if not known(g,"shia"):lines+=rows(code,heading)
				lines+=rows(code,heading,1)
			else:lines=rows(code,heading,3 if known(g,"shia") else 2)+rows(code,heading,4)
			# Equipment claims retain their existing transaction and presentation.
		"S22":
			var rescued=bool(g.flags.get("old_sailor_rescued",false));var carlo=member(g,"carlo")
			if rescued and not known(g,"old_sailor"):
				lines.append("费恩：我进洞找到伤者，才发现魔物堵住了回去的路。那箱衣物和家书是失事货船上带回来的，得交给船员家属。")
			lines+=rows(code,heading,(0 if carlo else 1)+(0 if rescued else 2))
		"F25":
			lines=rows(code,heading,2)
			if member(g,"mireille"):lines+=rows(code,heading,3)
		"F26":lines=rows(code,heading)
	return lines
static func handles(g,key:String)->bool:
	if g.stage_id not in STAGES:return false
	var code=str(g.battle_data.get("code",""))
	return key in [code+"-BEGIN",code+"-END",code+"-MID","F23-CLASP","D22-FIRST","D22-DEFEAT","F24-BEACON-WARNING","F26-BOAT-HIT","F26-OWL-CHASE"] or key.ends_with("-VISIT") or key.begins_with("CH2-TALK:")
static func resolve(g,key:String)->Array:
	var code=str(g.battle_data.get("code",""));var lines=[]
	if key==code+"-BEGIN":lines=opening(g,code)
	elif key==code+"-END":lines=ending(g,code)
	elif key.begins_with("CH2-TALK:"):
		lines=talk_rows(g,key.trim_prefix("CH2-TALK:"))
	elif key.ends_with("-VISIT"):lines=rows(code,"战场访问")
	elif key=="F23-MID":
		return []
	elif key=="F23-CLASP":
		lines=rows(code,"发现戴铁扣",0 if alive(g,REEF_CLASP_CARRIER) else 1)
	elif key=="S22-MID":return [] # The rescued sailor speaks only when approached.
	elif key=="F25-MID":
		if alive(g,"sailors1") and not known(g,"sailors1"):lines=["引航者：我还能走。主楼那只箱子也得带走。"]
	elif key=="F24-MID":lines=rows(code,"战中推进",2 if not alive(g,"islanders") else (1 if alive(g,"shia") else 3))
	elif key=="F24-BEACON-WARNING":lines=rows(code,"战中交互")
	elif key=="F26-MID":lines=rows(code,"战中推进",1 if member(g,"carlo") else 2)
	elif key=="F26-BOAT-HIT":lines=rows(code,"战中交互")
	elif key=="F26-OWL-CHASE":lines=rows(code,"战中推进")
	elif key=="D22-FIRST":lines=rows("F25","D22_FIRST")
	elif key=="D22-DEFEAT":
		lines=rows("F25","胜利")
		if alive(g,"sailors1") and bool(g.find_unit("sailors1").get("locked",false)):lines+=rows("F25","胜利",1)
	# Explicit substitutions keep private experience with the right person.
	return pages(g,lines,key)
static func observe_reef_clasp(g)->void:
	if g.stage_id!=203 or g.mode!="battle" or not g.battle_outcome.is_empty() or g.flags.get("seen_F23-CLASP",false):return
	var carrier=g.find_unit(REEF_CLASP_CARRIER)
	if carrier.is_empty():return
	var near=g.living("player").any(func(u):return g.party.has(str(u.id)) and absi(g.pos(u).x-g.pos(carrier).x)+absi(g.pos(u).y-g.pos(carrier).y)<=3)
	if int(carrier.hp)>=int(carrier.max_hp) and not near:return
	g.queue_pages(resolve(g,"F23-CLASP"),"F23-CLASP")
static func talk_rows(g,id:String)->Array:
	if id=="roan":return rows("F23","首次靠近")
	if id=="shia":return rows("F24","首次靠近")
	if id=="old_sailor":return rows("S22","首次靠近",0 if member(g,"carlo") else 1)
	if id=="sailors1":return rows("F25","战中推进")
	return []
static func interactions(g,actor:Dictionary)->Array:
	if g.chapter!=2 or g.stage_id not in TALKS or not g.battle_outcome.is_empty() or g.phase!="player":return []
	# The caller also checks action availability. Only formal, fielded members
	# can represent the party; AI guards and rescued NPCs cannot initiate.
	if not g.party.has(str(actor.get("id",""))) or int(actor.get("hp",0))<=0:return []
	var id=str(TALKS[g.stage_id]);var target=g.find_unit(id)
	if target.is_empty() or int(target.hp)<=0 or target.get("hidden",false) or target.get("locked",false) or target.side!="player":return []
	if g.flags.get("quest",{}).get("ch2_talk_done",{}).get(id,false) or g.flags.get("seen_CH2-TALK:"+id,false):return []
	if absi(g.pos(actor).x-g.pos(target).x)+absi(g.pos(actor).y-g.pos(target).y)!=1:return []
	return [{"id":"CH2-TALK:"+id,"kind":"ch2_talk","label":"对话"}]
static func interact(g,id:String)->bool:
	if not id.begins_with("CH2-TALK:"):return false
	var who=id.trim_prefix("CH2-TALK:")
	g.queue_pages(pages(g,talk_rows(g,who),id),id)
	if not g.story_events.is_empty():g.story_events[-1].callback="ch2:met:"+who
	return true
static func needs_departure(h)->bool:
	return h.room=="H23" and h.ui.game.flags.get("F22_confirmed",false) and not h.ui.game.stage_cleared(203) and not h.ui.game.flags.get("ch2_reef_departure",false)
static func say(h,lines:Array,callback:String="",scene:String="")->void:
	await h.ui.play_pages(pages(h.ui.game,lines,scene),"hub",callback)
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
	return action in ["reef_route","invite_s22","roan","shia","islanders_settle","r05","chart_recover","harbor_patients","east_sail_confirm","arrival_captain","east_recruit_roan","east_recruit_shia","ch2_decline_roan","ch2_decline_shia"]
static func hub_action(h,action:String)->void:
	var g=h.ui.game
	match action:
		"reef_route":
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
				await say(h,rows(area,heading,2 if member(g,action) else 3).filter(func(line):return not str(line).begins_with("界面提示：")));return
			if not g.flags.get("east_recruit_ready",{}).get(action,false) or g.roster.get(action,{}).get("dead",false):h.ui._notice("这位同伴未能获救");return
			if action=="shia" and not g.flags.get("islanders_settled",false):h.ui._notice("先安置岛民，让留守骑士接手");return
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
			if g.flags.get("islanders_settled",false):await say(h,rows("H25","安置",5));return
			var lines=rows("H25","安置",0 if g.flags.get("islanders_survived",true) else 1)+rows("H25","安置",2)
			lines+=rows("H25","安置",3 if member(g,"mireille") else 4)+rows("H25","灯屋")
			await say(h,lines,"late:islanders_settled","H25:arrival")
		"r05":
			var index=5;var callback="";var lines=[]
			if member(g,"carlo"):
				if not member(g,"shia"):index=4
				elif g.flags.get("ch2_s22_handover",false) and not g.flags.get("R05_promise_seen",false):index=1;callback="late:R05_promise_seen,seen_R05"
				elif g.flags.get("seen_R05",false):index=3
				else:index=0;callback="late:seen_R05"
			lines=rows("H25","R05",index)
			if index==1 and not g.flags.get("old_sailor_rescued",false):lines=rows("H25","R05",2)+lines.slice(2)
			await say(h,lines,callback,"R05")
		"chart_recover":
			if g.flags.get("sea_chart_collected",false):await say(h,rows("H26","取回",4));return
			var pilot=alive(g,"sailors1");var lines=[]
			if pilot and not known(g,"sailors1"):lines+=rows("H26","取回")
			lines+=rows("H26","取回",1)
			# The original objective permits opening the prison after its captive
			# dies. In that result the captain reads the confiscated documents.
			if not pilot:lines=lines.filter(func(line):return not str(line).begins_with("军港引航者："))
			if not pilot:
				var source=rows("H26","取回",1)
				var at=lines.find(source[3])
				lines.insert(at+1,"马丁："+str(source[4]).get_slice("：",1));lines.insert(at+2,"马丁："+str(source[5]).get_slice("：",1))
			if member(g,"lisa"):lines+=rows("H26","取回",2)
			lines+=rows("H26","取回",3)
			await say(h,lines,"ch2:chart","H26:chart")
		"harbor_patients":
			await say(h,rows("H26","军港撤离",0 if member(g,"mireille") else 1),"late:harbor_patients_treated","H26:patients")
		"east_sail_confirm":
			if not g.flags.get("sea_chart_collected",false) or not g.flags.get("harbor_patients_treated",false):return
			var lines=rows("H26","确认西渡")
			if member(g,"mireille"):lines+=rows("H26","确认西渡",1)
			await say(h,lines,"late:east_departure_confirmed","H26:departure")
		"arrival_captain":
			if not g.flags.get("chapter2_complete",false):await say(h,rows("H27","广场外的"))
static func finish(h,callback:String)->bool:
	if not callback.begins_with("ch2:"):return false
	var g=h.ui.game
	if callback.begins_with("ch2:met:"):
		var id=callback.trim_prefix("ch2:met:");recognize(g,id)
		if not g.flags.quest.has("ch2_talk_done"):g.flags.quest.ch2_talk_done={}
		g.flags.quest.ch2_talk_done[id]=true
	elif callback=="ch2:reef_welcome":g.flags.ch2_reef_welcome=true
	elif callback.begins_with("ch2:invite:"):
		var id=callback.trim_prefix("ch2:invite:")
		h.ui._open_menu("recruit",["邀请同行","暂不邀请"],["hub:east_recruit_"+id,"hub:ch2_decline_"+id],Vector2(48,88))
	elif callback=="ch2:s22_handover":
		g.flags.S22_invited=true;g.flags.ch2_s22_handover=true
		g.flags.carlo_promise_completed=g.flags.get("old_sailor_rescued",false) and g.flags.get("ch2_s22_carlo_helped",member(g,"carlo"))
	elif callback=="ch2:leave_h23":
		g.flags.ch2_reef_departure=true;h.ui._continue_world()
	elif callback=="ch2:chart":
		g.flags.sea_chart_collected=true
		if alive(g,"sailors1"):recognize(g,"sailors1")
		h.call_deferred("_chapter_two_arrival",true)
	return true
