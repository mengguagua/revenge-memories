extends RefCounted
## Still close-ups follow the approved dialogue. The silent sip is a saved
## confirmation step, never a timed animation or an extra narrated sentence.
const ROOT="res://assets/reef-rest-comic-20261117/"
const PICTURES=["01-handoff.png","02-pause.png","03-drink.png","04-together.png"]
const PHASES=["handoff","hold","drink","together"]
var owner:WeakRef
var active=false
var audit:Dictionary={}

func _init(ui):owner=weakref(ui)
func ui():return owner.get_ref()
func applies()->bool:
	var view=ui()
	return view!=null and view.game.stage_id==203 and view.view=="plot" and view.plot_index>=0 and view.plot_index<view.plot_pages.size() and bool(view.plot_pages[view.plot_index].get("reef_rest",false))
func reset()->void:active=false;audit.clear()
func sync()->void:active=applies()
func process(_delta:float)->void:sync()
func silent()->bool:
	return applies() and int(ui().game.flags.get("active_plot",{}).get("reef_rest_sip_index",-1))==ui().plot_index
func frame()->int:
	if silent():return 2
	return _page_frame(ui().plot_pages[ui().plot_index])
func _page_frame(page:Dictionary)->int:
	if page.has("reef_rest_frame"):return clampi(int(page.reef_rest_frame),0,3)
	# A checkpoint made before the comic update has the original text and tag.
	var text=str(page.text).replace("\n","")
	if page.speaker=="米蕾" and text.begins_with("艾琳"):return 0
	return 1 if page.speaker=="艾琳" and text!="嗯。" else 3
func phase()->String:return PHASES[frame()] if applies() else ""
func consume_advance()->bool:
	if not applies():return false
	var view=ui()
	if silent():
		view.game.flags.active_plot.erase("reef_rest_sip_index");return false
	if view.instant_mode or frame()!=1:return false
	# A long reply can occupy several text pages. Finish it before the sip.
	if view.plot_index+1<view.plot_pages.size():
		var next=view.plot_pages[view.plot_index+1]
		if next.get("reef_rest",false) and _page_frame(next)==1:return false
	view.game.flags.active_plot.reef_rest_sip_index=view.plot_index
	view.game.save_game();view.queue_redraw();return true
func draw()->void:
	sync()
	if not active:return
	var view=ui();var bounds=view._visible_native_rect()
	view._draw_map(view.game.battle_data.map,view._tex(str(view.graphics.compat_atlas)),bounds.get_center()-Vector2(8.7*16,22.2*16))
	view.draw_rect(bounds,Color(0.025,0.035,0.05,0.88))
	var area=Rect2(bounds.position+Vector2(12,4),Vector2(bounds.size.x-24,bounds.size.y-108))
	var texture=view._tex(ROOT+PICTURES[frame()])
	var scale=minf(area.size.x/texture.get_width(),area.size.y/texture.get_height())
	var size=(texture.get_size()*minf(1.0,scale)).floor()
	var picture=Rect2((area.get_center()-size/2.0).round(),size)
	view.draw_texture_rect(texture,picture,false)
	if silent():
		view._center_text("确认继续",Rect2(bounds.position+Vector2(16,176),Vector2(bounds.size.x-32,20)),Color(.8,.8,.78))
	audit={"phase":phase(),"frame":frame(),"silent":silent(),"picture":picture,"area":area,"image":ROOT+PICTURES[frame()]}
