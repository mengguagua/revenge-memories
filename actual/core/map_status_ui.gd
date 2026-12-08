extends RefCounted
## Battle status presentation, using the same expiry records as combat and AI.
const Status=preload("res://core/map_skill_status.gd")
static func centered(ui,label:String,r:Rect2,color:Color=Color.WHITE)->void:
	ui._small_text(label,Vector2(r.get_center().x-ui._small_text_width(label)/2,r.get_center().y-4),color)
static func badge(ui,entry:Dictionary,at:Vector2,size:float=12)->void:
	ui.draw_texture_rect(ui._tex(str(entry.icon)),Rect2(at,Vector2.ONE*size),false)
	var box=StyleBoxFlat.new();box.bg_color=Color("172a34");box.set_corner_radius_all(2)
	ui.draw_style_box(box,Rect2(at+Vector2(size-5,size-4),Vector2(8,9)))
	ui._small_text(str(entry.turns),at+Vector2(size-4,size-4),Color("e2d3a1"))
static func map_icon(ui,unit:Dictionary,at:Vector2)->void:
	var entries=Status.entries(ui.game,unit)
	if entries.is_empty():return
	ui.draw_texture_rect(ui._tex(str(entries[0].icon)),Rect2(at+Vector2(10,8),Vector2(6,6)),false)
static func movement_badge(ui,value:int,tile:Rect2,viewport:Rect2)->void:
	var digits := str(value)
	var padding := 2 if digits.length()==1 else 1
	var size := Vector2(digits.length()*4-1+padding*2,8)
	var pos := Vector2(tile.position.x,tile.end.y-size.y).round()
	var badge := Rect2(pos,size)
	if not viewport.intersects(badge):return
	ui.draw_rect(badge,Color(.87,.89,.91,.50))
	var font: Texture2D = ui._tex(ui.small_font.path)
	# The 8px font stores each visible numeral in a 3×6 area with a 4px advance.
	var ink := Vector2(3,6)
	for i in range(digits.length()):
		var glyph: Array = ui.small_font.glyphs[digits[i]].rect
		ui.draw_texture_rect_region(font,Rect2(pos+Vector2(padding+i*4,1),ink),Rect2(Vector2(glyph[0],glyph[1]+1),ink),Color("202a35"))
static func detail_icons(ui,unit:Dictionary,strong_turns:int)->void:
	var entries=Status.entries(ui.game,unit)
	for i in range(mini(3,entries.size())):badge(ui,entries[i],Vector2(20,126+i*19))
	if not entries.is_empty() and strong_turns==0:
		var entry=entries[0];var label=str(entry.name)+str(entry.turns)+("阶段" if entry.phase else "回合")+" "+str(entry.summary)
		if ui._small_text_width(label)>136:label=str(entry.name)+str(entry.turns)+("阶段" if entry.phase else "回合")+" · 确认查看"
		ui._small_text(label,Vector2(96,114),Color("d98f8c") if str(entry.name)!="镇阵" else Color("aac8de"))
	if not entries.is_empty():
		for hp in ui.health_checks:
			if hp.bounds.intersects(Rect2(96,114,136,8)):ui.layout_errors.append("MAP status overlaps HP cells")
	ui.presentation_audit.map_status={"unit":str(unit.id),"entries":entries,"icon_count":mini(3,entries.size())}
static func modal(ui,unit:Dictionary,page:int)->void:
	var entries=Status.entries(ui.game,unit);var pages=maxi(1,ceili(entries.size()/2.0));page=clampi(page,0,pages-1)
	var panel=Rect2(12,16,232,208);ui._panel(panel)
	centered(ui,str(unit.name_zh)+" · 战斗状态",Rect2(28,29,200,14),Color("d8e2e5"))
	var y=53.
	for i in range(page*2,mini(entries.size(),page*2+2)):
		var entry=entries[i];badge(ui,entry,Vector2(29,y),16)
		ui._text(str(entry.name),Vector2(54,y),Color("d5c39c"))
		var duration="剩余"+str(entry.turns)+("次敌方阶段" if entry.phase else "回合")
		ui._small_text(duration,Vector2(99,y+3),Color("a8bac6"));y+=23
		for detail in entry.details:
			for line in ui._small_lines(str(detail),190):ui._small_text(line,Vector2(29,y),Color("d1dce2"));y+=11
		y+=13
	centered(ui,("确认看特性 · 返回关闭" if not ui.game.Traits.summary(unit).is_empty() else "确认/返回关闭")+" · "+str(page+1)+"/"+str(pages),Rect2(28,198,200,12),Color("a8bac6"))
	ui.presentation_audit.map_status_modal={"unit":str(unit.id),"page":page,"entries":entries,"bottom":y,"panel":panel}
	if y>195:ui.layout_errors.append("MAP status details exceed content safe area")
static func forecast(ui,value:Dictionary)->void:
	var actor=ui.game.find_unit(ui.game.selected_id);var wall=bool(value.self_centered)
	var rows=["HP "+str(actor.hp)+" > "+str(int(actor.hp)-int(value.cost))+" · "+("自身九宫格" if wall else "选点7格 · 十字5格")]
	var damages=value.targets.map(func(t):return int(t.damage))
	if not damages.is_empty():rows.append("敌军"+str(damages.size())+"名 · 伤害"+str(damages.min())+("~"+str(damages.max()) if damages.min()!=damages.max() else ""))
	else:rows.append(str(value.get("reason","选择目标")))
	rows.append("各50%嘲讽 · 持续1次敌方阶段" if wall else "中心：破甲/迟缓3回合 · 外侧仅伤害")
	rows.append("嘲讽者攻击减半 · 自身不反击" if wall else "不计武器 · 保底5伤害 · 外侧最远8格")
	if int(value.tier)==2:rows.append("本次后物防-4，持续2回合" if wall else "本次后命中-15个百分点，持续2回合")
	if int(value.get("reflection_damage",0))>0:rows.append("反伤%dHP · 结算后HP%d"%[int(value.reflection_damage),int(value.hp_after_reflection)])
	rows.append("确认释放／返回" if wall else "方向选落点 · 确认释放／返回")
	var bounds=ui._visible_native_rect();var width=minf(224,bounds.size.x-16);var height=46+rows.size()*12
	var rect=Rect2(bounds.get_center().x-width/2,bounds.end.y-height-5,width,height);ui._panel(rect)
	ui._center_text(str(value.name)+" 第"+str(int(value.tier)+1)+"/3次",Rect2(rect.position+Vector2(12,10),Vector2(width-24,14)))
	for i in range(rows.size()):centered(ui,str(rows[i]),Rect2(rect.position+Vector2(12,31+i*12),Vector2(width-24,10)),Color("d4bd94") if i==4 and int(value.tier)==2 else Color("b9ced8"))
	ui.presentation_audit.hero_map_forecast={"panel":rect,"rows":rows,"valid":value.valid,"target_count":value.targets.size(),"profession_map":true}
