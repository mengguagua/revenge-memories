extends RefCounted
## Approved native-pixel settings, picker, status and combat presentation.
const Art=preload("res://core/journey_art.gd")
const ASSET="res://assets/life-link/"
const VIEWS=["life_link_settings","life_link_picker"]
const INK=Color("eee8d2")
const MUTED=Color("a8b6c6")
const GOLD=Color("d6ba80")
const TEAL=Color("9ed8bd")
var ui
var art
var draft=false
var chosen:Array=[]
var page=0
var focus="on"
var message=""
var controls:Array=[]
var audit:Dictionary={}
var textures:Dictionary={}

func _init(owner):ui=owner;art=Art.new(ui)
func active()->bool:return ui.view in VIEWS
func bounds()->Rect2:return ui._visible_native_rect()
func origin()->Vector2:return Vector2(bounds().position.x,0)
func open():
	if ui.game.mode!="world":return
	var c=ui.game.LifeLink.config(ui.game);draft=bool(c.enabled);chosen=c.pair.filter(func(id):return ui.game.LifeLink.candidates(ui.game).has(id))
	page=0;focus="on";message="";ui._clear_menu();ui.view=VIEWS[0];ui.held_direction=Vector2i.ZERO;ui.queue_redraw()
func close():
	message="";ui.view="memory_settings";ui.held_direction=Vector2i.ZERO;ui.queue_redraw()
func cancel():
	if ui.view==VIEWS[1]:
		chosen=ui.game.LifeLink.config(ui.game).pair.filter(func(id):return ui.game.LifeLink.candidates(ui.game).has(id));ui.view=VIEWS[0];focus="choose";message=""
	else:close()
	ui.queue_redraw()
func store(enabled:bool)->bool:
	var before=ui.game.flags.duplicate(true)
	if not ui.game.LifeLink.configure(ui.game,chosen,enabled):return false
	if not ui.game.save_game():ui.game.flags=before;message="保存失败，请重试";return false
	return true
func activate(id:String):
	message=""
	if id=="on":draft=true
	elif id=="off":
		if store(false):draft=false;chosen=[]
	elif id=="back":cancel();return
	elif id=="choose" and draft:
		ui.view=VIEWS[1];page=0;focus="unit:"+str(ui.game.LifeLink.candidates(ui.game).front()) if not ui.game.LifeLink.candidates(ui.game).is_empty() else "back"
	elif id=="confirm" and chosen.size()==2:
		if store(true):draft=true;ui.view=VIEWS[0];focus="choose"
	elif id=="prev":page=maxi(0,page-1)
	elif id=="next":page+=1
	elif id.begins_with("slot:"):
		var index=int(id.trim_prefix("slot:"))
		if index<chosen.size():chosen.remove_at(index)
	elif id.begins_with("unit:"):
		var member=id.trim_prefix("unit:")
		if chosen.has(member):chosen.erase(member)
		elif chosen.size()<2:chosen.append(member)
		else:message="已选两人，请先取消一人"
	ui.queue_redraw()
func layout()->Array:
	controls=[];var b=bounds();var cx=b.get_center().x
	if ui.view==VIEWS[0]:
		var w=minf(300,b.size.x-16);var x=roundf(cx-w/2);var iw=w-48;var left=floorf(iw*.37)
		controls=[{"id":"on","label":"开启","rect":Rect2(cx-90,85,84,28),"enabled":true},{"id":"off","label":"关闭","rect":Rect2(cx+6,85,84,28),"enabled":true},
			{"id":"back","label":"返回","rect":Rect2(x+24,178,left,30),"enabled":true},{"id":"choose","label":"角色链接","rect":Rect2(x+34+left,178,iw-left-10,30),"enabled":draft}]
	else:
		var r=Rect2(b.position.x+8,0,b.size.x-16,240);var candidates=ui.game.LifeLink.candidates(ui.game);var pages=maxi(1,ceili(candidates.size()/4.0));page=clampi(page,0,pages-1)
		controls=[{"id":"prev","label":"上页","rect":Rect2(r.position.x+24,24,38,24),"enabled":page>0},{"id":"next","label":"下页","rect":Rect2(r.end.x-62,24,38,24),"enabled":page<pages-1}]
		for i in range(chosen.size()):controls.append({"id":"slot:"+str(i),"label":"","rect":Rect2(cx-42+i*54,44,30,30),"enabled":true})
		var cw=floorf((r.size.x-56)/2)
		for i in range(mini(4,candidates.size()-page*4)):
			var id=str(candidates[page*4+i]);controls.append({"id":"unit:"+id,"label":str(ui.game.roster[id].name_zh),"rect":Rect2(r.position.x+24+(i%2)*(cw+8),92+(i/2)*48,cw,44),"enabled":true})
		var half=floorf((r.size.x-58)/2)
		controls.append({"id":"back","label":"返回","rect":Rect2(r.position.x+24,190,half,26),"enabled":true})
		controls.append({"id":"confirm","label":"确认链接","rect":Rect2(r.position.x+34+half,190,r.size.x-58-half,26),"enabled":chosen.size()==2})
	return controls
func accept():
	for c in layout():
		if c.id==focus and c.enabled:activate(focus);return
func direction(d:Vector2i):
	var rows=layout().filter(func(c):return bool(c.enabled) and not str(c.id).begins_with("slot:"))
	if rows.is_empty():return
	var index=0
	for i in range(rows.size()):
		if rows[i].id==focus:index=i;break
	var delta=d.x if d.x!=0 else d.y*2
	focus=str(rows[posmod(index+delta,rows.size())].id);ui.queue_redraw()
func mouse(at:Vector2):
	for c in layout():
		if c.enabled and c.rect.has_point(at):focus=str(c.id);activate(focus);return
func input(event:InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		var key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if key in [KEY_X,KEY_ESCAPE,KEY_S]:cancel()
		elif key in [KEY_Z,KEY_ENTER,KEY_SPACE]:accept()
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:direction({KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}[key])
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:mouse(event.position-ui._canvas_offset())
	elif event is InputEventScreenTouch and event.pressed:mouse(event.position-ui._canvas_offset())

func _blit_tiles(out:Image,source:Image,sr:Rect2i,dr:Rect2i):
	for y in range(dr.position.y,dr.end.y,sr.size.y):
		for x in range(dr.position.x,dr.end.x,sr.size.x):out.blit_rect(source,Rect2i(sr.position,Vector2i(mini(sr.size.x,dr.end.x-x),mini(sr.size.y,dr.end.y-y))),Vector2i(x,y))
func bitmap(kind:String,r:Rect2,selected:bool=false,opacity:float=1):
	var size=Vector2i(r.size);var key=kind+str(size)
	if not textures.has(key):
		var src:Image=ui._tex(ASSET+kind+".png").get_image();src.convert(Image.FORMAT_RGBA8);var sw=src.get_width();var sh=src.get_height()
		var specs={"dialog":[24,24,24,24,40,58],"button":[10,10,8,8,34,15],"roster":[44,8,8,8,66,20],"toggle-on":[32,10,6,6,54,12],"toggle-off":[30,10,6,6,50,12]}
		var v:Array=specs.get(kind,specs.button);var l=int(v[0]);var rr=int(v[1]);var t=int(v[2]);var bottom=int(v[3]);var sx=mini(sw-rr-8,maxi(l,int(v[4])));var sy=mini(sh-bottom-8,maxi(t,int(v[5])))
		var out=Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
		_blit_tiles(out,src,Rect2i(sx,sy,mini(16,sw-rr-sx),mini(16,sh-bottom-sy)),Rect2i(l,t,size.x-l-rr,size.y-t-bottom))
		_blit_tiles(out,src,Rect2i(sx,0,8,t),Rect2i(l,0,size.x-l-rr,t));_blit_tiles(out,src,Rect2i(sx,sh-bottom,8,bottom),Rect2i(l,size.y-bottom,size.x-l-rr,bottom))
		if size.y==sh:
			out.blit_rect(src,Rect2i(0,0,l,sh),Vector2i.ZERO);out.blit_rect(src,Rect2i(sw-rr,0,rr,sh),Vector2i(size.x-rr,0))
		else:
			_blit_tiles(out,src,Rect2i(0,sy,l,8),Rect2i(0,t,l,size.y-t-bottom));_blit_tiles(out,src,Rect2i(sw-rr,sy,rr,8),Rect2i(size.x-rr,t,rr,size.y-t-bottom))
		for corner in [[0,0,l,t,0,0],[sw-rr,0,rr,t,size.x-rr,0],[0,sh-bottom,l,bottom,0,size.y-bottom],[sw-rr,sh-bottom,rr,bottom,size.x-rr,size.y-bottom]]:out.blit_rect(src,Rect2i(corner[0],corner[1],corner[2],corner[3]),Vector2i(corner[4],corner[5]))
		textures[key]=ImageTexture.create_from_image(out)
	if selected:
		var glow=StyleBoxFlat.new();glow.bg_color=Color.TRANSPARENT;glow.shadow_color=Color(.74,.65,.45,.38);glow.shadow_size=4;ui.draw_style_box(glow,r.grow(-3))
	ui.draw_texture_rect(textures[key],r,false,Color(1,1,1,opacity))
func icon(kind:String,r:Rect2,opacity:float=1):
	var texture=ui._tex(ASSET+kind+".png");var scale=minf(r.size.x/texture.get_width(),r.size.y/texture.get_height());var size=(texture.get_size()*scale).round()
	ui.draw_texture_rect(texture,Rect2((r.get_center()-size/2).round(),size),false,Color(1,1,1,opacity))
func label(value:String,r:Rect2,small:bool=false,color:Color=INK,center:bool=true):
	var lines=value.split("\n");var step=12 if small else 16;var height=(8 if small else 12)+(lines.size()-1)*step;var y=roundf(r.get_center().y-height/2.0)
	for line in lines:art.material_safe=Rect2();art.text(line,Rect2(r.position.x,y,r.size.x,8 if small else 12),small,color,center);y+=step
func portrait(id:String,r:Rect2):
	var unit=ui.game.roster.get(id,{})
	if unit.is_empty():return
	var spec=ui._unit_portrait(unit)
	if not spec.is_empty():ui.draw_texture_rect(ui._tex(str(spec.path)),r,false)
func heading(value:String,r:Rect2):
	icon("crest",Rect2(r.get_center().x-14,r.position.y,28,22));label(value,Rect2(r.position.x+24,r.position.y+25,r.size.x-48,14))
func draw():
	art.audit.clear();ui._draw_world();ui.draw_rect(bounds(),Color("071020b8"));layout()
	var b=bounds();var cx=b.get_center().x
	if ui.view==VIEWS[0]:
		var w=minf(300,b.size.x-16);var r=Rect2(roundf(cx-w/2),8,w,224);bitmap("dialog",r);heading("生命链接",r)
		label("选择两名同伴，确认后开启生命链接",Rect2(r.position.x+25,60,w-50,15),true,MUTED)
		var c=ui.game.LifeLink.config(ui.game)
		if c.enabled and c.pair.size()==2:
			for i in range(2):portrait(str(c.pair[i]),Rect2(cx-83+i*94,122,18,18));label(str(ui.game.roster.get(c.pair[i],{}).get("name_zh","")),Rect2(cx-60+i*94,123,54,14),true,GOLD)
			icon("badge",Rect2(cx-8,122,16,16))
		else:label(message if not message.is_empty() else "待确认角色后生效" if draft else "当前未开启",Rect2(r.position.x+25,123,w-50,18),true,GOLD if draft else MUTED)
		label("双方平分伤害，分担者最低1HP。\n可在大世界设置里更换角色。",Rect2(r.position.x+25,148,w-50,25),true)
	else:
		var r=Rect2(b.position.x+8,0,b.size.x-16,240);bitmap("dialog",r);heading("角色链接",r);icon("pair",Rect2(cx-48,37,96,44))
		for i in range(2):
			if i<chosen.size():portrait(str(chosen[i]),Rect2(cx-39+i*54,47,24,24))
			label(str(ui.game.roster[chosen[i]].name_zh) if i<chosen.size() else "第一人" if i==0 else "第二人",Rect2(cx-55+i*54,83,56,8),true,GOLD if i<chosen.size() else MUTED)
		if not message.is_empty():label(message,Rect2(r.position.x+24,224,r.size.x-48,8),true,MUTED)
	for c in controls:
		var id=str(c.id);var r:Rect2=c.rect
		if id.begins_with("slot:"):continue
		if id.begins_with("unit:"):
			var member=id.trim_prefix("unit:");var u:Dictionary=ui.game.roster[member];bitmap("roster",r,chosen.has(member) or focus==id);portrait(member,Rect2(r.position+Vector2(7,10),Vector2(24,24)))
			label(str(u.name_zh),Rect2(r.position+Vector2(47,7),Vector2(r.size.x-56,13)),r.size.x<125,GOLD if chosen.has(member) else INK)
			label("HP %d/%d"%[int(u.hp),int(u.max_hp)],Rect2(r.position+Vector2(47,25),Vector2(r.size.x-56,9)),true,MUTED)
		else:
			var toggle=id in ["on","off"];var selected=draft if id=="on" else not draft if id=="off" else focus==id
			bitmap(("toggle-on" if selected else "toggle-off") if toggle else "button",r,focus==id,.34 if not c.enabled else 1.0)
			var left=34 if toggle else 10;label(str(c.label),Rect2(r.position+Vector2(left,6),Vector2(r.size.x-left-10,r.size.y-12)),ui.view==VIEWS[1],MUTED if not c.enabled else GOLD if selected else INK)
	audit={"view":ui.view,"draft_enabled":draft,"chosen":chosen.duplicate(),"committed":ui.game.LifeLink.config(ui.game).duplicate(true),"controls":controls.duplicate(true),"text":art.audit.duplicate()}

func detail_partner(unit:Dictionary)->Dictionary:
	return ui.game.LifeLink.partner(ui.game,unit,false) if ui.view=="battle" else {}
func draw_detail(unit:Dictionary):
	if ui.view!="battle" or not ui.game.roster.has(str(unit.get("id",""))):return
	var peer=detail_partner(unit)
	if peer.is_empty():label("未链接",Rect2(24,104,64,8),true,MUTED);return
	var active_pair=not ui.game.LifeLink.battle(ui.game).get("ended",false) and int(unit.hp)>0 and int(peer.hp)>0
	icon("badge",Rect2(24,94,10,8),1.0 if active_pair else .3);label("生命链接中" if active_pair else "生命链接终止",Rect2(36,94,52,8),true,TEAL if active_pair else MUTED,false)
	label(str(peer.name_zh),Rect2(24,104,64,8),true,GOLD);label("HP %d/%d"%[int(peer.hp),int(peer.max_hp)],Rect2(24,114,64,8),true)
	ui.presentation_audit.life_link_detail={"unit":str(unit.id),"partner":str(peer.id),"hp":int(peer.hp),"max_hp":int(peer.max_hp),"active":active_pair,"shadow":false}
func detail_click(at:Vector2)->bool:
	if not Rect2(22,102,68,21).has_point(at):return false
	var peer=detail_partner(ui.game.find_unit(ui.status_id))
	if peer.is_empty():return false
	ui.status_id=str(peer.id);ui.game.cursor=ui.game.pos(peer);ui._focus_battle(ui.game.cursor,true);ui.queue_redraw();return true

func draw_combat(unit:Dictionary,other:Dictionary,x:float)->bool:
	var peer=ui.game.LifeLink.partner(ui.game,unit,false)
	if peer.is_empty():return false
	var rx=x-12;var hp=int(ui.combat_hp.get(str(unit.id),unit.hp));var php=int(ui.combat_hp.get(str(peer.id),peer.hp))
	ui._panel(Rect2(rx,128,128,112));ui.safe_panels[-1]=Rect2(x,137,104,99)
	ui._text(str(unit.name_zh),Vector2(x,137));ui._text("生命"+str(hp),Vector2(x,149))
	ui.draw_rect(Rect2(rx+8,164,112,73),Color8(21,95,217));ui.draw_rect(Rect2(rx+8,163,112,1),Color.BLACK);ui._draw_health(hp,int(unit.max_hp),Vector2(x,165),"ally")
	var stats:Dictionary=ui.combat.get("stats",{}).get(str(unit.id),ui.Rules.attack_stats(unit,other,ui.game.terrain_avoid(ui.game.pos(other))))
	var incoming:Dictionary=ui.combat.get("stats",{}).get(str(other.id),ui.Rules.attack_stats(other,unit,ui.game.terrain_avoid(ui.game.pos(unit))))
	var defence=("魔防" if incoming.get("magic",false) else "物防")+str(int(incoming.get("defender_defence",unit.defence)))
	if ui.combat.get("support",false):ui._text("支援魔法",Vector2(x,180));ui._text(defence,Vector2(x,192))
	elif stats.get("blocked",false):ui._text("攻击无效",Vector2(x,180));ui._text(defence,Vector2(x,192))
	elif stats.get("can_strike",ui.game.can_attack(unit,other)):
		ui._text("命中"+str(stats.hit)+"%",Vector2(x,180));ui._text("伤害"+str(stats.damage)+" "+defence,Vector2(x,192))
	else:ui._text("无法反击",Vector2(x,180));ui._text(defence,Vector2(x,192))
	ui.draw_rect(Rect2(rx+8,206,112,2),Color.BLACK);ui._small_text(str(peer.name_zh),Vector2(x,210));ui._draw_health(php,int(peer.max_hp),Vector2(x,220),"ally")
	ui.presentation_audit.life_link_hud={"unit":str(unit.id),"partner":str(peer.id),"hp":hp,"partner_hp":php,"separator":Rect2(rx+8,206,112,2),"cell_size":[4,8]}
	return true
