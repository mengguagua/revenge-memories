extends RefCounted
const Tides=preload("res://core/sea_cave_tides.gd")
const Treasure=preload("res://core/hub_treasure.gd")
const FOAM="res://assets/map-ambient-20261112/foam.png"
const RIPPLE="res://assets/map-ambient-20261112/ripple.png"
const CHEST_CELL=Vector2i(11,10)
const TICKS=32

var active=false
var changes:Array=[]
var pending:Array=[]
var pushes:Array=[]
var submerged=false
var chest=false
var title=""
var progress=0.0

func play(ui,event:Dictionary)->void:
	var tide=Tides.spec(ui.game)
	var key=str(event.get("key",""))
	if ui.instant_mode or ui.view!="battle" or tide.is_empty():return
	if key not in [Tides.FIRST_EVENT,Tides.FINAL_EVENT,Tides.CHEST_EVENT]:return
	var camera:Vector2=ui.battle_camera
	var phase_time:float=ui.phase_time
	var mode:String=ui.ui_mode
	ui.ui_mode="whole_capture"
	ui.phase_time=0.0
	active=true
	if key==Tides.CHEST_EVENT:
		chest=true
		ui._focus_battle(CHEST_CELL,true)
		ui.audio.play_jingle("rm_jingle_treasure")
		for i in range(TICKS):
			progress=float(i)/TICKS
			ui.queue_redraw()
			await ui._wait(Treasure.DURATION/TICKS)
	elif key==Tides.FIRST_EVENT:
		pushes=event.get("tide_pushes",[])
		pending=tide.east_ebb
		await _wave(ui,tide.south_flood,Vector2i(6,21),true,"南洞口涨潮")
		pending=[]
		await _wave(ui,tide.east_ebb,Vector2i(6,9),false,"西潮潭开始退潮")
	else:
		await _wave(ui,tide.west_ebb,Vector2i(4,9),false,"西洞口接通")
	active=false
	chest=false
	changes=[]
	pushes=[]
	ui.battle_camera=camera
	ui.phase_time=phase_time
	ui.ui_mode=mode
	ui.queue_redraw()

func _wave(ui,cells:Array,focus:Vector2i,flood:bool,caption:String)->void:
	changes=cells
	submerged=flood
	title=caption
	ui._focus_battle(focus,true)
	for i in range(TICKS):
		progress=float(i)/float(TICKS-1)
		ui.queue_redraw()
		await ui._wait(0.04)

func actor_position(unit:Dictionary,default_position:Vector2)->Vector2:
	if not active or not submerged or chest:return default_position
	for push in pushes:
		if push.id!=unit.id:continue
		var shift=Vector2(int(push.from[0])-int(push.to[0]),int(push.from[1])-int(push.to[1]))*16
		return default_position+(shift*(1.0-smoothstep(0.36,0.66,progress))).round()
	return default_position

func draw_surface(ui,origin:Vector2,atlas:Texture2D,tint:Color)->void:
	if not active or chest:return
	var original=ui.game.stages[212].art_layers[0]
	var columns=int(ui.game.battle_data.art_columns)
	for entry in pending:
		var x=int(entry.cell[0])
		var y=int(entry.cell[1])
		var tile=int(original[y][x])
		ui.draw_texture_rect_region(atlas,Rect2(origin+Vector2(x,y)*16,Vector2(16,16)),Rect2(tile%columns*16,tile/columns*16,16,16),tint)
	for entry in changes:
		var x=int(entry.cell[0])
		var y=int(entry.cell[1])
		var at=origin+Vector2(x,y)*16
		var threshold=(0.38 if y==23 else 0.55) if submerged else 0.20+float(8-x)*0.08
		if progress<threshold:
			var tile=int(original[y][x])
			ui.draw_texture_rect_region(atlas,Rect2(at,Vector2(16,16)),Rect2(tile%columns*16,tile/columns*16,16,16),tint)
		var distance=absf(progress-threshold)
		if distance>0.25:continue
		var frame=mini(31,int(progress*32))
		var foam_frame=frame+(0 if submerged else 64)
		var foam=Rect2(foam_frame%8*16,foam_frame/8*16,16,16)
		ui.draw_texture_rect_region(ui._tex(FOAM),Rect2(at,Vector2(16,16)),foam,Color(0.9,0.97,1.0,1.0-distance*3.5))
		var ripple=Rect2(frame%8*32+8,frame/8*16,16,16)
		ui.draw_texture_rect_region(ui._tex(RIPPLE),Rect2(at,Vector2(16,16)),ripple)

func draw_overlay(ui)->void:
	if not active:return
	if chest:
		Treasure.draw_map_effect(ui,ui._battle_cell_screen(CHEST_CELL)+Vector2(8,16),progress*Treasure.DURATION)
		return
	var bounds:Rect2=ui._visible_native_rect()
	var banner=Rect2(bounds.get_center().x-72,bounds.position.y+8,144,40)
	ui._panel(banner)
	ui._center_text(title,banner.grow(-10))
	if submerged and progress>=0.56:
		for push in pushes:
			var at:Vector2=ui._battle_cell_screen(Vector2i(int(push.to[0]),int(push.to[1])))
			var damage=Rect2(at+Vector2(-8,-18),Vector2(32,12))
			if bounds.encloses(damage) and not banner.intersects(damage):
				# Floating damage has no panel. Its own bounds were checked above.
				ui._center_text("-5",damage,Color(1.0,0.62,0.48),false)
