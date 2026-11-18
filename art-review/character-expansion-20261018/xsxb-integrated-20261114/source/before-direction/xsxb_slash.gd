extends RefCounted
## Presentation-only playback of the original XSXB WebGL effect's normal and
## emissive bakes. Combat, hit timing, HP and rewards stay in their controllers.
const DATA := "res://data/xsxb_slash.json"
const SHADER := preload("res://assets/xsxb-slash-20261114/composite.gdshader")
const Professions := preload("res://core/hero_professions.gd")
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
	var a=ui.battle_animation.origin(actor,ui.combat);var t=ui.battle_animation.origin(target,ui.combat)
	var layout={"clip":Rect2(ui._canvas_offset(),Vector2(256,128)),"target":t,"unit":1.0,"flip":a.x<t.x,"clock":ui.battle_animation.review_fx.clock,"opacity":1.0}
	var active=false;var material:ShaderMaterial=layer.fx_material
	var presentation:Dictionary=data().presentation
	var style:Dictionary=presentation.profiles[profile]
	material.set_shader_parameter("glow_gain",float(presentation.glow_gain))
	material.set_shader_parameter("glow_knee",float(presentation.glow_knee))
	material.set_shader_parameter("tint_mix",float(presentation.tint_mix))
	material.set_shader_parameter("tint",Color(str(style.tint)))
	for i in range(2):
		var sample=phase_sample(i,float(layout.clock))
		var visible=not sample.is_empty()
		material.set_shader_parameter("active"+str(i),visible)
		if not visible:continue
		active=true
		var frame=int(sample.frame)
		var cfg:Dictionary=style.phases[i]
		material.set_shader_parameter("weight"+str(i),float(sample.weight))
		material.set_shader_parameter("flip_y"+str(i),bool(cfg.flip_y))
		var part=frame/int(bank.cells);var cell=frame%int(bank.cells)
		var base:Texture2D=ui._tex(str(bank.normal[part]));var glow:Texture2D=ui._tex(str(bank.glow[part]))
		var columns=int(bank.columns);var size=Vector2(float(bank.frame_size[0]),float(bank.frame_size[1]));var atlas=base.get_size()
		material.set_shader_parameter("base"+str(i),base);material.set_shader_parameter("glow"+str(i),glow)
		material.set_shader_parameter("fringe"+str(i),ui._tex(str(bank.fringe[part])))
		material.set_shader_parameter("cell"+str(i),Vector4(float(cell%columns)*size.x/atlas.x,float(cell/columns)*size.y/atlas.y,size.x/atlas.x,size.y/atlas.y))
		var relative=float(cfg.scale)
		var scale=float(layout.unit)*relative
		var center=Vector2(float(cfg.center[0]),float(cfg.center[1]))
		var desired=Vector2(layout.target)+Vector2((-1.0 if layout.flip else 1.0)*(center.x-64.0),center.y-128.0)*float(layout.unit)
		var origin=desired-Vector2(172 if layout.flip else 84,84)*scale
		material.set_shader_parameter("origin"+str(i),origin);material.set_shader_parameter("scale"+str(i),scale)
	if not active:layer.hide();return
	layer.position=layout.clip.position;layer.size=layout.clip.size;layer.copy.rect=Rect2(Vector2.ZERO,layer.size);layer.canvas.size=layer.size
	material.set_shader_parameter("canvas_size",layer.size);material.set_shader_parameter("flipped",bool(layout.flip));material.set_shader_parameter("opacity",float(layout.opacity))
	layer.show();layer.canvas.queue_redraw()
