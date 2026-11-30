extends RefCounted
## Presentation only. Uses the frozen receipt; dynamic flight supports every legal center.
const DATA="res://data/profession_map_20261118.json"
const ROOT="res://assets/profession-map-20261118/"
static var _data:Dictionary={}
static func data()->Dictionary:
	if _data.is_empty():_data=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data

static func prepare(p)->void:
	p.profession_context={"aim_row":0,"mirror":false}
	if str(p.receipt.key)!="cross_rain":return
	var origin=Vector2(p.receipt.actor_unit.position[0],p.receipt.actor_unit.position[1])*16
	var center=Vector2(p.receipt.center[0],p.receipt.center[1])*16+Vector2(8,4)
	var mirror=center.x<origin.x+8;var best=INF;var chosen=0;var launch=Vector2.ZERO
	var flight=float(p.spec.impact)-float(p.spec.release);var gravity=float(p.spec.gravity)
	for i in range(p.spec.actor.aim_angles.size()):
		var m=p.spec.actor.muzzles[i];var from=origin+Vector2(16-float(m[0]) if mirror else float(m[0]),float(m[1]))
		var vx=(center.x-from.x)/flight;var vy=(center.y-from.y-.5*gravity*flight*flight)/flight
		var angle=rad_to_deg(atan2(-vy,absf(vx)));var error=absf(angle-float(p.spec.actor.aim_angles[i]))
		if error<best:best=error;chosen=i;launch=from
	p.profession_context={"aim_row":chosen,"mirror":mirror,"launch":launch,"flight":flight,"gravity":gravity,"aim_error":best}
	p.audit.aim_angle=p.spec.actor.aim_angles[chosen];p.audit.aim_error=best

static func pose(p)->int:
	var frame=0
	for point in p.spec.actor.timeline:
		if p.elapsed<float(point[0]):break
		frame=int(point[1])
	return frame+int(p.profession_context.get("aim_row",0))*6 if str(p.receipt.key)=="cross_rain" else frame

static func point(p,hit:Dictionary)->Vector2:
	return p._ui()._battle_cell_screen(Vector2i(hit.position[0],hit.position[1]))+Vector2(8,4)

static func flight(p,hit:Dictionary,t:float)->Dictionary:
	var c=p.profession_context;var start:Vector2=c.launch;var end=Vector2(hit.position[0],hit.position[1])*16+Vector2(8,4)
	var dt=clampf(t-float(p.spec.release),0,float(c.flight));var vx=(end.x-start.x)/float(c.flight);var vy0=(end.y-start.y-.5*float(c.gravity)*float(c.flight)*float(c.flight))/float(c.flight)
	return {"point":start+Vector2(vx*dt,vy0*dt+.5*float(c.gravity)*dt*dt)-p._ui().battle_camera,"velocity":Vector2(vx,vy0+float(c.gravity)*dt)}

static func step(p)->void:
	var ui=p._ui()
	for i in range(p.spec.sounds.size()):
		var cue=p.spec.sounds[i];var key=str(p.receipt.key)+"-"+str(i)
		if p.elapsed<float(cue[0]) or p._sounds.has(key):continue
		p._sounds[key]=true;p.audit.sounds.append({"key":key,"time":p.elapsed})
		if not ui.instant_mode:
			var path=str(cue[1])
			if not path.begins_with("res://"):path=ROOT+path
			ui.audio.play_reviewed_sfx("profession-map-"+key,path,float(cue[2]),0.0,ui.effective_animation_speed())
	for h in p.receipt.targets:
		if p.elapsed>=float(p.spec.impact) and not p._contacts.has(str(h.id)):
			p._contacts[str(h.id)]=true;p.audit.contacts.append(str(h.id))

static func ranges(p,receipt:Dictionary)->void:
	var ui=p._ui()
	for cell in receipt.get("range_cells",[]):ui.draw_rect(Rect2(ui._battle_cell_screen(cell)+Vector2(3,3),Vector2(10,10)),Color(.42,.65,.73,.06))
	for cell in receipt.get("cells",[]):
		var center=cell==Vector2i(receipt.center[0],receipt.center[1]);var tint=Color(.78,.64,.34,.27) if center else Color(.48,.68,.77,.20)
		ui.draw_rect(Rect2(ui._battle_cell_screen(cell)+Vector2.ONE,Vector2(14,14)),tint)

static func _frame(ui,sprite:Dictionary,frame:int,cell:Vector2,mirror:bool=false,tint:Color=Color.WHITE)->void:
	var origin=sprite.get("tile_origin",[8,8]);var w=float(sprite.frame_size[0])/float(sprite.get("native_density",4));var ox=w-16-float(origin[0]) if mirror and sprite.get("map_action_rig",false) else float(origin[0])
	ui._draw_frame(sprite,frame,cell-Vector2(ox,float(origin[1])),mirror,tint)

static func _tile(p,index:int,at:Vector2,size:float,alpha:float=1.0,rotation:float=0.0)->void:
	if alpha<=0:return
	var ui=p._ui();var tex=ui._tex(ROOT+"bastion-fx.png")
	ui.draw_set_transform(ui._canvas_offset()+ui.map_offset+at,rotation)
	ui.draw_texture_rect_region(tex,Rect2(Vector2(-size/2,-size/2),Vector2(size,size)),Rect2(Vector2(index%3,floori(index/3.0))*64,Vector2(64,64)),Color(1,1,1,alpha));p._base_transform()

static func _impact(p,layer:String)->void:
	var age=p.elapsed-float(p.spec.impact)
	if age<0 or age>=.7:return
	var ui=p._ui();var fx=p.spec.impact_fx;var frame=mini(int(fx.frames)-1,floori((age+.000001)*float(fx.fps)))
	var origin=ui._battle_cell_screen(Vector2i(p.receipt.center[0],p.receipt.center[1]))+Vector2(8,8)
	var source=Rect2(Vector2(frame%int(fx.columns)*72,floori(frame/float(fx.columns))*80),Vector2(72,80))
	ui.draw_texture_rect_region(ui._tex(str(fx[layer])),Rect2(origin-Vector2(fx.pivot[0],fx.pivot[1]),Vector2(72,80)),source)

static func _arrows(p)->void:
	var ui=p._ui();var t=p.elapsed
	if t<float(p.spec.release) or t>=float(p.spec.impact)+.4:return
	for hit in p.receipt.targets:
		# Empty cross cells still receive a visual arrow, but never a gameplay event.
		_draw_arrow(p,hit,t)
	for cell in p.receipt.cells:
		if p.receipt.targets.any(func(h):return Vector2i(h.position[0],h.position[1])==cell):continue
		_draw_arrow(p,{"position":[cell.x,cell.y]},t)

static func _draw_arrow(p,h:Dictionary,t:float)->void:
	var ui=p._ui();var impact=float(p.spec.impact);var a=flight(p,h,t);var v:Vector2=a.velocity;var at:Vector2=a.point
	if t<impact:
		for k in range(1,5):
			var old=t-k*.028;var older=t-(k+1)*.028
			if older<float(p.spec.release):continue
			var aa:Vector2=flight(p,h,old).point;var bb:Vector2=flight(p,h,older).point;var n=v.normalized().orthogonal()*(2.2 if v.y>0 else 1.)
			for sign_value in [-1,1]:ui.draw_line((aa+n*sign_value).round(),(bb+n*sign_value).round(),Color(.65,.73,.73,(.85 if v.y>0 else .32)*(1.-k/5.0)),1.0,false)
		ui.draw_set_transform(ui._canvas_offset()+ui.map_offset+at,v.angle())
		ui.draw_texture_rect(ui._tex(str(p.spec.arrow)),Rect2(-19,-8,24,16),false)
	else:
		ui.draw_set_transform(ui._canvas_offset()+ui.map_offset+at,v.angle())
		ui.draw_texture_rect(ui._tex(str(p.spec.stem)),Rect2(-9,-2,10,4),false,Color(1,1,1,1.-(t-impact)/.4))
	p._base_transform()

static func _floats(p)->void:
	var ui=p._ui();var dt=p.elapsed-float(p.spec.impact)
	if dt<0 or dt>.68:return
	var center=Vector2i(p.receipt.center[0],p.receipt.center[1]);var bounds=ui._visible_native_rect()
	var previous:Array[Rect2]=[];previous.assign(ui.safe_panels);ui.safe_panels.clear()
	for hit in p.receipt.targets:
		var delta=Vector2i(hit.position[0],hit.position[1])-center;var at=point(p,hit)+Vector2(-2,-18-minf(5.,dt*8))
		if str(p.receipt.key)=="cross_rain":
			if delta==Vector2i.ZERO:at+=Vector2(-10,2)
			elif delta.x!=0:at+=Vector2(13*signi(delta.x),8)
			elif delta.y>0:at+=Vector2(0,29)
		elif delta.y==0:at+=Vector2(12*signi(delta.x),8)
		var label=str(hit.damage);var w=ui._small_text_width(label)
		at.x=clampf(at.x,bounds.position.x+2,bounds.end.x-w-2);at.y=clampf(at.y,bounds.position.y+2,bounds.end.y-10)
		for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:ui._small_text(label,at+offset,Color("38262d"))
		ui._small_text(label,at,Color("d98f8c"))
	ui.safe_panels.assign(previous)

static func draw(p)->void:
	var ui=p._ui();p._base_transform();var wall=str(p.receipt.key)=="bastion";var hero=p._point(p.receipt.actor_unit.position)
	if wall and p.elapsed>=.32 and p.elapsed<1.27:
		var alpha=clampf((1.27-p.elapsed)/.34,0,1);_tile(p,1 if p.elapsed<.57 else 2,hero+Vector2(0,12),56,alpha)
	elif not wall:_impact(p,"back")
	for h in p.receipt.targets:
		var dt=p.elapsed-float(p.spec.impact);var alpha=clampf(1.-maxf(0,dt-.12)/.24,0,1) if int(h.hp_after)==0 else 1.0
		var sprite=ui._map_unit_sprite(h.unit);var cell=ui._battle_cell_screen(Vector2i(h.position[0],h.position[1]));var shift=Vector2(roundf(sin(dt*80)),0) if dt>=0 and dt<.13 else Vector2.ZERO
		_frame(ui,sprite,0,cell+shift,bool(sprite.get("idle_flip",false)),Color(1,1,1,alpha))
		if alpha>.01:p._hp(p._point(h.position),int(h.hp_before) if dt<0 else int(h.hp_after),int(h.unit.max_hp),Color(.8,.55,.52))
	var mirror=bool(p.profession_context.get("mirror",false)) if not wall else int(p.receipt.facing[0])<0
	_frame(ui,p.spec.actor,pose(p),ui._battle_cell_screen(Vector2i(p.receipt.actor_unit.position[0],p.receipt.actor_unit.position[1])),mirror)
	var hero_hp=int(p.receipt.hp_before) if p.elapsed<float(p.spec.release) else int(p.receipt.hp_before)-int(p.receipt.cost)
	for h in p.receipt.targets:
		if p.elapsed>=float(p.spec.impact) and int(h.get("reflection_damage",0))>0:hero_hp=int(h.source_hp_after)
	p._hp(hero,hero_hp,int(p.receipt.actor_unit.max_hp),Color(.60,.82,.73))
	if wall:
		if p.elapsed>=.29 and p.elapsed<.50:_tile(p,0,hero+Vector2(-1,0),31,clampf((.50-p.elapsed)/.12,0,1))
		if p.elapsed>=.32 and p.elapsed<.48:
			for h in p.receipt.targets:_tile(p,0,p._point(h.position)+Vector2(0,2),18,clampf((.48-p.elapsed)/.1,0,1))
	else:_arrows(p);_impact(p,"front")
	if p.elapsed>=float(p.spec.status):
		for h in p.receipt.targets:
			if int(h.hp_after)<=0 or h.blocked:continue
			var key="taunt.png" if wall else "slow.png" if str(h.status_name)=="迟缓" else "broken-armour.png"
			if (wall and h.get("taunted",false)) or (not wall and h.get("middle",false)):
				ui.draw_texture_rect(ui._tex(ROOT+key),Rect2(ui._battle_cell_screen(Vector2i(h.position[0],h.position[1]))+Vector2(10,8),Vector2(6,6)),false)
	_floats(p)
	ui.draw_set_transform(ui._canvas_offset())
	if p.elapsed<.40:
		var b=ui._visible_native_rect();var r=Rect2(b.get_center().x-92,b.position.y+5,184,32);ui._panel(r);ui._center_text("MAP · "+str(p.receipt.name),r.grow(-10),Color(.84,.86,.73))

static func guard_contact(ui,state:Dictionary,event:Dictionary,at:Vector2,attacker:Vector2)->void:
	state.clear();state.merge({"started":Time.get_ticks_usec(),"at":at+Vector2(-16 if attacker.x<at.x else 16,-27),"flip":attacker.x>at.x})
	if not ui.instant_mode:ui.audio.play_reviewed_sfx("profession-map-guard",ROOT+"shield-rustle.wav",.50,0.0,ui.effective_animation_speed())

static func draw_guard(ui,state:Dictionary)->void:
	if state.is_empty():return
	var dt=(Time.get_ticks_usec()-int(state.started))/1000000.*ui.effective_animation_speed()
	if dt>=.40:return
	var at:Vector2=state.at;var tex=ui._tex(ROOT+"bastion-fx.png");var alpha=clampf((.40-dt)/.12,0,1)
	for index in [4,5]:
		if index==5 and dt>.24:continue
		var size=64. if index==4 else 48.;var rect=Rect2(at-Vector2.ONE*size/2,Vector2.ONE*size)
		if state.flip:rect.size.x=-size
		ui.draw_texture_rect_region(tex,rect,Rect2(Vector2(index%3,floori(index/3.))*64,Vector2(64,64)),Color(1,1,1,alpha))
