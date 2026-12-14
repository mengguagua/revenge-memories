extends "res://core/map_skill_animation.gd"
## Preview-only plate generator. Inherits the current game's actor, health bars, numbers, icons and timing.
var bare=false
func draw()->void:
	var ui=_ui()
	if ui==null or not active or bare:return
	if receipt.get("profession_map",false):clean_prof(self);return
	if receipt.get("support",false):clean_heal(self);return
	_base_transform()
	var hero=_point(receipt.actor_unit.position);var center=_point(receipt.center)
	var facing=Vector2(receipt.facing[0],receipt.facing[1]);var angle=facing.angle()
	for hit in receipt.targets:
		var dt=elapsed-hit_time(hit);var opacity=1.0
		if int(hit.hp_after)==0 and dt>.12:opacity=clampf(1.-(dt-.12)/.24,0,1)
		var at=ui._battle_cell_screen(Vector2i(hit.position[0],hit.position[1]))
		if dt>=0 and dt<.13:at.x+=roundf(sin(dt*100)*1.2)
		var sprite=ui._map_unit_sprite(hit.unit);var origin=sprite.get("tile_origin",[4,4])
		ui._draw_frame(sprite,0,at-Vector2(origin[0],origin[1]),false,Color(1,1,1,opacity))
		if opacity>.01:_hp(_point(hit.position),int(hit.hp_before) if dt<0 else int(hit.hp_after),int(hit.unit.max_hp),Color(.8,.55,.52))
	# Approved map actor remains in front of its own FX; no leg or world motion.
	var hero_hp=int(receipt.hp_before)-int(receipt.cost);var hero_tint=Color.WHITE
	for hit in receipt.targets:
		var reflection=int(hit.get("reflection_damage",0));var dt=elapsed-hit_time(hit)
		if reflection>0 and dt>=0:
			hero_hp=int(hit.source_hp_after)
			if dt<.28:hero_tint=Color(1,.4,.4,.45 if int(dt*36)%2==0 else 1.)
	ui._draw_frame(spec.actor,pose(),ui._battle_cell_screen(Vector2i(receipt.actor_unit.position[0],receipt.actor_unit.position[1]))-Vector2(8,8),facing.x<0,hero_tint)
	_hp(hero,hero_hp,int(receipt.actor_unit.max_hp),Color(.60,.82,.73))
	for hit in receipt.targets:
		var dt=elapsed-hit_time(hit)
		if dt>=0 and dt<.44:
			var at=_point(hit.position)+Vector2(-3,-18-minf(5.,dt*14.))
			var label=str(int(hit.damage));var bounds=ui._visible_native_rect();var w=ui._small_text_width(label)
			at.x=clampf(at.x,bounds.position.x+2,bounds.end.x-w-2);at.y=clampf(at.y,bounds.position.y+2,bounds.end.y-10)
			# Floating battlefield numbers do not belong to the last HUD panel.
			# Keep their own viewport bounds check and restore the panel scope.
			var previous:Array[Rect2]=[];previous.assign(ui.safe_panels);ui.safe_panels.clear()
			# Muted red stays distinct from snow and blade light; a one-pixel
			# dark edge keeps the small bitmap digits readable on varied terrain.
			for edge in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				ui._small_text(label,at+edge,Color("38262d"))
			ui._small_text(label,at,Color("e8aaa5") if int(hit.center_bonus)>0 else Color("d98f8c"))
			ui.safe_panels.assign(previous)
	ui.draw_set_transform(ui._canvas_offset())
	if elapsed<.52:
		var bounds=ui._visible_native_rect();var panel=Rect2(Vector2(bounds.get_center().x-92,bounds.position.y+5),Vector2(184,32))
		ui._panel(panel);ui._center_text("MAP · "+str(receipt.name)+("／持弓" if receipt.bow else ""),panel.grow(-10),Color(.78,.9,1.) if not receipt.magic else Color(1.,.82,.62))

static func clean_heal(player)->void:
	var ui=player._ui();var value=player.receipt;var t=float(player.elapsed);var spec=player.spec
	player._base_transform()
	var caster=player._point(value.actor_unit.position);var hit=value.targets[0];var target=player._point(hit.position)
	var at=ui._battle_cell_screen(Vector2i(hit.position[0],hit.position[1]));var sprite=ui._map_unit_sprite(hit.unit);var origin=sprite.get("tile_origin",[4,4])
	ui._draw_frame(sprite,0,at-Vector2(origin[0],origin[1]),bool(sprite.get("idle_flip",false)))
	player._hp(target,int(hit.hp_after) if t>=float(spec.impact) else int(hit.hp_before),int(hit.unit.max_hp),Color("9bd3b7"))
	var actor_spec=spec.actor.duplicate(true);var actor_origin=actor_spec.tile_origin
	var original=ui._map_unit_sprite(value.actor_unit)
	var flip_delta=16+2*float(actor_origin[0])-float(actor_spec.frame_size[0])/float(actor_spec.native_density) if actor_spec.flip else 0.
	if original.has("ground_shadow"):
		actor_spec.ground_shadow=original.ground_shadow
		actor_spec.anchor=[float(original.anchor[0])-float(original.tile_origin[0])+float(actor_origin[0])-flip_delta,float(original.anchor[1])-float(original.tile_origin[1])+float(actor_origin[1])]
	var actor_at=ui._battle_cell_screen(Vector2i(value.actor_unit.position[0],value.actor_unit.position[1]))-Vector2(actor_origin[0],actor_origin[1])
	if actor_spec.flip:actor_at.x+=16+2*float(actor_origin[0])-float(actor_spec.frame_size[0])/float(actor_spec.native_density)
	ui._draw_frame(actor_spec,player.pose(),actor_at,bool(actor_spec.flip))
	player._hp(caster,int(value.hp_after),int(value.actor_unit.max_hp),Color("9bd3b7"))
	var dt=t-float(spec.impact)
	if dt>=0 and dt<.44 and int(hit.heal)>0:
		var label="+"+str(int(hit.heal));var bounds=ui._visible_native_rect();var p=target+Vector2(-ui._small_text_width(label)/2,-24-minf(4.5,dt*11.5))
		p.x=clampf(p.x,bounds.position.x+2,bounds.end.x-ui._small_text_width(label)-2);p.y=clampf(p.y,bounds.position.y+2,bounds.end.y-10)
		var previous:Array[Rect2]=[];previous.assign(ui.safe_panels);ui.safe_panels.clear()
		for edge in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:ui._small_text(label,p+edge,Color("243b31"))
		ui._small_text(label,p,Color("b2e6bc"));ui.safe_panels.assign(previous)
	ui.draw_set_transform(ui._canvas_offset())

static func clean_prof(p)->void:
	var ui=p._ui();p._base_transform();var wall=str(p.receipt.key)=="bastion";var hero=p._point(p.receipt.actor_unit.position)
	for h in p.receipt.targets:
		var dt=p.elapsed-float(p.spec.impact);var alpha=clampf(1.-maxf(0,dt-.12)/.24,0,1) if int(h.hp_after)==0 else 1.0
		var sprite=ui._map_unit_sprite(h.unit);var cell=ui._battle_cell_screen(Vector2i(h.position[0],h.position[1]));var shift=Vector2(roundf(sin(dt*80)),0) if dt>=0 and dt<.13 else Vector2.ZERO
		Profession._frame(ui,sprite,0,cell+shift,bool(sprite.get("idle_flip",false)),Color(1,1,1,alpha))
		if alpha>.01:p._hp(p._point(h.position),int(h.hp_before) if dt<0 else int(h.hp_after),int(h.unit.max_hp),Color(.8,.55,.52))
	var mirror=bool(p.profession_context.get("mirror",false)) if not wall else int(p.receipt.facing[0])<0
	Profession._frame(ui,p.spec.actor,Profession.pose(p),ui._battle_cell_screen(Vector2i(p.receipt.actor_unit.position[0],p.receipt.actor_unit.position[1])),mirror)
	var hero_hp=int(p.receipt.hp_before) if p.elapsed<float(p.spec.release) else int(p.receipt.hp_before)-int(p.receipt.cost)
	for h in p.receipt.targets:
		if p.elapsed>=float(p.spec.impact) and int(h.get("reflection_damage",0))>0:hero_hp=int(h.source_hp_after)
	p._hp(hero,hero_hp,int(p.receipt.actor_unit.max_hp),Color(.60,.82,.73))
	if p.elapsed>=float(p.spec.status):
		for h in p.receipt.targets:
			if int(h.hp_after)<=0 or h.blocked:continue
			var key="taunt.png" if wall else "slow.png" if str(h.status_name)=="迟缓" else "broken-armour.png"
			if (wall and h.get("taunted",false)) or (not wall and h.get("middle",false)):
				ui.draw_texture_rect(ui._tex(Profession.ROOT+key),Rect2(ui._battle_cell_screen(Vector2i(h.position[0],h.position[1]))+Vector2(10,8),Vector2(6,6)),false)
	Profession._floats(p)
	ui.draw_set_transform(ui._canvas_offset())
	if p.elapsed<.40:
		var b=ui._visible_native_rect();var r=Rect2(b.get_center().x-92,b.position.y+5,184,32);ui._panel(r);ui._center_text("MAP · "+str(p.receipt.name),r.grow(-10),Color(.84,.86,.73))

