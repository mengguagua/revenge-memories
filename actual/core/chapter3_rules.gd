extends RefCounted
## Independent route progress and explicit chapter-three objective contracts.
const STAGES := [301,302,303,304,305,306,311,312]
const ROOMS := ["H30","H31","H32","H33","H34","H35","H36","H37","H10"]

static func begin(g) -> bool:
	if g.chapter!=2 or not g.flags.get("chapter2_complete",false) or not g.stage_cleared(206):return false
	g.parties.celica=g.party.duplicate()
	g.chapter=3;g.route="alm";g.party=g.parties.alm.duplicate()
	g.world_node=6;g.previous_world_node=6;g.route_positions={"alm":6,"celica":6}
	g.flags.chapter3_started=true;g.flags.chapter3_pending=false;g.flags.chapter3_previous={"alm":6,"celica":6}
	g.flags.chapter3_recruits={"german":false,"noya":false};g.flags.quest={};g.flags.erase("active_plot")
	_reset(g,301);g.mode="hub";g.hub_record="H30";g.hub_position=Vector2i(6,7)
	return true

static func _reset(g,id: int) -> void:
	g.stage_id=id;g.battle_data=g.stages[id].duplicate(true);g.units.clear();g.battle_start_snapshot.clear();g.battle_return.clear();g.victory_rewards.clear();g.story_events.clear()
	g.battle_settled=false;g.battle_outcome="";g.selected_id="";g.phase="player";g.turn=1;g.flags.quest={}

static func can_switch(g) -> bool:
	return g.chapter==3 and g.mode in ["world","hub","chapter_end"] and not g.flags.has("active_plot") and g.flags.get("D31_done",false) and g.stage_cleared(301)

static func switch_route(g) -> bool:
	if not can_switch(g):return false
	g.parties[g.route]=g.party.duplicate();g.route_positions[g.route]=g.world_node
	g.flags.chapter3_previous[g.route]=g.previous_world_node
	g.route="celica" if g.route=="alm" else "alm";g.party=g.parties[g.route].duplicate()
	g.world_node=int(g.route_positions[g.route]);g.previous_world_node=int(g.flags.chapter3_previous[g.route])
	_reset(g,stage_for_node(g,g.world_node) if stage_for_node(g,g.world_node)>0 else 303 if g.route=="alm" else 306)
	g.mode="world";g.hub_record=room_for(g);g.flags.world_previous=g.previous_world_node
	return true

static func stage_for_node(g,node: int) -> int:
	var west={6:301,7:302,8:303,35:311};var east={6:304,24:305,25:306,36:312}
	return int((west if g.route=="alm" else east).get(node,0))

static func allowed_nodes(g) -> Array[int]:
	var result: Array[int]=[6]
	if not g.flags.get("D32_done",false):return result
	if g.route=="alm":
		result.append(7)
		if g.stage_cleared(302) and g.flags.get("M32_confirmed",false):result.append(8)
		if g.flags.get("S31_invited",false) and (not g.flags.get("chapter3_complete",false) or g.stage_cleared(311)):result.append(35)
	else:
		result.append(24)
		if g.stage_cleared(305) and g.flags.get("F32_confirmed",false):result.append(25)
		if g.flags.get("S32_invited",false) and (not g.flags.get("chapter3_complete",false) or g.stage_cleared(312)):result.append(36)
	if g.stage_cleared(303) and g.stage_cleared(306) and g.flags.get("M33_confirmed",false) and g.flags.get("F33_confirmed",false):result.append(9)
	return result

static func room_for(g) -> String:
	return str({6:"H31",7:"H32",8:"H33",24:"H34",25:"H35",35:"H36",36:"H37",9:"H10"}.get(g.world_node,"H31"))

static func transfer_supply(g,index: int) -> Dictionary:
	if g.chapter not in [3,4] or g.mode!="hub" or g.hub_record!="H10" or not g.flags.get("D33_done",false) or int(g.route_positions.alm)!=9 or int(g.route_positions.celica)!=9:
		return {"valid":false,"reason":"两队都到会合营站谈过后，才能交换物品"}
	var other="alm" if g.route=="celica" else "celica"
	if index<0 or index>=g.convoy[other].size() or g.convoy[g.route].size()>=40:return {"valid":false,"reason":"物品已取走，或本队行囊已满"}
	var previous=g.convoy.duplicate(true);var item=int(g.convoy[other][index])
	g.convoy[other].remove_at(index);g.convoy[g.route].append(item)
	if not g.save_game():
		g.convoy=previous;return {"valid":false,"reason":"保存失败，物品仍留在原队"}
	return {"valid":true,"item_id":item}

static func initialize(g) -> void:
	if g.stage_id<300:return
	g.flags.quest.transport_index=0;g.flags.quest.transport_stopped=false;g.flags.quest.german_decision=""

# Active saves keep their original map geometry. Retire only the old escort
# actors and apply the new commands to those maps, including retry/rewind actors.
static func restore_story_objectives(g) -> void:
	var current:Dictionary=g.stages[g.stage_id]
	if g.stage_id==204 and not g.battle_data.get("beacon_retake",false):
		current=g.SaveValidation.campaign_stage(g,204,"0.10.6-ch2")
	if not current.has("objective_revision"):return
	var retired:Array=current.get("retired_npcs",[])
	var groups=[g.units,g.battle_data.get("npc_units",[])]
	if int(g.battle_start_snapshot.get("stage_id",0))==g.stage_id:groups.append(g.battle_start_snapshot.get("units",[]))
	if int(g.battle_rewind.get("stage",0))==g.stage_id:
		for start in g.battle_rewind.get("starts",[]):groups.append(start.units)
	for units in groups:
		for i in range(units.size()-1,-1,-1):
			if units[i].id in retired:units.remove_at(i)
			elif units[i].id=="transport_cart":units[i].name_zh="修塔工具车"
	if g.selected_id in retired:g.selected_id=""
	if not g.battle_data.has("objective_revision"):
		for field in ["goal","before","during","after","tactical_notes","name_zh"]:
			g.battle_data[field]=current[field]
		for updated in current.objects:
			var found=false
			for obj in g.battle_data.objects:
				if obj.id!=updated.id:continue
				found=true
				for field in ["label","kind","completed_label","optional","name_zh","sprite","open_sprite_path","persistent_visual","unlock_units"]:
					if updated.has(field):obj[field]=updated[field]
				break
			if not found and updated.id=="port_order":
				var order=updated.duplicate(true)
				for enemy in g.battle_data.enemies:
					if enemy.id==g.battle_data.boss_id:
						order.position=enemy.position.duplicate()
						order.erase("approach");break
				g.battle_data.objects.append(order)
	for event in g.story_events:
		var key=str(event.get("key",""))
		if key in ["F43-ORDER","F43-TIKO-RESCUE"]:event.pages=[]
		elif key.begins_with(str(current.code)+"-") or key.begins_with("old_unit:"):
			event.pages=preload("res://core/late_battle_dialogue.gd").resolve(g,event.get("pages",[]),key)
	g.story_events=g.story_events.filter(func(e):return e.get("key","") not in ["F43-ORDER","F43-TIKO-RESCUE"])

static func before_lines(g) -> String:
	return str(g.battle_data.before)

static func lines(g,text: String,key: String="") -> void:
	var pages=[]
	var replacements={"蕾娜":"城外军官","达恩":"居民","奥托":"工匠","兰斯":"运输工","米蕾":"船医","莉莎":"艾琳","卡洛":"船团护卫","罗恩":"舵手","希雅":"留守骑士"}
	for fragment in text.split("／"):
		var parts=fragment.split("：",true,1)
		var who=str(parts[0]);var line=str(parts[1]) if parts.size()>1 else ""
		if who.contains("或"):
			var names=who.split("或");who=names[0] if g.speaker_alive(names[0]) else names[-1]
		elif not g.speaker_alive(who):who=replacements.get(who,"旁白")
		pages.append({"speaker":who,"text":line})
	g.queue_pages(pages,key)

static func held_captive(g,u: Dictionary) -> bool:
	return g.stage_id>=300 and bool(u.get("neutral",false)) and bool(u.get("locked",false))

static func ai_action(g,u: Dictionary) -> Dictionary:
	if u.get("quest_kind","")=="transport":return {"destination":g.pos(u),"target":""}
	if u.get("quest_kind","")=="guide":
		return g._safe_escort_move(u,Vector2i(g.battle_data.exit[0],g.battle_data.exit[1]))
	return {}

static func _distance(a: Vector2i,b: Vector2i) -> int:return absi(a.x-b.x)+absi(a.y-b.y)
static func alive(g,id: String) -> bool:
	var u=g.find_unit(id);return not u.is_empty() and int(u.hp)>0
static func done(g,id: String) -> bool:return bool(g.flags.quest.objects.get(id,false))
static func boss_down(g) -> bool:
	var u=g.find_unit(str(g.battle_data.boss_id));return not u.is_empty() and (int(u.hp)<=0 or bool(u.get("surrendered",false)))

static func after_wait(g,u: Dictionary) -> void:
	if g.stage_id==305 and u.id=="eileen" and _distance(g.pos(u),Vector2i(14,12))<=3:
		lines(g,"艾琳：井后面有条小路，能绕到北关。","F32-MID")

static func hero_at_exit(g,id:String) -> bool:
	var u=g.find_unit(id)
	var exit=g.battle_data.exit
	return not u.is_empty() and int(u.hp)>0 and g.pos(u)==Vector2i(exit[0],exit[1])

static func extra_interactions(g,u: Dictionary) -> Array:
	var result=[]
	if g.stage_id==303 and boss_down(g) and alive(g,"german") and str(g.flags.quest.german_decision).is_empty():
		if _distance(g.pos(u),g.pos(g.find_unit("german")))==1:
			result.append({"id":"german_accept","kind":"surrender","label":"接纳格曼投降"})
			result.append({"id":"german_disarm","kind":"surrender","label":"只解除格曼武装"})
	if g.stage_id==311 and u.id=="lena" and not g.flags.quest.get("seal_witness",false):
		for enemy in g.living("enemy"):
			if not enemy.get("objective_boss",false) and int(enemy.class_id)==6 and _distance(g.pos(u),g.pos(enemy))==1:result.append({"id":"old_unit:"+str(enemy.id),"kind":"surrender","label":"劝旧部放下武器"})
	return result

static func interact(g,id: String) -> void:
	if id.begins_with("german_"):
		var u=g.find_unit("german");u.side="neutral";u.surrendered=true;u.no_counter=true
		g.flags.quest.german_decision="accepted" if id=="german_accept" else "disarmed"
		lines(g,"格曼：我愿放下武器。工房的人不该再被带走。／胡纳普：先把押送记录交出来。接受投降，不等于免去责任。","M33-SURRENDER");return
	if id.begins_with("old_unit:"):
		# 演出 S31：旧部当面认出押送单，别提前画他交还军印。西房取印可在作证前，也可在作证后。
		var u=g.find_unit(id.substr(9));u.side="neutral";u.surrendered=true;u.no_counter=true
		g.flags.quest.seal_witness=true
		lines(g,"蕾娜：看看落款。那天我已经不在军中了。／旧部：送印的是我。我跟你回村，当面认。",id);return
	for o in g.battle_data.objects:
		if str(o.id)!=id:continue
		g.flags.quest.objects[id]=true;g.ChapterTwo.open_object(g,o)
		match id:
			# 演出 F31：船匠在南院只取到舵柄。船牌在北院，未取时不能画在船上。
			"mooring":lines(g,"船匠：是头船的舵柄！我给马丁送回去。","F31-MID")
			"court":lines(g,"达恩或居民：这里的人，刚才还在给我们送花。／胡纳普：先走西门。我们挡住追兵。","M31-MID")
			"station_w","station_n":lines(g,"工匠：运输站已被截住，车停下来了。沿海石堡还在收我们的工具。","M32-MID")
			"cart_release":
				# 演出 M32：从长箱盖板下取出上趟的回执，尺仍在箱里。此时运输站未必已换旗。
				g.find_unit("transport_cart").locked=false
				lines(g,"工匠：量尺还在。箱盖里有一张收货单，签收的是沿海石堡。","M32-RELEASE")
			# 演出 F33：开工房时接上仪表，中央阵台也已稳定才让指针停稳。记录室只抄读数，记载怎样改用村里装置的几页不见了。
			"workers_gate":lines(g,"术士：不要强拆中央的阵。断裂以前，各地会互相调节；现在的庇护被集中送往神幕。","F33-MID")
			"regulation_record":lines(g,"艾琳：先复制调节记录。还需要观测数据，才能知道怎样安全停用。","F33-RECORD")
			"civilian_barrack":lines(g,"医者：诺娅的弟弟还活着，先把他交给照护处。" if alive(g,"noya_brother") else "医者：我们没能救下诺娅的弟弟。他的姓名会单独记在名单上。","S32-BROTHER")
		return

static func after_phase(g) -> void:
	if g.stage_id!=302 or g.phase!="player" or g.turn<=5:return
	var q: Dictionary=g.flags.quest;var cart=g.find_unit("transport_cart")
	q.transport_stopped=done(g,"station_w") or done(g,"station_n") or done(g,"cart_release")
	if q.transport_stopped:return
	var path: Array=g.battle_data.transport_path;var next=mini(int(q.transport_index)+1,path.size()-1);var p=Vector2i(path[next][0],path[next][1])
	if not g.unit_at(p).is_empty():return
	q.transport_index=next;cart.position=path[next].duplicate()
	for o in g.battle_data.objects:
		if o.get("follows_unit","")=="transport_cart":o.position=cart.position.duplicate()
	if next==path.size()-1:g._fail("装着量尺的车已经驶出北口")

static func check_outcome(g) -> String:
	if g.battle_outcome=="defeat":return g.battle_outcome
	for id in ["hunapu","eileen"]:
		var u=g.find_unit(id)
		if not u.is_empty() and int(u.hp)<=0:return g._fail(str(u.name_zh)+"濒死，无法继续作战")
	var q: Dictionary=g.flags.quest;var ready=false
	match g.stage_id:
		301:
			if not alive(g,"detained0") or not alive(g,"detained1"):return g._fail("被扣在院里的居民有人遇难了")
			ready=done(g,"court") and q.evacuated.has("detained0") and q.evacuated.has("detained1")
		302:
			if not alive(g,"transport_cart"):return g._fail("工具车被毁，量尺和收货的回执都丢了")
			ready=(done(g,"station_w") or done(g,"station_n")) and done(g,"cart_release")
		303:
			var german=g.find_unit("german")
			if boss_down(g) and alive(g,"german") and not german.get("offering_surrender",false):
				german.offering_surrender=true;german.no_counter=true
				lines(g,"格曼：堡主已败。我愿意投降，请到工房前听我说。","M33-OFFER")
			ready=done(g,"dock_control") and done(g,"workshop") and (not alive(g,"german") or not str(q.german_decision).is_empty())
		304:ready=done(g,"ship_lock") and done(g,"mooring") and hero_at_exit(g,"eileen")
		305:
			if done(g,"guide_notes") and hero_at_exit(g,"eileen"):
				g.battle_outcome="victory";return g.battle_outcome
			ready=done(g,"salt_barrier")
		306:ready=done(g,"workers_gate") and done(g,"regulation_record") and done(g,"control_array")
		311:
			if done(g,"family_w") and q.get("seal_witness",false):
				g.battle_outcome="victory";return g.battle_outcome
			ready=done(g,"family_w") and done(g,"family_e")
		312:ready=done(g,"mage_barrack")
	if ready and boss_down(g):g.battle_outcome="victory"
	return g.battle_outcome

static func on_victory(g) -> void:
	g.flags["clear_"+str(g.battle_data.code)]=true
	match g.stage_id:
		303:g.flags.chapter3_recruits.german=alive(g,"german") and g.flags.quest.german_decision=="accepted"
		305:g.flags.salt_papers="copy" if done(g,"guide_notes") and hero_at_exit(g,"eileen") else "original"
		311:g.flags.s31_evidence="witness" if g.flags.quest.get("seal_witness",false) else "counterfoil"
		312:
			g.flags.chapter3_recruits.noya=alive(g,"noya");g.flags.noya_brother_survived=alive(g,"noya_brother")
			for obj in g.battle_data.objects:
				if obj.id=="civilian_barrack":g.ChapterTwo.open_object(g,obj)
	lines(g,str(g.battle_data.after),str(g.battle_data.code)+"-END")

static func status(g) -> Array[String]:
	var result: Array[String]=[str(g.battle_data.goal)]
	var q: Dictionary=g.flags.quest
	match g.stage_id:
		301:
			var arrived=["detained0","detained1"].filter(func(id):return q.evacuated.has(id)).size()
			result.append(["两组居民都还没到西门。西门就在地图左边的绿旗处。","一组居民已到西门。把另一组也送到绿旗处。","两组居民都已到达西门。"][arrived])
		302:
			if done(g,"station_w") or done(g,"station_n"):
				result.append("运输站已占领，车停下来了。" if done(g,"cart_release") else "运输站已占领。走到工具车旁，打开车锁。")
			elif done(g,"cart_release"):
				result.append("车锁已打开。再去占领西边或北边的一座运输站。")
			else:
				result.append("从第 6 回合起，每次轮到我方行动前，工具车会往北走一格。先占领一座运输站，或到车旁开锁，都能把车拦下来。")
		303:
			if not alive(g,"german"):result.append("格曼已倒下，不用再去找他。")
			elif q.german_decision=="accepted":result.append("格曼已投降。战后可以请他同行。")
			elif q.german_decision=="disarmed":result.append("格曼已交出武器，留在沿海石堡。")
			else:result.append("击败堡主后，走到格曼身旁。可以接受他投降，也可以只收走他的武器。要请他同行，须接受他投降。")
		304:result.append("艾琳已回到西南船口。" if hero_at_exit(g,"eileen") else "船牌和舵柄可以分头去拿。最后让艾琳站在西南船口。")
		305:
			if done(g,"guide_notes"):result.append("艾琳已拿到交货单的抄本。让她走到东北出口，就能绕过守军。")
			elif done(g,"salt_barrier"):result.append("东关的路障已移开。击败封路神官就能拿到交货单的正本。")
			else:result.append("想绕过守军，就让艾琳亲自去南边取交货单的抄本。要拿正本，得走东关。")
		306:result.append("工房的仪表和中央阵台都要接通。两处都办好后，去西北记录室抄下读数。")
		311:
			if q.get("seal_witness",false):result.append("已有旧部答应作证。拿到西屋的军印就能离开，不必再打狱卒首领。")
			elif alive(g,"lena"):result.append("让蕾娜走到一名枪兵身旁，劝他放下武器、回村作证。狱卒首领不会答应。")
			else:result.append("蕾娜不在场。取回西屋的军印和东屋的押送底册，再击败狱卒首领。")
		312:result.append("东营的门已打开。" if done(g,"civilian_barrack") else "可先到东营开门，查看诺娅弟弟的情况。取回西营的航线册并击败营长后，医者也会去东营。")
	for o in g.battle_data.objects:
		if not o.get("optional",false):result.append(str(o.label)+("：已完成" if done(g,str(o.id)) else "：未完成"))
	return result
