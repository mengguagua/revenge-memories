extends RefCounted
const PostbattleNpcs=preload("res://core/postbattle_npcs.gd")
## Campaign identities and regional uniforms, separate from inherited FE2 IDs.
const STORY_FACES := {
	"雷蒙":"raymond","玛尔塔":"marta","维瑟":"viser","萨弥":"sami",
	"赫兰":"herlan","科兰":"korlan","裴萨":"pesa","乌库布·卡基":"vucub",
}
const ACTOR_FACES := {
	"M12_boss":"m12_commander","M15_boss":"korlan","F24_boss":"west_armored","F25_boss":"pesa",
	"prisoners_0":"old_sailor","sailors1":"harbor_pilot",
}
const MILITARY_SPEAKERS := [
	"教团守卫","教团兵","教团守军","护日军士兵","指挥官","士兵","守军","焚毁兵","投降兵",
	"斥候","甲板护卫","船团护卫","留守骑士","受伤护卫","跟随的护卫","码头守卫","守卫",
	"城外军官","扣船队长","护送长","狱卒首领","封路指挥官","传令兵","守灯兵","清洗队长",
	"教堂骑士","前庭斥候","书库守卫","守卫长","巡逻士兵","伤兵","旧部","旧同袍",
]
static var cache: Dictionary={}
static func data() -> Dictionary:
	if cache.is_empty():cache=JSON.parse_string(FileAccess.get_file_as_string("res://data/portraits.json"))
	return cache
static func entry(key: String) -> Dictionary:
	var requested:Dictionary=data().assets.get(key,{})
	for candidate in [key,str(requested.get("fallback_key","")),"civilian_west"]:
		var row:Dictionary=data().assets.get(candidate,{})
		var path=str(row.get("path",""))
		if not path.is_empty() and not path.begins_with("res://assets/original/") and ResourceLoader.exists(path):
			return {"path":path,"size":[48,48],"key":candidate,"campaign_fallback":candidate!=key}
	return {}

static func phase_key(game, id: String) -> String:
	if id=="hunapu":
		if game.hub_record=="P00" or game.chapter>=3:return "hunapu_present"
		return "hunapu_victory" if game.flags.get("korlan_defeated",false) else "hunapu_memory"
	if id=="eileen":
		if game.hub_record=="P00" or game.chapter>=3:return "eileen_present"
		return "eileen_chart" if game.flags.get("sea_chart_collected",false) else "eileen_departure"
	return id
static func unit(game, actor: Dictionary) -> Dictionary:
	if bool(actor.get("phantom",false)):
		var path="res://assets/phantom-portraits-20261113/class-%d.png"%int(actor.get("class_id",0))
		return {"path":path,"size":[48,48],"key":"phantom_class_"+str(actor.class_id)} if ResourceLoader.exists(path) else {}
	if bool(actor.get("campaign_final_boss",false)):return entry("vucub")
	var id=str(actor.get("id",""))
	if game.characters.has(id):return entry(phase_key(game,id))
	if ACTOR_FACES.has(id):return entry(ACTOR_FACES[id])
	var label := str(actor.get("name_zh",""))
	if STORY_FACES.has(label):return entry(STORY_FACES[label])
	if actor.get("side","")=="enemy" and int(actor.get("class_id",0))==17:
		return {"path":"res://assets/monster-portraits-20261117/bonewalker.png","size":[48,48],"key":"enemy_body_17"}
	if actor.get("side","")=="enemy" and int(actor.get("class_id",0)) in [3,5,17,18]:
		var cid=int(actor.class_id)
		var path="res://assets/innate-enemies-20261023/class-%d-portrait.png"%cid
		if ResourceLoader.exists(path):return {"path":path,"size":[48,48],"key":"enemy_body_"+str(cid)}
	var region="west" if game.route=="alm" else "east"
	if actor.get("neutral",false) or actor.side in ["neutral","evacuated"]:
		if actor.get("quest_kind","") in ["sailor","ship"]:return entry("old_sailor" if id=="old_sailor" else "sailor")
		return entry("civilian_"+region)
	if actor.get("class","")=="gargoyle":return entry("gargoyle")
	if actor.get("class","")=="revenant":return entry("revenant")
	var cid=int(actor.get("class_id",6));var role="infantry"
	if cid in [12,13,20]:role="archer"
	elif cid in [1,3,4,5,7]:role="cavalry"
	elif cid in [2,22]:role="armored"
	elif cid in [8,9,10,14]:role="mercenary"
	elif cid in [11,15,16,17,18,19]:role="mage"
	return entry(region+"_"+role)
static func dialogue_emotion(page: Dictionary) -> String:
	if str(page.get("speaker",""))!="胡纳普":return ""
	if not str(page.get("emotion","")).is_empty():return str(page.emotion)
	# Exact authored dialogue lookup also supports active pages in older saves.
	var text=str(page.get("text","")).replace("\n","")
	return str(data().get("dialogue_emotions",{}).get(text,""))
static func speaker(game, name: String, emotion: String="") -> Dictionary:
	# 广场守卫属于西岸教团，艾琳从东线抵达时也穿同一身重甲。
	if name=="教团守卫" and game.hub_record in ["P00","H27"]:return entry("west_armored")
	if name=="费恩":return entry("old_sailor")
	if name in ["罗恩","持弓的渔民","持弓的人"]:return entry("roan")
	if name=="女骑士":return entry("shia")
	if name in ["守灯骑士","留守骑士"] and game.chapter==2:return entry("lighthouse_knight")
	if name=="潮狩军士兵":return entry("east_infantry")
	if name=="海灯岛防卫首领":return entry("west_armored")
	if name=="军港引航者":return entry("harbor_pilot")
	if name in ["引航者","囚犯"] and game.stage_id==205 and game.hub_record!="H23":return entry("harbor_pilot")
	if name in ["引航者","获救的引航者"]:return entry("rescued_pilot")
	if name=="幸存者" and game.stage_id==212:return entry("sailor")
	if name=="薇娅的舵手":return entry("old_sailor")
	if name == "舰队首领" and game.stage_id == 202:
		var commander = game.find_unit("F22_boss")
		if not commander.is_empty():return unit(game, commander)
	if name=="普罗米修斯":
		var current=game.find_unit(str(game.battle_data.get("boss_id","")))
		if game.Mechanical.is_prometheus(current):return {"path":preload("res://core/mechanical_art.gd").portrait(current),"key":"prometheus"}
	if name=="独眼傀儡七号":name="缇可"
	if name in ["缇可","普罗米修斯"]:
		var actor={"class_id":27 if name=="缇可" else 29,"mechanical_model":"cyclops" if name=="缇可" else "prometheus","unit_kind":"mechanical_puppet"}
		preload("res://core/mechanical_puppets.gd").prepare(actor)
		return {"path":preload("res://core/mechanical_art.gd").portrait(actor),"key":str(actor.mechanical_model)}
	if name=="指挥官" and int(game.stage_id)==102:return entry("m12_commander")
	var npc=PostbattleNpcs.portrait(game,name)
	if not npc.is_empty():return npc
	for id in game.characters:
		if str(game.characters[id].name_zh)==name:
			var key=phase_key(game,id)
			if id=="hunapu" and not emotion.is_empty():
				var expressive=entry(key+"_"+emotion)
				if not expressive.is_empty():return expressive
			return entry(key)
	if STORY_FACES.has(name):return entry(STORY_FACES[name])
	# An officer may speak by title. Prefer the battle actor's face over that
	# theater's civilian fallback whenever the authored identity is available.
	if game.mode in ["battle","victory","defeat"]:
		var actor_name := "祭所守卫长" if game.stage_id==503 and name=="守卫长" else name
		for actor in game.units:
			if actor.get("side","")=="enemy" and actor.get("name_zh","")==actor_name:return unit(game,actor)
	var direct={"老人":"bell_clerk","老工匠":"fort_artisan","船主":"island_shipowner","旧船员":"old_sailor","渔村长者":"island_elder","学舍导师":"scholar","马丁":"sailor","船长":"sailor","舵手":"sailor","固定舵手":"sailor","船员":"sailor","求救船员":"sailor","守灯人":"sailor","矿工":"miner","洞民":"miner","铁骑统领":"west_cavalry"}
	if direct.has(name):return entry(direct[name])
	var region="east" if game.route=="celica" else "west"
	if name in ["医者","岛上医者","岛内医者","地方医者","留守医者","船团医者","照护者","医师","船医"]:return entry("medic_"+region)
	if name in ["管理员","仓吏","记录员","文书","账房","仓库管理员","记录官","军械官","盐商","保管人"]:return entry("administrator_"+region)
	if name=="传令兵" and game.chapter>=3:return entry("capital_courier")
	if name in MILITARY_SPEAKERS:return entry(region+"_infantry")
	if name in ["神官","封路神官","控制神官"]:return entry(region+"_mage")
	if name in ["术士","技术员","地方技术员"]:return entry("scholar")
	if name in ["船家","船民","守船人"]:return entry("rescued_pilot")
	if name in ["船匠","工匠","守站工匠","固定工匠","另一位工匠","守桥工","工班","运输工","运输人员","车夫"]:return entry("miner")
	if name in ["信使","船团信使"]:return entry(region+"_infantry")
	return entry("civilian_"+region)
static func source(game, source_id: int) -> Dictionary:
	for id in game.characters:
		if int(game.characters[id].character_id)==source_id:return entry(phase_key(game,id))
	return {}
