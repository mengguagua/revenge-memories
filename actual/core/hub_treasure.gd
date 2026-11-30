extends RefCounted
## Equipment delivery owns the saved flag. This controller only presents a
## successful receipt; closed/full/previously opened boxes cannot replay it.
const ROOT="res://assets/treasure-chest-20261117/"
const DURATION=2.0
const BOXES={"H24:holy_sword":{"flag":"F23_holy_sword_taken","item":16},"H26:holy_bow":{"flag":"F25_holy_bow_taken","item":21}}
var owner:WeakRef
var active:Dictionary={}
var elapsed=0.0
var previous_busy=false
var audit:Dictionary={}
func _init(hub):owner=weakref(hub)
func hub():return owner.get_ref()
func definition(object:Dictionary)->Dictionary:return BOXES.get(hub().room+":"+str(object.get("action","")),{})
func is_chest(object:Dictionary)->bool:return not definition(object).is_empty()
func opened(object:Dictionary)->bool:
	var entry=definition(object)
	return not entry.is_empty() and bool(hub().ui.game.flags.get(str(entry.flag),false))
func reset()->void:
	if not active.is_empty() and hub()!=null and hub().ui!=null:hub().ui.busy=previous_busy
	active.clear();elapsed=0.0;audit.clear()
func start(object:Dictionary)->void:
	var h=hub();var view=h.ui
	if not is_chest(object) or not opened(object) or not active.is_empty():return
	previous_busy=view.busy;view.busy=true;view.held_direction=Vector2i.ZERO
	active={"room":h.room,"action":object.action,"position":object.position.duplicate()};elapsed=0.0
	view.audio.play_jingle("rm_jingle_treasure");view.queue_redraw()
func process(delta:float)->void:
	if active.is_empty():return
	var h=hub()
	if h.ui.view!="hub" or h.room!=active.room:reset();return
	elapsed=DURATION if h.ui.instant_mode else minf(DURATION,elapsed+delta)
	if elapsed>=DURATION:
		h.ui.busy=previous_busy;active.clear()
	h.ui.queue_redraw()
func draw_chest(object:Dictionary,at:Vector2)->void:
	draw_map_chest(hub().ui,at,opened(object))
static func draw_map_chest(view,at:Vector2,is_open:bool)->void:
	var frame=1 if is_open else 0
	view.draw_texture_rect_region(view._tex(ROOT+"map-chest.png"),Rect2(at-Vector2(0,8),Vector2(16,24)),Rect2(frame*16,0,16,24))
func draw_effect()->void:
	if active.is_empty():return
	var h=hub()
	var center=h.ORIGIN+Vector2(active.position[0]*16+8,active.position[1]*16+16)
	var frame=draw_map_effect(h.ui,center,elapsed)
	audit={"room":active.room,"action":active.action,"elapsed":elapsed,"frame":frame,"opened":true}
static func draw_map_effect(view,center:Vector2,time:float)->int:
	# Sheet metadata: native40x40, 7columns, pivot(20,34), 20fps.
	var frame=clampi(int(time*20.0),0,40)
	var columns=7
	var source=Rect2((frame%columns)*40,(frame/columns)*40,40,40)
	view.draw_texture_rect_region(view._tex(ROOT+"map-treasure.png"),Rect2(center-Vector2(20,34),Vector2(40,40)),source)
	return frame
