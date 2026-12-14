extends RefCounted
## Map-space rendering only. The animation player owns the clock, receipt,
## sound cues and contact times. Art is baked by map-vfx-20261214/source/export-game.mjs.
const DATA := "res://data/map_vfx_20261214.json"
const BLUE := Color("7faec6")
const MINT := Color("8dcabe")
const AMBER := Color("e2b485")
const PEARL := Color("f2ece0")
static var _catalog: Dictionary = {}
var art: Dictionary = {}
var caster: Dictionary = {}
var key: String
var mirror: bool
var direction: Vector2

static func catalog() -> Dictionary:
	if _catalog.is_empty():
		_catalog = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _catalog

func prepare(player) -> void:
	var value: Dictionary = player.receipt
	key = str(value.key)
	art = catalog().cases[key]
	direction = Vector2(value.facing[0],value.facing[1])
	mirror = direction.x < 0 if value.male else value.center[0] < value.actor_unit.position[0]
	# Neither the receipt nor the original animation data is mutated.
	# Eileen's idle sword and leg line stay fixed when her upper body turns.
	caster = art.get("actor", player.spec.actor)

func pose(t: float) -> int:
	var tick := floori(t * 60.0 + .0001)
	var frame := 0
	for step in (caster.ticksLeft if mirror else caster.ticks):
		if int(step[0]) > tick: break
		frame = int(step[1])
	return frame

# Trimmed regions store their offsets from the original pivot, in texture
# pixels. Transform that pivot, not the centre of the changing bounding box.
func _draw(player, track: String, t: float, at: Vector2, angle := 0.0, flip := false, scale := 1.0, alpha := 1.0) -> void:
	if alpha <= 0 or scale <= 0: return
	var clip: Dictionary = art.tracks[track]
	var n := floori((t * 60.0 - float(clip.start)) * float(clip.fps) / 60.0 + .0001)
	if n < 0 or n >= clip.frames.size(): return
	var frame: Array = clip.frames[n]
	if frame.is_empty(): return
	var ui = player._ui()
	var tex = ui._tex(str(_catalog.root) + str(art.pages[int(frame[0])]))
	var src := Rect2(frame[1],frame[2],frame[3],frame[4])
	var density := float(art.density)
	var dest := Rect2(Vector2(frame[5],frame[6])/density,src.size/density)
	ui.draw_set_transform(ui._canvas_offset()+ui.map_offset+at,angle,Vector2(-scale if flip else scale,scale))
	ui.draw_texture_rect_region(tex,dest,src,Color(1,1,1,alpha))
	player._base_transform()

func _sweep(player, track: String, origin: Vector2, alpha: float) -> void:
	# Mirror a leftward swing without inverting the falling snow. For the
	# vertical directions rotate around torso height instead of the cell floor.
	var angle := 0.0 if mirror else direction.angle()
	var at := origin+Vector2(0,-3.5)+Vector2(0,3.5).rotated(angle)
	_draw(player,track,player.elapsed,at,angle,mirror,1.,alpha)

# Called in the range pass, before friendly and untargeted units are drawn.
func background(player) -> void:
	var ui = player._ui()
	var t: float = player.elapsed
	var finish: float = player.spec.duration
	if t >= finish: return
	var dim := float(art.shade)*smoothstep(.02,.24,t)*(1.-smoothstep(finish-.37,finish-.026,t))
	var bounds: Rect2 = ui._visible_native_rect()
	bounds.position -= ui.map_offset
	ui.draw_rect(bounds,Color(.0,.019,.15,dim))
	var origin: Vector2 = player._point(player.receipt.actor_unit.position)
	var center: Vector2 = player._point(player.receipt.center)
	match key:
		"hunapu_base","hunapu_advanced":
			_sweep(player,"travel",origin,1.)
		"hunapu_bow":
			_draw(player,"cast",t,origin,0,mirror)
			_volley(player,origin)
		"bastion":
			_draw(player,"impact",t,origin)
		"cross_rain":
			var ctx: Dictionary = player.profession_context
			var slope := deg_to_rad(63.9-float(player.spec.actor.aim_angles[int(ctx.aim_row)]))
			var pivot := Vector2(-2 if mirror else 2,-4)
			if mirror: slope = -slope
			_draw(player,"cast",t,origin+pivot-pivot.rotated(slope),slope,mirror)
			_draw(player,"impact",t,center)
			_rain(player)
		_:
			_spell(player,origin,center)
			_draw(player,"impact",t,center)

# Draw contact light before HP and labels. A cell with no actual hit never
# gets contact sparks, a number, or a status from this renderer.
func contact(player, hit: Dictionary, age: float) -> void:
	if age < 0 or age > .48: return
	var at: Vector2 = player._point(hit.position)
	if player.receipt.get("support",false):
		_draw(player,"shine",player.elapsed,at)
	elif int(hit.damage)>0:
		_draw(player,"hit",age,at-Vector2(0,3.5),0,mirror,1,.89)

func foreground(player) -> void:
	var t: float = player.elapsed
	var origin: Vector2 = player._point(player.receipt.actor_unit.position)
	if key == "cross_rain":
		_draw(player,"release",t,player.profession_context.launch-player._ui().battle_camera,0,mirror)
	elif key != "hunapu_bow":
		_draw(player,"cast",t,origin,0,mirror)
	if key == "hunapu_base":
		_sweep(player,"glint",origin,.82)
	if key == "bastion" and t >= float(player.spec.status):
		for hit in player.receipt.targets:
			if hit.taunted and int(hit.hp_after)>0 and not hit.blocked:
				_draw(player,"taunt",t,player._point(hit.position))

# These curves cannot be baked into a sheet: both the projected distance
# and the direction vary with the actual selection, even for one class.
static func _stroke(ui, path: PackedVector2Array, tint: Color, width: float, fade: float) -> void:
	if path.size()<2 or fade<=0: return
	var inner := tint.lerp(Color.WHITE,.65)
	for i in range(1,path.size()):
		var a := 1.0 - float(i-1)/path.size()
		var w := width*a*a
		if path[i-1].is_equal_approx(path[i]): continue
		ui.draw_line(path[i-1],path[i],Color(tint,.19*fade*a),w+2.0)
		ui.draw_line(path[i-1],path[i],Color(tint,.94*fade*a),maxf(.5,w))
		ui.draw_line(path[i-1],path[i],Color(inner,.97*fade*a),maxf(.5,w*.36))

func _spell(player, origin: Vector2, center: Vector2) -> void:
	var spec: Dictionary = player.spec
	var t: float = player.elapsed
	var begin: float = spec.release
	var end: float = spec.impact
	if t<begin or t>=end+.14: return
	var support: bool = player.receipt.get("support",false)
	var start := origin+(Vector2(-7 if mirror else 7,-9) if support else Vector2(0,-12.5))
	var target := center-Vector2(0,3)
	var tip := clampf((t-begin)/(end-begin),0,1)
	var tail := clampf((t-begin-.14)/(end-begin),0,1)
	var fade := 1.-smoothstep(end,end+.14,t)
	var apex := 21.0 if support else 7.5
	var head := start.lerp(target,tip)-Vector2(0,sin(PI*tip)*apex)
	var ui = player._ui()
	for layer in range(3):
		var path := PackedVector2Array()
		for i in range(21):
			var u := lerpf(tip,tail,i/20.)
			var wind := 0.0
			if layer>0:
				wind=sin(13*u-9*t+layer*PI)*(5.5 if player.receipt.advanced else 3.5)
			path.append(start.lerp(target,u)+Vector2(0,sin(PI*u)*(wind-apex)))
		var tint := MINT if support else Color("d38a6b")
		if layer>0: tint=AMBER if player.receipt.advanced else PEARL
		_stroke(ui,path,tint,4.8 if layer==0 else 1.9,fade)
	_draw(player,"orb",t,head,0,mirror)

# One bolt per enemy from the frozen receipt. Select the trajectory by cell
# depth and lateral offset, never by the order of units in the party.
func _volley(player, origin: Vector2) -> void:
	var t: float = player.elapsed
	var release: float = player.spec.release
	if t<release: return
	var hand := origin+Vector2(-8.5 if mirror else 8.5,-3.5)
	var ui = player._ui()
	for h in player.receipt.targets:
		var impact: float = player.hit_time(h)
		var dt := t-impact
		if dt>=.30: continue
		var center: Vector2 = player._point(h.position)
		var delta := center-origin
		var depth := roundi(delta.dot(direction)/16.)
		var near := depth==1
		var aim := center-Vector2(0,.5 if depth>=3 and delta.y>0 else 3.5)
		var u := clampf((t-release)/(impact-release),0,1)
		var rise := 1.5 if near else (34.5 if depth>=3 and delta.y<0 else 2.5)
		var at := hand.lerp(aim,u)-Vector2(0,rise*u*(1.-u))
		var tangent := aim-hand-Vector2(0,rise*(1.-2.*u))
		var angle := tangent.angle()
		var shape := "near" if near else "far"
		if dt<0:
			var size := lerpf(.24,.9,smoothstep(0.,.28,u)) if near else lerpf(.32,1.,smoothstep(0.,.28,u))
			size = minf(size,(at.distance_to(hand)+2.)/(12. if near else 19.))
			var tail := at-tangent.normalized()*size*(11 if near else 18)
			_stroke(ui,PackedVector2Array([at,tail,tail-tangent.normalized()*size*6]),BLUE,2.,.72)
			_draw(player,shape,0,at,angle,false,size)
		else:
			var remain := 1.-smoothstep(.084,.227,dt)
			_draw(player,"ripples",dt,aim)
			_draw(player,shape,0,aim+tangent.normalized()*1.5,angle+sin(107*dt)*.04*remain,false,.81 if near else .86,remain)

func _rain(player) -> void:
	var t: float = player.elapsed
	var release: float = player.spec.release
	var impact: float = player.spec.impact
	if t<release or t>=impact+.45: return
	var ui = player._ui()
	var center := Vector2i(player.receipt.center[0],player.receipt.center[1])
	var progress := clampf((t-release)/(impact-release),0,1)
	# All legal cross cells receive an arrow, even when empty. Hit flashes
	# and debuffs are exclusively driven by the separately recorded targets.
	for cell in player.receipt.cells:
		var h := {"position":[cell.x,cell.y]}
		var a: Dictionary = player.Profession.flight(player,h,t)
		var point: Vector2 = a.point
		var v: Vector2 = a.velocity
		var main: bool = cell==center
		var tint := AMBER if main else MINT
		if t<impact:
			var trail := PackedVector2Array()
			var length := minf(t-release,(impact-release)*.265)
			for i in range(17):
				var dt := length*i/16.
				trail.append(point-v*dt+Vector2(0,.5*float(player.spec.gravity)*dt*dt))
			_stroke(ui,trail,tint,5.1 if main else 3.4,.92)
			_draw(player,"center" if main else "side",0,point,v.angle(),false,.76+.24*smoothstep(0.,.17,progress))
		else:
			var age := t-impact
			var fade := 1.-smoothstep(.11,.42,age)
			ui.draw_line(point-v.normalized()*7.,point,Color(tint,fade),.65)
			_draw(player,"goldRipple" if main else "ripples",age,point)
