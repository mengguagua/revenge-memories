extends RefCounted
## Read-only story projection. Completed dialogue is recorded after its final
## page, before callbacks. Flags travel with checkpoints and tactical rewind.
const KEY="story_memories"
const PATH="res://data/story_memories.json"
const REDACTED="[尚未亲历的片段]"
static var cache:Dictionary={}
static func data()->Dictionary:
	if cache.is_empty():cache=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return cache
static func archive(g)->Dictionary:
	var value=g.flags.get(KEY,{})
	return value if value is Dictionary and value.get("schema",0)==1 else {}
static func ensure(g)->Dictionary:
	if archive(g).is_empty():g.flags[KEY]={"schema":1,"records":{},"reading":{}}
	return g.flags[KEY]
static func context(ui,return_view:String,callback:String)->Dictionary:
	return {"chapter":ui.game.chapter,"route":ui.game.route,"stage":ui.game.stage_id,
		"room":ui.game.hub_record,"return":return_view,"callback":callback}
static func entry_code(g,c:Dictionary)->String:
	var callback=str(c.get("callback",""));var room=str(c.get("room",""))
	if c.get("return","")=="ending":return "END"
	if callback=="d00_next" or room=="P00":return "D00"
	if callback=="third_prologue":return "D31"
	if callback=="third_reunion":return "H10"
	if callback=="third_council":return "H30"
	if c.get("return","") in ["battle","combat","victory","defeat","m15_scene"]:
		return str(g.campaign.stages.get(str(c.get("stage",0)),{}).get("code",""))
	var hubs={"H01":"H01","H02":"M12","H03":"M13","H04":"H04","H05":"M14","H06":"H09","H07":"M11","H08":"S11","H09":"S12",
		"H21":"H21","H22":"F21","H23":"F22","H24":"F23","H25":"F24","H26":"F25","H27":"F26",
		"H30":"D31","H31":"H10","H32":"M32","H33":"M33","H34":"F32","H35":"F33","H36":"S31","H37":"S32","H10":"H30",
		"H41":"M41","H42":"M42","H43":"M43","H44":"M44","H45":"F41","H46":"F42","H47":"F43","H48":"H50","H49":"S41","H50":"S42",
		"H51":"M51","H52":"M52","H53":"F51","H54":"F52","H55":"J53","H56":"S51"}
	return str(hubs.get(room,g.campaign.stages.get(str(c.get("stage",0)),{}).get("code","H01")))
static func record(g,pages:Array,c:Dictionary)->bool:
	var normalized=[]
	for page in pages:
		var text=str(page.get("text","")).replace("\n","").strip_edges()
		if text.is_empty() or str(page.get("speaker","")) in ["提示","界面提示","战场提示"]:continue
		var speaker=str(page.get("speaker","旁白"))
		if not normalized.is_empty() and normalized[-1].speaker==speaker:normalized[-1].text+=text
		else:normalized.append({"speaker":speaker,"text":text})
	if normalized.is_empty():return false
	var code=entry_code(g,c)
	var identity=JSON.stringify([code,c.get("callback",""),normalized]).sha256_text()
	var a=ensure(g)
	if a.records.has(identity):return false
	a.records[identity]={"code":code,"context":c.duplicate(true),"pages":normalized,"order":a.records.size()}
	return true
static func records(g,e:Dictionary)->Array:
	var result=[];var person=str(e.get("person",""))
	for r in archive(g).get("records",{}).values():
		if (e.category!="background" and r.get("code","")==e.code) or (not person.is_empty() and r.get("pages",[]).any(func(p):return p.speaker==person or str(p.text).contains(person))):result.append(r)
	result.sort_custom(func(a,b):return int(a.order)<int(b.order))
	return result
static func completed(g,e:Dictionary)->bool:
	if int(e.get("stage",0))>0:return g.stage_cleared(int(e.stage))
	var flag=str(e.get("flag",""))
	return not flag.is_empty() and bool(g.flags.get(flag,false))
static func knows(g,gate,e:Dictionary={})->bool:
	# Completion callbacks, rather than queued scene/seen flags, own new facts.
	# Structured conditions keep optional testimony and mutually exclusive results
	# separate while retaining the original string gates in existing content.
	if gate is String:
		if gate=="completed":return completed(g,e)
		if gate=="unlocked":return unlocked(g,e)
		return bool(g.flags.get(gate,false))
	if not gate is Dictionary:return false
	if gate.has("all"):return gate.all.all(func(v):return knows(g,v,e))
	if gate.has("any"):return gate.any.any(func(v):return knows(g,v,e))
	if gate.has("not"):return not knows(g,gate["not"],e)
	if gate.has("stage"):return g.stage_cleared(int(gate.stage))
	if gate.has("flag"):
		return g.flags.get(str(gate.flag),null)==gate.value if gate.has("value") else bool(g.flags.get(str(gate.flag),false))
	if gate.has("record"):
		var proof:Dictionary=gate.record
		for r in archive(g).get("records",{}).values():
			if proof.has("code") and r.get("code","")!=proof.code:continue
			if proof.has("callback") and r.context.get("callback","")!=proof.callback:continue
			if proof.has("text") and not r.pages.any(func(p):return str(p.text).contains(str(proof.text))):continue
			return true
	return false
static func unlocked(g,e:Dictionary)->bool:
	if e.category!="background":return completed(g,e) or not records(g,e).is_empty()
	if e.has("unlock_gate"):return knows(g,e.unlock_gate,e)
	var person=str(e.get("person",""));var character=str(e.get("character",""))
	if not character.is_empty() and g.roster.has(character):return true
	if not person.is_empty():
		if not records(g,e).is_empty():return true
		# Only facts supported by old checkpoints; never infer optional meetings.
		var encounters={"凯尔":"village_ready","薇娅":"east_departure_ready","马丁":"east_departure_ready","科兰":105,"裴萨":205,"赫兰":"cooperation_done","雷蒙":501,"乌库布·卡基":"prologue_done","玛尔塔":405,"维瑟":408,"缇可":306,"普罗米修斯":408,"萨弥":406}
		var proof=encounters.get(person,"")
		return g.stage_cleared(proof) if proof is int else bool(g.flags.get(proof,false)) if not str(proof).is_empty() else false
	var gate=e.get("gate",{})
	if gate.has("chapter"):return g.chapter>=int(gate.chapter)
	if gate.has("stage"):return g.stage_cleared(int(gate.stage))
	if gate.has("flag"):return bool(g.flags.get(gate.flag,false))
	return false
static func paragraphs(g,e:Dictionary)->Array:
	if not unlocked(g,e):return []
	var result=[];var done=completed(g,e);var summary=str(e.get("summary",""))
	if e.has("narrative"):
		for part in e.narrative:
			var branch:Dictionary=part.get("branch",{})
			if not branch.is_empty():
				var resolved=g.flags.has(branch.flag) or knows(g,branch.get("resolved_when",{}),e)
				if resolved and g.flags.get(branch.flag,false)!=branch.value:continue
			var known=knows(g,part.get("gate","completed"),e)
			if known:result.append(str(part.text))
			elif result.is_empty() or result[-1]!=REDACTED:result.append(REDACTED)
	elif (done or e.category=="background") and not summary.is_empty():result.append_array(summary.split("\n\n",false))
	var character=str(e.get("character",""))
	if e.category=="background" and not character.is_empty() and g.roster.has(character):
		var unit:Dictionary=g.roster[character]
		if unit.get("dead",false):result.append("本次旅程："+str(e.person)+"已经遇难。")
		elif g.is_dying(unit):result.append("本次旅程："+str(e.person)+"重伤后留在队中疗养。")
		elif g.parties.alm.has(character) or g.parties.celica.has(character):result.append("本次旅程："+str(e.person)+"已加入远征队。")
	if e.code=="F44" and done:
		match str(g.flags.get("prometheus_outcome","")):
			"maintenance":result.append("本次结果：普罗米修斯接受维护，保留记忆。医者留下照看病房，工匠照管水泵和照明。")
			"destroyed":result.append("本次结果：普罗米修斯已经毁坏，无法再唤醒。一位医者随船离开，其余人留下照看病房。")
	var rows=records(g,e)
	if not e.has("narrative") and e.category!="main" and not rows.is_empty():
		result.append("亲历对话")
		for r in rows:
			for p in r.pages:
				result.append(str(p.text) if p.speaker in ["","旁白","叙述"] else str(p.speaker)+"：“"+str(p.text)+"”")
	if e.code=="END" and g.flags.get("ending_done",false):
		for p in g.flags.get("ending_pages",[]):result.append(str(p.title)+"\n"+str(p.text))
	# Character endings use the actual frozen ending, never a newly evaluated branch.
	if e.category=="background" and not str(e.get("person","")).is_empty() and g.flags.get("ending_done",false):
		for p in g.flags.get("ending_pages",[]):
			if p.title==e.person:result.append(str(p.text))
	return result
static func reading(g)->Dictionary:return archive(g).get("reading",{}).duplicate(true)
static func remember(g,id:String,page:int,category:String,anchor:int=-1)->void:
	ensure(g).reading={"id":id,"page":maxi(0,page),"category":category}
	if anchor>=0:g.flags[KEY].reading.anchor=anchor
static func valid(value)->bool:
	if not value is Dictionary or value.get("schema",0)!=1:return false
	if not value.get("records") is Dictionary or not value.get("reading") is Dictionary:return false
	for key in value.records:
		var r=value.records[key]
		if not key is String or key.length()!=64 or not r is Dictionary:return false
		if not r.get("code") is String or not r.get("context") is Dictionary or not r.get("pages") is Array:return false
		if typeof(r.get("order")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(r.order)) or float(r.order)<0:return false
		for p in r.pages:
			if not p is Dictionary or not p.get("speaker") is String or not p.get("text") is String:return false
	var mark=value.reading
	if not mark.is_empty():
		if not mark.get("id") is String or mark.get("category") not in ["main","side","background"]:return false
		if typeof(mark.get("page")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(mark.page)) or float(mark.page)<0:return false
		if mark.has("anchor") and (typeof(mark.anchor) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(mark.anchor)) or float(mark.anchor)<0):return false
	return true
