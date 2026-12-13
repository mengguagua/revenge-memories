extends RefCounted
## 场景、小标题前缀、互斥组、原稿中从哪句开始换图（从 0 起算）。
## 先用原稿建立索引，再对已经选好分支的整句配图。分页、读档都沿用同一张图。
const Dialogue = preload("res://core/late_dialogue.gd")
const ROOT := "res://assets/late-story/"
const SHOTS := [
	["F26","开场",0,{0:"fish",3:"chart",6:"channel",10:"gangplank",12:"channel"}],
	["F26","开场",1,{0:"channel"}], ["F26","开场",2,{0:"channel"}],
	["F26","胜利",0,{0:"port",7:"notice"}],
	["H27","广场",0,{0:"port"}],
	["H27","D26",0,{0:"port",1:""}],
	["H27","D26",1,{0:"seal",1:"appeal",2:"tow",5:"appeal",7:"knot"}],
	# 不抢序章的伸手停点。神开口才切到显影。
	["H30","D31",0,{3:"vision",7:"daylight",9:"vision",14:"fish",15:"vision",18:"",21:"carts"}],
	["M31","开场",0,{0:"carts"}], ["M31","开场",1,{0:"carts"}],
	["F31","开场",0,{0:"port",3:"tiller",7:"port"}],
	["F31","胜利",0,{0:"port"}],
	["H31","D32",0,{0:"scales",2:"reunion",7:"islands",9:"reunion",12:"",16:"reunion",20:"plans"}],
	["M32","开场",0,{0:"tools"}], ["M32","战中交互",1,{0:"ruler"}],
	["H32","清点",0,{0:"ruler"}], ["H32","山村",0,{0:"forgery"}],
	["S31","开场",0,{0:"forgery"}], ["S31","开场",1,{0:"forgery"}],
	["H36","村里",0,{0:"archive"}], ["H36","村里",1,{0:"archive"}],
	["M33","开场",0,{0:"tools",2:""}], ["M33","胜利",0,{0:"ruler"}],
	["H33","确认",0,{0:"ruler",4:"artisan",9:"archive",11:"artisan",16:"plans"}],
	["F32","开场",0,{0:"market"}], ["F32","胜利",0,{0:"market"}],
	["H34","盐商",0,{0:"market"}], ["H34","盐商",1,{0:"market"}],
	["H34","盐原",0,{0:"market",1:"islands"}],
	["S32","开场",0,{0:"prison",7:""}],
	["H37","诺娅：",0,{0:"islands"}],
	["F33","开场",0,{0:"meter"}], ["F33","战中交互",1,{0:"meter"}],
	["F33","医舍",0,{0:"tico"}],
	["H35","确认",0,{0:"meter",2:"archive",5:"clasp",10:"archive"}],
	["H35","确认",1,{7:"tico",9:"plans"}],
	["H10","D33",0,{0:"channel",3:"council",5:"plans",9:"council",13:"plans",14:"council",18:""}],
	["H10","D33",4,{0:"plans"}],
	["M41","开场",0,{0:"seed"}], ["M41","胜利",0,{0:"seed"}],
	["H41","交还",0,{0:"seed"}], ["H41","交还",1,{0:"seed"}],
	["S41","开场",0,{1:"witness"}],
	["S41","战中交互",0,{0:"register"}], ["H49","名册",1,{0:"register"}],
	["M42","开场",0,{0:"transit",2:""}],
	["M43","开场",0,{0:"tower"}], ["M43","开场",1,{0:"tower"}],
	["H43","等待",0,{0:"tower"}],
	["H43","等待",1,{0:"plans",5:"tower",6:"seed",10:"relocation"}],
	["H43","等待",2,{0:"relocation",1:"tower",4:"well"}],
	["H43","等待",3,{0:"seed",2:"well",4:""}], ["H43","等待",4,{0:"well"}],
	["F41","开场",0,{0:"cistern",4:"archive",9:"marta",16:"cistern"}],
	["F42","开场",0,{0:"sami",3:"observatory",4:""}], ["F42","战中交互",2,{0:"observatory"}],
	["F42","维瑟",0,{0:"observatory",5:"",8:"observatory"}],
	["H46","将观测",0,{0:"observatory",4:"archive",5:""}],
	["M44","开场",0,{0:"rampart",3:"seed",6:"scales",8:"rampart"}],
	["H44","赫兰",0,{0:"archive",3:"rampart"}],
	["F43","战中交互",0,{0:"lamp"}], ["F43","胜利",0,{0:"pipes"}],
	["H47","沼泽",0,{0:"pipes"}], ["H47","赛琳",0,{0:"reef"}],
	["S42","开场",0,{0:"reef"}], ["S42","战中交互",0,{0:"archive"}],
	["S42","胜利",0,{0:"reef"}], ["S42","胜利",1,{0:"reef"}],
	["H50","薇娅",0,{0:"reef"}],
	["F44","开场",0,{0:"temple",2:"beam",4:"blocked",9:"temple"}],
	["F44","战中交互",0,{2:"key"}],
	["F44","两条路线",0,{0:"remains"}],
	["F44","两条路线",1,{0:"blocked",10:"release",12:"temple",15:"repair"}],
	["F44","胜利",0,{0:"temple"}],
	["H48","局部",0,{0:"temple",2:""}], ["H48","局部",2,{0:"temple",2:""}],
	["H48","维瑟",0,{0:"archive",6:"tico"}],
	["H48","维瑟",1,{0:"repair"}], ["H48","维瑟",2,{0:"remains"}],
	["H48","D42",1,{0:"well",3:"temple",4:"scales"}],
	["H48","D42",3,{0:"temple",3:"plans",7:""}],
	["M51","开场",0,{0:"rampart",4:"scales",6:"rampart",11:"bar"}],
	["M51","战中交互",1,{3:"raymond",4:"orders"}],
	["M51","胜利",0,{0:"archive"}],
	["H51","D51",0,{0:"orders",2:"sail",5:"tow",8:"sail"}],
	["H51","D51",1,{0:"rampart",2:"sail",5:"tow",8:"sail"}],
	["M52","开场",0,{0:"bridge"}],
	["F51","开场",0,{0:"temple"}], ["F51","胜利",0,{0:"pump"}],
	["H53","地方",0,{0:"pump",6:"archive"}],
	["H53","地方",1,{0:"repair"}], ["H53","地方",2,{0:"remains"}],
	["F52","开场",0,{0:"lines"}], ["F52","胜利",0,{0:"archive"}],
	["H54","旧书库",0,{0:"archive"}],
	["S51","开场",0,{0:"archive"}], ["S51","战中交互",1,{0:"archive"}],
	["S51","胜利",0,{0:"archive"}], ["H56","旧事",0,{0:"archive"}],
	["H55","两队",0,{0:"sail",4:"tow"}],
	["H55","两队",1,{0:"release"}], ["H55","两队",2,{0:"remains"}],
	["H55","两队",3,{0:"pump",2:"seed",5:"together"}],
	["J53","开场",0,{0:"together",1:""}], ["J53","胜利",0,{0:"court"}],
	["J54","开场",0,{0:"throne",1:"wings",4:"sail",8:"wings",9:"seed",10:"pump",11:"wings",14:"well",15:"wings",18:"closing"}],
	["J54","胜利",0,{0:"fallen",1:"passage"}],
]
const ENDINGS := {"日光仍在":"pump","回到岸边":"trade","墓前与医舍":"grave","仍会相见":"valley"}
const MAP := "res://assets/h26-illustrations/chart.png"

static var cues := {}
static var paths := {"islands":MAP}

static func index_shots() -> void:
	if not cues.is_empty():return
	for spec in SHOTS:
		var area: String = spec[0]
		var rows := Dialogue.lines(area,spec[1],spec[2])
		var picture := ""
		if not cues.has(area):cues[area]={}
		for i in rows.size():
			if spec[3].has(i):picture=spec[3][i]
			if picture.is_empty():continue
			var words := str(rows[i]).split("：",true,1)
			if words.size()!=2 or words[0] in ["界面提示","战场提示"]:continue
			cues[area][words[1]]=picture
			cues[area][Dialogue.without_beth_request(words[1])]=picture
			if not paths.has(picture):paths[picture]=ROOT+picture+".png"
	for picture in ENDINGS.values()+["winter"]:
		if not paths.has(picture):paths[picture]=ROOT+picture+".png"

static func prepare(g, pages: Array, returning: String, callback: String) -> Array:
	if g.chapter<2 or pages.is_empty():return pages
	var area := str(g.hub_record) if returning=="hub" else str(g.battle_data.get("code",""))
	if callback=="third_prologue":area="H30"
	if g.chapter==2 and area not in ["F26","H27"]:return pages
	index_shots()
	if not cues.has(area):return pages
	var output := []
	for original in pages:
		var picture: String = cues[area].get(str(original.text),"")
		if picture.is_empty() or original.has("focus_cell") or original.has("story_picture"):
			output.append(original)
			continue
		var page: Dictionary=original.duplicate()
		page.story_picture=picture
		output.append(page)
	return output

static func ending(title:String, text:String, outcome:String) -> String:
	if title=="回到岸边" and text.begins_with("这个冬天"):return "winter"
	if title=="普罗米修斯":
		return {"maintenance":"repair","destroyed":"remains"}.get(outcome,"")
	if title=="墓前与医舍" and text.begins_with("医者："):return "tico"
	return ENDINGS.get(title,"")

static func frame(ui, panel_top:float, native_size:Vector2) -> Rect2:
	var bounds: Rect2=ui._visible_native_rect()
	var space:=Rect2(bounds.position+Vector2(10,6),Vector2(bounds.size.x-20,panel_top-bounds.position.y-12))
	var size:=(native_size*minf(1.0,minf(space.size.x/native_size.x,space.size.y/native_size.y))).floor()
	return Rect2((space.get_center()-size/2.0).round(),size)

static func draw(ui, key:String, panel_top:float) -> bool:
	index_shots()
	if not paths.has(key):return false
	var texture:Texture2D=ui._tex(paths[key])
	if not texture:return false
	var dest:=frame(ui,panel_top,texture.get_size())
	if not dest.has_area():return false
	ui.draw_rect(ui._visible_native_rect(),Color("#111620"))
	ui.draw_texture_rect(texture,dest,false)
	if key=="notice":
		# 木牌内羊皮纸约 x=90..197，避开右下角的蜡印与四个图钉。
		var caption:="昨日旧塔堡\n举行日返\n今日表彰\n胡纳普"
		var ink:=Rect2(dest.position+dest.size*Vector2(.35,.155),dest.size*Vector2(.30,.60))
		var paper:=Rect2(dest.position+dest.size*Vector2(.342,.115),dest.size*Vector2(.318,.65))
		var seal:=Rect2(dest.position+dest.size*Vector2(.62,.58),dest.size*Vector2(.08,.18))
		for i in caption.split("\n").size():
			var size:=Vector2(ui._text_width(caption.get_slice("\n",i)),12)
			var line:=Rect2((ink.get_center()+Vector2(0,i*16-24)-size/2).round(),size)
			if not paper.encloses(line) or seal.intersects(line):
				ui.layout_errors.append("海峡城告示超出纸面或压住印章")
		ui._center_text(caption,ink,Color("#51291f"),false)
	ui.presentation_audit.story_picture={"key":key,"bounds":dest}
	return true
