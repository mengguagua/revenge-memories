extends RefCounted
## Presentation-only playback of the original XSXB WebGL effect's normal and
## emissive bakes. Combat, hit timing, HP and rewards stay in their controllers.
const DATA := "res://data/xsxb_slash.json"
const SHADER := preload("res://assets/xsxb-slash-20261114/composite.gdshader")
const Professions := preload("res://core/hero_professions.gd")
const Registration := preload("res://core/battle_registration.gd")
const SWORDS := [0,11,12,13,14,16,17,18]
static var _data: Dictionary = {}
var _owner: WeakRef
var layer
var enabled := false
var profile := ""
var onsets: Array = []
var event: Dictionary = {}
var prepared := 0
var _warm_page := -1
var _frames: Array = []
var _program := ""
var _strokes: Array = []
var registration: Array = [{},{}]

class EffectCanvas extends Control:
	var controller
	var white: ImageTexture
	func _ready():
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		var image=Image.create(1,1,false,Image.FORMAT_RGBA8);image.fill(Color.WHITE)
		white=ImageTexture.create_from_image(image)
	func _draw():
		if white!=null:draw_texture_rect(white,Rect2(Vector2.ZERO,size),false)

class EffectLayer extends Control:
	var controller
	var copy: BackBufferCopy
	var canvas: EffectCanvas
	var fx_material: ShaderMaterial
	func _ready():
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		clip_contents=true
		process_priority=200
		# The phone uses a scaled SubViewport. A full viewport copy avoids
		# interpreting a local rectangle in the physical render target's units.
		copy=BackBufferCopy.new();copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT;add_child(copy)
		canvas=EffectCanvas.new();canvas.controller=controller
		fx_material=ShaderMaterial.new();fx_material.shader=SHADER;canvas.material=fx_material
		add_child(canvas);hide()
	func _process(_delta):
		controller.refresh()

func _init(owner):
	_owner=weakref(owner)

static func data() -> Dictionary:
	if _data.is_empty():_data=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data

static func profile_for(actor: Dictionary, value: Dictionary, selection: Dictionary = {}) -> String:
	if value.get("critical",false) or value.get("visual_only",false) or actor.get("neutral",false) or actor.get("event_object",false):return ""
	var weapon=int(value.get("weapon_index",0))
	var kind=str(selection.get("kind","source"))
	if weapon not in SWORDS or kind!="source":return ""
	var key=str(selection.get("key",""))
	if kind=="source" and not key.is_empty() and ("levin" in key or "item_" in key or "bow" in key):return ""
	if int(actor.get("class_id",0))==10:return "silver"
	if Professions.advanced(actor):return "blue" if str(actor.id)=="hunapu" else "red"
	return ""

func prepare(actor: Dictionary, value: Dictionary, selection: Dictionary) -> bool:
	reset()
	profile=profile_for(actor,value,selection)
	if profile.is_empty():return false
	enabled=true;event=value.duplicate(false);prepared+=1
	var first=-4.0/60.0988 if profile=="blue" else -3.0/60.0988
	if selection.has("variant"):
		var variant:Dictionary=selection.variant
		var pose=int(data().profiles[profile].arc_pose)
		for tick in range(int(variant.contact_tick)+1):
			if int(variant.frames[tick].frame)==pose:
				first=float(tick-int(variant.contact_tick))/float(variant.native_fps);break
	var second=-.04 if profile=="blue" else -.03
	if profile=="blue" and selection.has("variant"):
		# The promoted warrior cuts down, lowers the blade, then cuts up.
		# Pose 6 is the second arc, after the single gameplay contact.
		var variant:Dictionary=selection.variant
		var pose=int(data().presentation.profiles.blue.second_pose)
		for tick in range(int(variant.contact_tick)+1,variant.frames.size()):
			if int(variant.frames[tick].frame)==pose:
				second=float(tick-int(variant.contact_tick))/float(variant.native_fps);break
	onsets=[first,second]
	_frames=selection.get("variant",{}).get("frames",[])
	_program=str(selection.get("key",""))
	var contact=int(selection.get("variant",{}).get("contact_tick",0))
	var fps=float(selection.get("variant",{}).get("native_fps",60.0988))
	for i in range(2):
		var start=clampi(roundi(contact+float(onsets[i])*fps),0,maxi(0,_frames.size()-1))
		var stop=start
		var motion:Dictionary=data().registration.profiles[profile].motions[i]
		for tick in range(start,_frames.size()):
			if int(_frames[tick].frame)==int(motion.end_pose):stop=tick;break
		_strokes.append({"start":start,"end":stop})
	var ui=_owner.get_ref()
	if ui!=null and ui.is_inside_tree() and not is_instance_valid(layer):
		layer=EffectLayer.new();layer.name="XsxbSlashLayer";layer.controller=self;ui.add_child(layer)
	if ui!=null and ui.is_inside_tree():
		# Decode before the source clock starts, then bind the pages during the
		# wind-up. Uploading the first atlas at release can swallow a short arc.
		var bank:Dictionary=data().profiles[profile]
		for path in bank.normal+bank.glow+bank.fringe:ui._tex(str(path))
		_warm_page=0
	return true

func reset() -> void:
	enabled=false;profile="";event={};onsets=[];_warm_page=-1
	_program=""
	_frames=[];_strokes=[];registration=[{},{}]
	if is_instance_valid(layer):layer.hide()

func filtered_recipe(recipe: Dictionary) -> Dictionary:
	if not enabled:return recipe
	var result=recipe.duplicate(true)
	var keep=[]
	for cue in result.get("layers",[]):
		var name=str(cue.effect)
		if name=="slash":continue
		keep.append(cue)
	result.layers=keep
	return result

func actor_graphic(graphic: Dictionary, frame: int) -> Dictionary:
	if not enabled:return graphic
	var key=str(graphic.path)+"#"+str(frame)
	var clean:Dictionary=data().get("clean_frames",{}).get(key,{})
	if clean.is_empty():return graphic
	var result=graphic.duplicate(false)
	if clean.has("path"):result.path=clean.path;result.frames=1;result.columns=1
	else:result.xsxb_frame=int(clean.frame)
	return result

func phase_sample(index: int, clock: float) -> Dictionary:
	if not enabled or index<0 or index>=onsets.size():return {}
	var age=clock-float(onsets[index])
	var cfg:Dictionary=data().presentation.profiles[profile].phases[index]
	if age<0.0 or age>=float(cfg.fade_end):return {}
	# Stretch the readable blade, then let the original particles dissipate.
	# Slowing the entire bank would leave seconds of lingering smoke.
	var source=.029166666666666667+float(cfg.lead)
	source+=minf(age,float(cfg.head_duration))*float(cfg.head_rate)
	source+=maxf(0.0,age-float(cfg.head_duration))*float(cfg.tail_rate)
	var bank:Dictionary=data().profiles[profile]
	var frame=roundi(source/float(bank.source_rate)*float(bank.fps))
	if frame>=int(bank.frames):return {}
	var fade=1.0-smoothstep(float(cfg.fade_start),float(cfg.fade_end),age)
	return {"frame":frame,"weight":float(cfg.gain)*fade,"age":age}

static func weapon_inverse(source_hilt: Vector2, source_tip: Vector2, hilt: Vector2, tip: Vector2, handedness: float, width: float) -> Transform2D:
	var source_axis=(source_tip-source_hilt).normalized()
	var source_normal=Vector2(-source_axis.y,source_axis.x)
	var axis=(tip-hilt).normalized()
	var normal=Vector2(-axis.y,axis.x)*handedness
	var scale=(tip-hilt).length()/maxf(.001,(source_tip-source_hilt).length())
	var x=axis*(source_axis.x*scale)+normal*(source_normal.x*scale*width)
	var y=axis*(source_axis.y*scale)+normal*(source_normal.y*scale*width)
	var forward=Transform2D(x,y,hilt-x*source_hilt.x-y*source_hilt.y)
	return forward.affine_inverse()

func weapon_registration(index: int, bank_frame: int, graphic: Dictionary, actor_origin: Vector2, left: bool, tick: int) -> Dictionary:
	if _frames.is_empty() or _strokes.size()!=2:return {}
	var stroke:Dictionary=_strokes[index]
	# Once the real cut ends, its fading trail stays in the swept space.
	var source_tick := clampi(tick,int(stroke.start),int(stroke.end))
	var stamp:Dictionary=_frames[source_tick]
	var spec:Dictionary=data().registration.profiles[profile]
	var motion:Dictionary=spec.motions[index]
	var anchors:Dictionary=spec.anchors.get(str(int(stamp.frame)),spec.anchors[str(int(motion.end_pose))])
	var logical=Vector2(float(graphic.frame_size[0]),float(graphic.frame_size[1]))/float(graphic.get("native_density",1))
	if graphic.has("logical_frame_size"):logical=Vector2(float(graphic.logical_frame_size[0]),float(graphic.logical_frame_size[1]))
	var local_hilt=Vector2(float(anchors.hilt[0])/float(spec.frame_size[0]),float(anchors.hilt[1])/float(spec.frame_size[1]))*logical
	var local_tip=Vector2(float(anchors.tip[0])/float(spec.frame_size[0]),float(anchors.tip[1])/float(spec.frame_size[1]))*logical
	var flip=left!=bool(stamp.get("flip",false))
	var at=actor_origin+Vector2(float(stamp.offset[0])+float(stamp.get("shake",0)),float(stamp.offset[1]))-Vector2(float(graphic.anchor[0]),float(graphic.anchor[1]))
	at+=Registration.offset(_program,source_tick)
	if flip and int(stamp.frame)<int(graphic.get("source_oam_frame_count",0)):
		var extra: Array=graphic.get("oam_flip_origin_offset",[0,0]);at+=Vector2(float(extra[0]),float(extra[1]))
	var hilt=at+Vector2(logical.x-local_hilt.x if flip else local_hilt.x,local_hilt.y)
	var tip=at+Vector2(logical.x-local_tip.x if flip else local_tip.x,local_tip.y)
	var original:Dictionary=data().source_sword[bank_frame]
	var sh=Vector2(float(original.hilt[0]),float(original.hilt[1]))
	var st=Vector2(float(original.tip[0]),float(original.tip[1]))
	var handedness=float(motion.handedness)*(-1.0 if flip else 1.0)
	return {"inverse":weapon_inverse(sh,st,hilt,tip,handedness,float(motion.normal_width)),"hilt":hilt,"tip":tip,"source_hilt":sh,"source_tip":st,"handedness":handedness,"pose":int(stamp.frame),"start_tick":int(stroke.start),"end_tick":int(stroke.end)}

func refresh() -> void:
	if not is_instance_valid(layer):return
	var ui=_owner.get_ref()
	if not enabled or ui==null or ui.view!="combat" or ui.instant_mode:layer.hide();return
	var bank:Dictionary=data().profiles[profile]
	if _warm_page>=0 and _warm_page<bank.normal.size():
		var warm:ShaderMaterial=layer.fx_material
		warm.set_shader_parameter("base0",ui._tex(str(bank.normal[_warm_page])))
		warm.set_shader_parameter("glow0",ui._tex(str(bank.glow[_warm_page])))
		warm.set_shader_parameter("fringe0",ui._tex(str(bank.fringe[_warm_page])))
		warm.set_shader_parameter("active0",false);warm.set_shader_parameter("active1",false)
		warm.set_shader_parameter("canvas_size",Vector2.ONE)
		layer.position=ui._canvas_offset();layer.size=Vector2.ONE;layer.canvas.size=Vector2.ONE
		layer.show();layer.canvas.queue_redraw();_warm_page+=1
		return
	var actor=ui.game.find_unit(str(event.get("attacker","")));var target=ui.game.find_unit(str(event.get("defender","")))
	if actor.is_empty() or target.is_empty():layer.hide();return
	var a=ui.battle_animation.origin(actor,ui.combat)
	var graphic:Dictionary=ui.battle_animation.sprite(actor)
	var layout={"clip":Rect2(ui._canvas_offset(),Vector2(256,128)),"clock":ui.battle_animation.review_fx.clock,"opacity":1.0}
	var active=false;var material:ShaderMaterial=layer.fx_material
	var presentation:Dictionary=data().presentation
	var style:Dictionary=presentation.profiles[profile]
	material.set_shader_parameter("glow_gain",float(style.get("glow_gain",presentation.glow_gain)))
	material.set_shader_parameter("glow_knee",float(style.get("glow_knee",presentation.glow_knee)))
	material.set_shader_parameter("tint_mix",float(style.get("tint_mix",presentation.tint_mix)))
	material.set_shader_parameter("material_gain",float(style.get("material_gain",1.0)))
	material.set_shader_parameter("material_tint_mix",float(style.get("material_tint_mix",0.0)))
	material.set_shader_parameter("tint",Color(str(style.tint)))
	registration=[{},{}]
	for i in range(2):
		var sample=phase_sample(i,float(layout.clock))
		var visible=not sample.is_empty() and ui.battle_animation.active_tick>=int(_strokes[i].start)
		material.set_shader_parameter("active"+str(i),visible)
		if not visible:continue
		active=true
		var frame=int(sample.frame)
		var attached=weapon_registration(i,frame,graphic,a,ui.battle_animation._left(actor,ui.combat),ui.battle_animation.active_tick)
		if attached.is_empty():material.set_shader_parameter("active"+str(i),false);continue
		registration[i]=attached
		var inverse:Transform2D=attached.inverse
		material.set_shader_parameter("origin"+str(i),inverse.origin)
		material.set_shader_parameter("axis_x"+str(i),inverse.x)
		material.set_shader_parameter("axis_y"+str(i),inverse.y)
		material.set_shader_parameter("weight"+str(i),float(sample.weight))
		var part=frame/int(bank.cells);var cell=frame%int(bank.cells)
		var base:Texture2D=ui._tex(str(bank.normal[part]));var glow:Texture2D=ui._tex(str(bank.glow[part]))
		var columns=int(bank.columns);var size=Vector2(float(bank.frame_size[0]),float(bank.frame_size[1]));var atlas=base.get_size()
		material.set_shader_parameter("base"+str(i),base);material.set_shader_parameter("glow"+str(i),glow)
		material.set_shader_parameter("fringe"+str(i),ui._tex(str(bank.fringe[part])))
		material.set_shader_parameter("cell"+str(i),Vector4(float(cell%columns)*size.x/atlas.x,float(cell/columns)*size.y/atlas.y,size.x/atlas.x,size.y/atlas.y))
	if not active:layer.hide();return
	layer.position=layout.clip.position;layer.size=layout.clip.size;layer.copy.rect=Rect2(Vector2.ZERO,layer.size);layer.canvas.size=layer.size
	material.set_shader_parameter("canvas_size",layer.size);material.set_shader_parameter("opacity",float(layout.opacity))
	layer.show();layer.canvas.queue_redraw()
