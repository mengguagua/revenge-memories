extends RefCounted
## Native pixel storybook: fixed-scale text and corners, aspect-fit illustrations.
const Rules=preload("res://core/story_memory_rules.gd")
const Art=preload("res://core/journey_art.gd")
const ASSET="res://assets/story-memories/"
const VIEWS=["memory_settings","memory_reader","memory_catalog"]
const CATEGORIES=["main","side","background"]
const NAMES={"main":"主线旅程","side":"支线见闻","background":"背景故事"}
const INK=Color("503f2e")
const MUTED=Color("8b7455")
var ui
var art
var entries:Array=[]
var selected=3
var category="main"
var chapter=-1
var catalog_index=0
var catalog_offset=0
var chapter_offset=0
var catalog_focus="entries"
var catalog_keyboard=false
var entry:Dictionary={}
var spreads:Array=[]
var page=0
var last_bounds=Rect2()
var snapshot:Texture2D
var turn_left=0.0
var turn_direction=1
var pointer_start=Vector2.ZERO
var pointer_last=Vector2.ZERO
var pointer_active=false
var pointer_dragged=false
var audit:Dictionary={}
var text_audit:Array=[]
var controls:Array=[]
var paper_center:AtlasTexture
var resume_anchor=-1
var edge:AtlasTexture
var catalog_initialized=false

func click(key:String="menu_confirm"):
 ui.audio.play_sfx(key)

func _init(owner):
 ui=owner;art=Art.new(ui);entries=Rules.data().stories
 paper_center=AtlasTexture.new();paper_center.atlas=ui._tex(ASSET+"paper.png");paper_center.region=Rect2(10,10,76,76)
 edge=AtlasTexture.new();edge.atlas=ui._tex(ASSET+"page-turn-edge.png");edge.region=Rect2(0,0,12,16)
func active()->bool:return ui.view in VIEWS
func immersive()->bool:return ui.view in ["memory_reader","memory_catalog"]
func bounds()->Rect2:return ui._visible_native_rect()
func open_settings():
 clear_motion();selected=3;ui._clear_menu();ui.view="memory_settings";ui.held_direction=Vector2i.ZERO;ui.queue_redraw()
func settings_items()->Array:
 var rows=[["部队整备","equipment","new:camp"],["当前任务","quest","new:tasks"],["世界全图","world","new:overview"],["剧情回忆","memories","memories"],["生命链接","life-link","life_link"],["保存进度","save","new:save"],["返回标题","title","title"],["商店","shop","new:shop"]]
 if ui.game.can_switch_route():rows.append(["切换队伍","equipment","new:switch"])
 return rows
func open_reader():
 var mark=Rules.reading(ui.game)
 if not catalog_initialized:category=str(mark.get("category","main"));chapter=-1
 var id=str(mark.get("id",""));entry={}
 for e in entries:
  if e.id==id and Rules.unlocked(ui.game,e):entry=e;break
 if entry.is_empty():
  for e in entries:
   if Rules.unlocked(ui.game,e):entry=e;category=e.category;break
 ui.view="memory_reader";clear_motion();last_bounds=Rect2();page=int(mark.get("page",0));resume_anchor=int(mark.get("anchor",-1));reflow();ui.queue_redraw()
func reflow():
 var b=bounds()
 if b==last_bounds:return
 var anchor=resume_anchor
 if anchor<0 and last_bounds.has_area() and not spreads.is_empty():anchor=page_anchor()
 resume_anchor=-1
 clear_motion();last_bounds=b;spreads.clear()
 if entry.is_empty():page=0;return
 var g=geometry();var width=g.body.size.x;var capacity=maxi(1,floori(g.body.size.y/16))
 var lines=[]
 for paragraph in Rules.paragraphs(ui.game,entry):
  if not lines.is_empty():lines.append("")
  if str(paragraph)==Rules.REDACTED:lines.append(Rules.REDACTED);lines.append(Rules.REDACTED)
  else:lines.append_array(ui._wrapped_lines(str(paragraph),width))
 while not lines.is_empty():
  var chunk=lines.slice(0,capacity);lines=lines.slice(capacity)
  while not chunk.is_empty() and chunk[-1]=="":chunk.pop_back()
  while not lines.is_empty() and lines[0]=="":lines.pop_front()
  if not chunk.is_empty():spreads.append(chunk)
 if spreads.is_empty():spreads.append(["尚未收录剧情。"])
 page=clampi(page,0,spreads.size()-1)
 if anchor>=0:
  var cursor=0
  for n in range(spreads.size()):
   if cursor>anchor:break
   page=n
   for line in spreads[n]:cursor+=str(line).length()
func page_anchor()->int:
 var count=0
 for n in range(mini(page,spreads.size())):
  for line in spreads[n]:count+=str(line).length()
 return count
func geometry()->Dictionary:
 var b=bounds();var book=Rect2(b.position+Vector2(6,32),Vector2(b.size.x-12,b.size.y-68))
 var half=floorf((book.size.x-4)/2)
 var left=Rect2(book.position,Vector2(half,book.size.y));var right=Rect2(Vector2(book.position.x+half+4,book.position.y),Vector2(book.size.x-half-4,book.size.y))
 var title_lines=ui._wrapped_lines(str(entry.get("title","")),right.size.x-24)
 var title_height=maxi(12,title_lines.size()*16-4)
 var caption_height=maxi(8,ui._small_lines(str(entry.get("title","")),left.size.x-24).size()*10-2)
 var meta_lines=ui._small_lines(NAMES.get(entry.get("category","main"),"")+str(entry.get("time_label","")),right.size.x-24)
 var meta_height=maxi(8,meta_lines.size()*10-2)
 return {"book":book,"left":left,"right":right,"title_lines":title_lines,"meta_lines":meta_lines,
  "meta":Rect2(right.position+Vector2(12,10),Vector2(right.size.x-24,meta_height)),
  "title":Rect2(right.position+Vector2(12,16+meta_height),Vector2(right.size.x-24,title_height)),
  "body":Rect2(right.position+Vector2(12,22+meta_height+title_height),Vector2(right.size.x-24,right.size.y-title_height-44-meta_height)),
  "picture":Rect2(left.position+Vector2(10,10),Vector2(left.size.x-20,left.size.y-caption_height-37)),
  "caption":Rect2(left.position+Vector2(12,left.size.y-caption_height-24),Vector2(left.size.x-24,caption_height))}
func remember():
 if entry.is_empty():return
 Rules.remember(ui.game,str(entry.id),page,str(entry.category),page_anchor())
func close_reader():
 remember();clear_motion();ui.view="memory_settings";ui.held_direction=Vector2i.ZERO
 # The ordinary world checkpoint owns gameplay state; this only adds a bookmark.
 if not ui.game.save_game():ui._notice("阅读位置未能保存",2.5)
 ui.queue_redraw()
func open_catalog():
 click();remember();clear_motion();ui.view="memory_catalog";catalog_focus="entries";catalog_keyboard=false
 if not catalog_initialized:
  chapter=-1;catalog_index=0;catalog_offset=0;chapter_offset=0;catalog_initialized=true
 var list=filtered()
 for i in range(list.size()):
  if list[i].id==entry.get("id",""):catalog_index=i;break
 ensure_catalog_visible();ui.queue_redraw()
func filtered()->Array:
 return entries.filter(func(e):return e.category==category and (chapter<0 or int(e.chapter)==chapter))
func catalog_rows()->int:return catalog_visible().size()
func catalog_chapters()->Array:
 var values=[]
 for e in entries:
  if e.category==category and not values.has(int(e.chapter)):values.append(int(e.chapter))
 values.sort();values.push_front(-1);return values
func chapter_name(value:int)->String:
 if value<0:return "全部故事"
 if value==0:return "世界旧闻" if category=="background" else "序章"
 return "第"+["一","二","三","四","五"][value-1]+"章"
func catalog_geometry()->Dictionary:
 var b=bounds();var r=Rect2(b.position+Vector2(5,5),b.size-Vector2(10,10));var inner=r.grow(-14)
 var legend="主线按旅程收录 · 支线按实际经历收录 · 旧事随线索解锁"
 var legend_lines=ui._small_lines(legend,inner.size.x);var legend_height=legend_lines.size()*12+5
 var body_top=r.position.y+90;var bottom=r.end.y-12-legend_height;var sidebar=80 if b.size.x>=360 else 60
 var chapters_rect=Rect2(inner.position.x,body_top,sidebar,bottom-body_top)
 var list=Rect2(chapters_rect.end.x+10,body_top+20,inner.end.x-chapters_rect.end.x-14,bottom-body_top-20)
 return {"panel":r,"inner":inner,"header":Rect2(inner.position.x,r.position.y+12,inner.size.x,34),
  "settings":Rect2(inner.end.x-134,r.position.y+12,64,34),
  "close":Rect2(inner.end.x-64,r.position.y+12,64,34),"tabs_y":r.position.y+51,
  "chapters":chapters_rect,"chapter_rows":maxi(1,floori((chapters_rect.size.y-2)/36)),
  "list":list,"count":Rect2(chapters_rect.end.x+8,body_top,inner.end.x-chapters_rect.end.x-8,18),
  "legend":Rect2(inner.position.x,bottom,inner.size.x,legend_height),"legend_lines":legend_lines}
func catalog_row_data(e:Dictionary)->Dictionary:
 var list=catalog_geometry().list;var known=Rules.unlocked(ui.game,e);var width=list.size.x-40
 var title=ui._wrapped_lines(str(e.title) if known else "尚未解锁的故事",width)
 var subtitle=ui._small_lines(str(e.chapterTitle) if known else str(e.get("unlock_hint",chapter_name(int(e.chapter))+" · 随旅途解锁")),width)
 return {"title":title,"subtitle":subtitle,"height":maxi(42,title.size()*16+subtitle.size()*12+14),"known":known}
func catalog_visible()->Array:
 var list=filtered();var area=catalog_geometry().list;var rows=[];var y=area.position.y
 for index in range(catalog_offset,list.size()):
  var data=catalog_row_data(list[index]);var height=float(data.height)
  if y+height>area.end.y:break
  rows.append({"index":index,"rect":Rect2(area.position.x,y,area.size.x,height),"data":data});y+=height
 return rows
func change_category(value:String):
 click()
 category=value;chapter=-1;catalog_index=0;catalog_offset=0;chapter_offset=0;ui.queue_redraw()
func change_chapter(value:int):
 click()
 chapter=value;catalog_index=0;catalog_offset=0;ui.queue_redraw()
func scroll_chapters(step:int):
 var total=catalog_chapters().size();var shown=int(catalog_geometry().chapter_rows)
 chapter_offset=clampi(chapter_offset+step,0,maxi(0,total-shown));ui.queue_redraw()
func step_chapter(step:int):
 var values=catalog_chapters();var index=clampi(values.find(chapter)+step,0,values.size()-1)
 change_chapter(int(values[index]));var shown=int(catalog_geometry().chapter_rows)
 if index<chapter_offset:chapter_offset=index
 if index>=chapter_offset+shown:chapter_offset=index-shown+1

func ensure_catalog_visible():
 var count=filtered().size();catalog_index=clampi(catalog_index,0,maxi(0,count-1));catalog_offset=clampi(catalog_offset,0,maxi(0,count-1))
 if catalog_index<catalog_offset:catalog_offset=catalog_index
 for attempt in range(count):
  var rows=catalog_visible()
  if rows.is_empty() or catalog_index<=int(rows[-1].index):break
  catalog_offset+=1

func choose_catalog():
 ensure_catalog_visible()
 var list=filtered()
 if list.is_empty() or not Rules.unlocked(ui.game,list[catalog_index]):click("menu_cancel");return
 click()
 entry=list[catalog_index];page=0;ui.view="memory_reader";last_bounds=Rect2();reflow();ui.queue_redraw()
func adjacent_story(step:int)->Dictionary:
 var kind=str(entry.get("category",""))
 if kind not in ["main","background"]:return {}
 var list=entries.filter(func(e):return e.category==kind and Rules.unlocked(ui.game,e))
 var index=-1
 for i in range(list.size()):
  if list[i].id==entry.get("id",""):index=i;break
 var target=index+step
 return list[target] if index>=0 and target>=0 and target<list.size() else {}
func can_turn(step:int)->bool:
 return page+step>=0 and page+step<spreads.size() or not adjacent_story(step).is_empty()
func turn(step:int):
 reflow()
 if turn_left>0 or entry.is_empty():return
 var next=clampi(page+step,0,spreads.size()-1)
 var adjacent={}
 if next==page:
  adjacent=adjacent_story(step)
  if adjacent.is_empty():click("menu_cancel");return
 click()
 # Capture the old spread at its exact native proportions. Only its rectangular
 # visible region changes; neither text nor illustrations are squeezed.
 if DisplayServer.get_name()!="headless" and not ui.get_meta("memory_no_animation",false):
  var image=ui.get_viewport().get_texture().get_image()
  if image!=null and not image.is_empty():
   var logical=Vector2i(ui.get_viewport_rect().size);image.resize(logical.x,logical.y,Image.INTERPOLATE_NEAREST)
   var region=Rect2i(geometry().book.position+ui._canvas_offset(),geometry().book.size)
   snapshot=ImageTexture.create_from_image(image.get_region(region));turn_left=.38
 if adjacent.is_empty():page=next
 else:
  var old_snapshot=snapshot;var old_turn=turn_left
  entry=adjacent;page=0;last_bounds=Rect2();reflow()
  page=0 if step>0 else spreads.size()-1
  snapshot=old_snapshot;turn_left=old_turn
 turn_direction=step;remember();ui.queue_redraw()
func process(delta:float):
 if ui.view=="memory_reader":reflow()
 if turn_left>0:turn_left=maxf(0,turn_left-delta);ui.queue_redraw()
 if turn_left==0:snapshot=null
func clear_motion():
 snapshot=null;turn_left=0;pointer_active=false;pointer_dragged=false
func cancel():
 click("menu_cancel")
 if ui.view=="memory_reader":close_reader()
 elif ui.view=="memory_catalog":ui.view="memory_reader";clear_motion()
 else:ui.view="world";clear_motion();ui.held_direction=Vector2i.ZERO
 ui.queue_redraw()
func accept():
 if ui.view=="memory_reader":turn(1)
 elif ui.view=="memory_catalog":
  if catalog_focus=="settings":click("menu_cancel");close_reader()
  elif catalog_focus=="close":cancel()
  else:choose_catalog()
 else:
  click()
  var item=settings_items()[clampi(selected,0,settings_items().size()-1)]
  if item[2]=="memories":open_reader()
  elif item[2]=="life_link":ui.life_link_screen.open()
  else:ui.view="world";clear_motion();ui._menu_action(item[2],"world_system")
 ui.queue_redraw()
func direction(d:Vector2i):
 if ui.view=="memory_reader":turn(d.x if d.x!=0 else d.y)
 elif ui.view=="memory_catalog":
  catalog_keyboard=true
  if catalog_focus in ["settings","close"]:click("menu_move");catalog_focus="close" if catalog_focus=="settings" else "settings"
  elif catalog_focus=="tabs":change_category(CATEGORIES[posmod(CATEGORIES.find(category)+(d.x if d.x!=0 else d.y),3)])
  elif catalog_focus=="chapters" or d.x!=0:step_chapter(d.x if d.x!=0 else d.y)
  else:click("menu_move");catalog_index+=d.y;ensure_catalog_visible()
 else:click("menu_move");selected=posmod(selected+(d.x if d.x!=0 else d.y*(2 if two_columns() else 1)),settings_items().size())
 ui.queue_redraw()

func two_columns()->bool:return true
func settings_rect()->Rect2:
 var layout=settings_layout();return Rect2((bounds().get_center()-layout.size/2).floor(),layout.size)
func settings_layout()->Dictionary:
 var count=settings_items().size();var crowded=count>8
 var edge_=6;var px=8;var py=6;var title=20;var gap=7
 var height=28 if crowded else 32;var row_gap=3 if crowded else 4
 var rows=ceili(count/2.0)
 var size=Vector2(minf(bounds().size.x-16,326),edge_*2+py*2+title+gap+rows*height+(rows-1)*row_gap)
 return {"size":size,"edge":edge_,"px":px,"py":py,"title":title,"gap":gap,"row_height":height,"row_gap":row_gap}

func settings_button(i:int)->Rect2:
 var r=settings_rect();var layout=settings_layout();var inset=layout.edge+layout.px
 var columns=2 if two_columns() else 1;var w=floorf((r.size.x-inset*2-(6 if columns==2 else 0))/columns)
 var row=int(i/2)
 var x=floorf(r.get_center().x-w/2) if i==settings_items().size()-1 and settings_items().size()%2==1 else r.position.x+inset+(i%2)*(w+6)
 var top=r.position.y+layout.edge+layout.py+layout.title+layout.gap
 return Rect2(x,top+row*(layout.row_height+layout.row_gap),w,layout.row_height)
func settings_icon(i:int)->Rect2:
 var r=settings_button(i);return Rect2(Vector2(r.position.x+6,r.get_center().y-8).round(),Vector2(16,16))

func header_button(right:bool)->Rect2:
 var b=bounds();return Rect2(b.end.x-75 if right else b.position.x+6,b.position.y+3,69,26)
func footer_button(right:bool)->Rect2:
 var b=bounds();return Rect2(b.get_center().x+40 if right else b.get_center().x-106,b.end.y-32,66,28)
func mouse(at:Vector2):
 if ui.view=="memory_settings":
  for i in range(settings_items().size()):
   if settings_button(i).has_point(at):selected=i;accept();return
  return
 if ui.view=="memory_reader":
  if header_button(false).has_point(at):cancel();return
  if header_button(true).has_point(at):open_catalog();return
  for right in [false,true]:
   if footer_button(right).has_point(at):turn(1 if right else -1);return
  var g=geometry()
  if g.left.has_point(at):turn(-1)
  elif g.right.has_point(at):turn(1)
 else:
  if catalog_geometry().settings.has_point(at):click("menu_cancel");close_reader();return
  if catalog_geometry().close.has_point(at):cancel();return
  catalog_keyboard=false
  for control in controls:
   if control.rect.has_point(at):
    match control.kind:
     "category":change_category(control.value)
     "chapter":change_chapter(control.value)
     "row":catalog_index=control.value;choose_catalog()
     "scrollbar":
      click("menu_move")
      catalog_index=clampi(floori((at.y-control.rect.position.y)/control.rect.size.y*filtered().size()),0,maxi(0,filtered().size()-1));ensure_catalog_visible()
    ui.queue_redraw();return

func pointer(at:Vector2,pressed:bool,drag:bool=false):
 if drag:
  if not pointer_active:return
  var delta=at-pointer_last;pointer_last=at
  if at.distance_to(pointer_start)>8:pointer_dragged=true
  if ui.view=="memory_catalog" and absf(at.y-pointer_start.y)>16:
   if catalog_geometry().chapters.has_point(pointer_start):scroll_chapters(1 if delta.y<0 else -1)
   else:catalog_index+=-1 if delta.y<0 else 1;ensure_catalog_visible()
   pointer_start=at;ui.queue_redraw()
  return
 if pressed:
  if pointer_active:return
  pointer_active=true;pointer_start=at;pointer_last=at;pointer_dragged=false;return
 if not pointer_active:return
 var delta=at-pointer_start;var moved=pointer_dragged;pointer_active=false
 if ui.view=="memory_reader" and absf(delta.x)>=22 and absf(delta.x)>absf(delta.y)*1.25:turn(1 if delta.x<0 else -1)
 elif not moved:mouse(at)
func input(event:InputEvent):
 if event is InputEventKey and event.pressed and not event.echo:
  var key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
  if key in [KEY_X,KEY_ESCAPE,KEY_S]:cancel()
  elif key in [KEY_Z,KEY_ENTER,KEY_SPACE]:accept()
  elif key in [KEY_LEFT,KEY_PAGEUP]:direction(Vector2i.LEFT)
  elif key in [KEY_RIGHT,KEY_PAGEDOWN]:direction(Vector2i.RIGHT)
  elif key==KEY_UP:direction(Vector2i.UP)
  elif key==KEY_DOWN:direction(Vector2i.DOWN)
  elif key==KEY_TAB:
   if ui.view=="memory_reader":open_catalog()
   elif ui.view=="memory_catalog":
    var targets=["tabs","chapters","entries","settings","close"]
    catalog_focus=targets[posmod(targets.find(catalog_focus)+(-1 if event.shift_pressed else 1),targets.size())];catalog_keyboard=true;ui.queue_redraw()
 elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
  if event.button_index==MOUSE_BUTTON_LEFT:pointer(event.position-ui._canvas_offset(),event.pressed)
  elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and ui.view=="memory_catalog":
   if catalog_geometry().chapters.has_point(event.position-ui._canvas_offset()):scroll_chapters(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
   else:catalog_index+=-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1;ensure_catalog_visible();ui.queue_redraw()
 elif event is InputEventMouseMotion and pointer_active:pointer(event.position-ui._canvas_offset(),true,true)
 elif event is InputEventScreenTouch and event.index==0:pointer(event.position-ui._canvas_offset(),event.pressed)
 elif event is InputEventScreenDrag and event.index==0:pointer(event.position-ui._canvas_offset(),true,true)
func label(value:String,r:Rect2,small:bool=false,color:Color=Art.INK,center:bool=true):
 art.material_safe=Rect2();art.text(value,r,small,color,center)
func panel(r:Rect2,selected_:bool=false):
 if selected_:
  var glow=StyleBoxFlat.new();glow.bg_color=Color.TRANSPARENT;glow.shadow_color=Color(.76,.62,.36,.24);glow.shadow_size=4
  ui.draw_style_box(glow,r.grow(-2))
 var t=ui._tex("res://assets/journey-home/journal-panel.png")
 var tint=Color(1.12,1.07,.95) if selected_ else Color(.68,.76,.85)
 ui.draw_texture_rect(art.center_tile,r.grow(-4),true,tint)
 var dx=[r.position.x,r.position.x+4,r.end.x-4];var dy=[r.position.y,r.position.y+4,r.end.y-4]
 var dw=[4.0,r.size.x-8,4.0];var dh=[4.0,r.size.y-8,4.0]
 for y in range(3):
  for x in range(3):
   if x==1 and y==1:continue
   var sx=40 if x==1 else 6 if x==0 else 86;var sy=40 if y==1 else 6 if y==0 else 86
   ui.draw_texture_rect_region(t,Rect2(dx[x],dy[y],dw[x],dh[y]),Rect2(sx,sy,1 if x==1 else 4,1 if y==1 else 4),tint)
func button(value:String,r:Rect2,selected_:bool=false,enabled:bool=true):
 panel(r,selected_);label(value,r.grow(-7),true,Art.GOLD if selected_ else Art.INK if enabled else Art.MUTED)
func paper(r:Rect2):
 var t=ui._tex(ASSET+"paper.png");var s=StyleBoxTexture.new();s.texture=t
 s.set_texture_margin_all(10);s.set_content_margin_all(10);s.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_TILE;s.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
 ui.draw_style_box(s,r)
func background():
 ui._draw_world();ui.draw_rect(bounds(),Color(.025,.035,.065,.72))
func frame(r:Rect2,edge_size:int):
 var inner=r.grow(-edge_size);ui.draw_rect(inner,Color("203149"));ui.draw_texture_rect(ui._tex(ASSET+"journal-center.png"),inner,true)
 var t=ui._tex(ASSET+"journal-border.png");var dx=[r.position.x,r.position.x+edge_size,r.end.x-edge_size];var dy=[r.position.y,r.position.y+edge_size,r.end.y-edge_size]
 var dw=[float(edge_size),r.size.x-edge_size*2,float(edge_size)];var dh=[float(edge_size),r.size.y-edge_size*2,float(edge_size)]
 for y in range(3):
  for x in range(3):
   if x==1 and y==1:continue
   var sx=8 if x==1 else 0 if x==0 else 9;var sy=8 if y==1 else 0 if y==0 else 9
   ui.draw_texture_rect_region(t,Rect2(dx[x],dy[y],dw[x],dh[y]),Rect2(sx,sy,1 if x==1 else 8,1 if y==1 else 8))
func soft_focus(r:Rect2):
 var glow=StyleBoxFlat.new();glow.bg_color=Color.TRANSPARENT;glow.shadow_color=Color(.86,.76,.54,.12);glow.shadow_size=4;ui.draw_style_box(glow,r.grow(-2))
func flat_row(r:Rect2,selected_:bool):
 ui.draw_rect(r,Color("354858") if selected_ else Color("1e3045"))
 if selected_:soft_focus(r)
func flat_button(value:String,r:Rect2):
 ui.draw_rect(Rect2(r.position+Vector2(0,2),r.size),Color("0a1623"));ui.draw_rect(r,Color("26384c"));label(value,r.grow(-6),false,Color("e8d5ad"))
func scaled_label(value:String,r:Rect2,pixels:int):
 var factor=pixels/12.0;var size=Vector2(ui._text_width(value),12)*factor;var at=(r.get_center()-size/2).round();var ink=Rect2(at,size)
 art.audit.append({"text":value,"bounds":ink,"safe":r,"font":pixels})
 if not r.encloses(ink):ui.layout_errors.append("Memory heading outside safe area: "+value)
 ui.draw_set_transform(ui._canvas_offset()+at,0,Vector2(factor,factor));ui._text(value,Vector2.ZERO,Art.INK,false);ui.draw_set_transform(ui._canvas_offset())
func draw_settings():
 var r=settings_rect();var layout=settings_layout();frame(r,int(layout.edge))
 var title=Rect2(r.position+Vector2(layout.edge+layout.px,layout.edge+layout.py),Vector2(r.size.x-2*(layout.edge+layout.px),layout.title))
 scaled_label("设置",title,16 if two_columns() else 12)
 var rows=settings_items()
 var training_badge:=Rect2()
 for i in range(rows.size()):
  var b=settings_button(i);flat_row(b,i==selected)
  var icon_path:String=ui.shop_screen.CHEST if rows[i][2]=="new:shop" else ASSET+"settings-icons/"+rows[i][1]+".png"
  ui.draw_texture(ui._tex(icon_path),settings_icon(i).position)
  label(rows[i][0],Rect2(b.position+Vector2(27,4),Vector2(b.size.x-54,b.size.y-8)),ui._text_width(rows[i][0])>b.size.x-54,Color("efd6a0") if i==selected else Color("c2cbd0"))
  if rows[i][2]=="new:camp" and ui.training_badge_available():
   training_badge=Rect2(b.position+Vector2(b.size.x-12,5),Vector2(7,7))
   if not b.grow(-4).encloses(training_badge) or training_badge.intersects(art.audit.back().bounds):
    ui.layout_errors.append("Training badge overlaps settings text or border")
   ui.draw_texture(ui._tex(ui.TRAINING_BADGE),training_badge.position)
 audit={"view":ui.view,"panel":r,"columns":2 if two_columns() else 1,"items":rows.size(),"button_style":"flat","training_badge":training_badge}

func draw_reader():
 reflow();button("返回设置",header_button(false));button("故事目录",header_button(true));var b=bounds()
 label("剧情回忆",Rect2(b.get_center().x-44,b.position.y+5,88,22))
 if entry.is_empty():
  var r=Rect2(b.position+Vector2(12,38),b.size-Vector2(24,78));paper(r);label("经历故事后，这里会留下回忆。",r.grow(-14),true,INK);return
 var g=geometry();paper(g.left);paper(g.right)
 # Short, fixed-width spine. No stretched decorative image.
 ui.draw_rect(Rect2(g.left.end.x,g.book.position.y+2,4,g.book.size.y-4),Color("9b8153"))
 ui.draw_rect(Rect2(g.left.end.x+1,g.book.position.y+2,1,g.book.size.y-4),Color("d4bd87"))
 ui.draw_rect(g.picture,Color("c4b087"))
 var t=ui._tex(entry.image);var scale=minf(g.picture.size.x/t.get_width(),g.picture.size.y/t.get_height())
 var size=(t.get_size()*scale).floor();var picture=Rect2((g.picture.get_center()-size/2).floor(),size)
 ui.draw_texture_rect(t,picture,false)
 var caption=ui._small_lines(entry.title,g.caption.size.x)
 for i in range(caption.size()):label(caption[i],Rect2(g.caption.position+Vector2(0,i*10),Vector2(g.caption.size.x,8)),true,INK)
 for i in range(g.meta_lines.size()):label(g.meta_lines[i],Rect2(g.meta.position+Vector2(0,i*10),Vector2(g.meta.size.x,8)),true,MUTED,false)
 for i in range(g.title_lines.size()):label(g.title_lines[i],Rect2(g.title.position+Vector2(0,i*16),Vector2(g.title.size.x,12)),false,INK)
 var lines=spreads[page]
 for i in range(lines.size()):
  if str(lines[i])==Rules.REDACTED:
   var at=g.body.position+Vector2(0,i*16)
   for stroke in range(3):
    var points=PackedVector2Array()
    for x in range(0,int(g.body.size.x*.82),5):points.append(at+Vector2(x+stroke%2*2,3+stroke*3+posmod(x+i*7+stroke,3)))
    ui.draw_polyline(points,Color("665344"),2,false)
  elif not str(lines[i]).is_empty():label(lines[i],Rect2(g.body.position+Vector2(0,i*16),Vector2(g.body.size.x,12)),false,INK,false)
 label("%02d"%(page*2+1),Rect2(g.left.get_center().x-10,g.left.end.y-20,20,8),true,MUTED)
 label("%02d"%(page*2+2),Rect2(g.right.get_center().x-10,g.right.end.y-20,20,8),true,MUTED)
 if snapshot!=null and turn_left>0:
  var progress=floorf((1.0-turn_left/.38)*12)/12;var cut=floorf(g.book.size.x*(1.0-progress));var x=0.0 if turn_direction>0 else g.book.size.x-cut
  ui.draw_texture_rect_region(snapshot,Rect2(g.book.position+Vector2(x,0),Vector2(cut,g.book.size.y)),Rect2(x,0,cut,g.book.size.y))
  var edge_x=g.book.position.x+cut-6 if turn_direction>0 else g.book.end.x-cut-6
  ui.draw_rect(Rect2(edge_x-4,g.book.position.y,16,g.book.size.y),Color(.12,.09,.05,.12))
  ui.draw_texture_rect(edge,Rect2(edge_x,g.book.position.y,12,g.book.size.y),true)
 button("上一页",footer_button(false),false,can_turn(-1));button("下一页",footer_button(true),false,can_turn(1))
 label("第 %d / %d 页"%[page+1,spreads.size()],Rect2(b.get_center().x-39,b.end.y-29,78,22),true,Art.GOLD)
 audit={"view":ui.view,"book":g.book,"picture":picture,"picture_area":g.picture,"body":g.body,"page":page,"pages":spreads.size(),"entry":entry.id,"image_size":t.get_size(),"turning":turn_left>0}
func draw_catalog():
 ensure_catalog_visible();var g=catalog_geometry();frame(g.panel,6)
 label("故事目录",Rect2(g.header.position+Vector2(0,9),Vector2(g.header.size.x-142,16)),false,Art.INK,false)
 flat_button("回到设置",g.settings)
 flat_button("回到书页",g.close)
 if catalog_keyboard and catalog_focus in ["settings","close"]:soft_focus(g[catalog_focus])
 var width=floorf((g.inner.size.x-6)/3)
 for i in range(3):
  var c=CATEGORIES[i];var r=Rect2(g.inner.position.x+i*(width+3),g.tabs_y,width,34)
  ui.draw_rect(r,Color("b49c70") if category==c else Color("24384b"))
  if catalog_keyboard and catalog_focus=="tabs" and category==c:soft_focus(r)
  label(NAMES[c],r.grow(-6),false,Color("162331") if category==c else Color("b6c2c9"))
  controls.append({"kind":"category","value":c,"rect":r})
 var chapters=catalog_chapters();var shown=int(g.chapter_rows);chapter_offset=clampi(chapter_offset,0,maxi(0,chapters.size()-shown))
 for slot in range(shown):
  var index=chapter_offset+slot
  if index>=chapters.size():break
  var value=int(chapters[index]);var r=Rect2(g.chapters.position+Vector2(2,2+slot*36),Vector2(g.chapters.size.x-4,34))
  if chapter==value:ui.draw_rect(r,Color("3a4b5a"));soft_focus(r)
  label(chapter_name(value),r.grow(-4),g.chapters.size.x<80,Color("efd8a7") if chapter==value else Color("91a5b7"))
  controls.append({"kind":"chapter","value":value,"rect":r})
 var all=entries.filter(func(e):return e.category==category);var count=all.filter(func(e):return Rules.unlocked(ui.game,e)).size()
 label(NAMES[category]+" · 已收录 %d / %d 则"%[count,all.size()],g.count,true,Color("879caa"),false)
 var list=filtered();var visible=catalog_visible()
 for row in visible:
  var index=int(row.index);var e=list[index];var r:Rect2=row.rect;var data=row.data;var reading=e.id==entry.get("id","")
  if reading:ui.draw_rect(r,Color("384956"))
  elif catalog_keyboard and catalog_focus=="entries" and index==catalog_index:ui.draw_rect(r,Color("304351"));soft_focus(r)
  ui.draw_rect(Rect2(r.position.x,r.end.y-1,r.size.x,1),Color(100.0/255,115.0/255,123.0/255,.13))
  var text_width=r.size.x-40
  for n in range(data.title.size()):label(data.title[n],Rect2(r.position+Vector2(5,8+n*16),Vector2(text_width,12)),false,Art.INK if data.known else Art.MUTED,false)
  var sy=6+data.title.size()*16+4
  for n in range(data.subtitle.size()):label(data.subtitle[n],Rect2(r.position+Vector2(5,sy+n*12),Vector2(text_width,8)),true,Color("90a5b5"),false)
  label("正在读" if reading else "已收录" if data.known else "未收录",Rect2(r.end.x-29,r.position.y+6,24,r.size.y-12),true,Color("c7b282"))
  controls.append({"kind":"row","value":index,"rect":r})
 if list.size()>visible.size() and not visible.is_empty():
  var h=maxf(10,g.list.size.y*visible.size()/maxi(1,list.size()));var y=g.list.position.y+(g.list.size.y-h)*catalog_offset/maxi(1,list.size()-visible.size())
  ui.draw_rect(Rect2(g.list.end.x+2,g.list.position.y,2,g.list.size.y),Color("132233"));ui.draw_rect(Rect2(g.list.end.x+2,y,2,h),Color("536576"))
  controls.append({"kind":"scrollbar","value":0,"rect":Rect2(g.list.end.x,g.list.position.y,6,g.list.size.y)})
 for n in range(g.legend_lines.size()):label(g.legend_lines[n],Rect2(g.legend.position+Vector2(0,5+n*12),Vector2(g.legend.size.x,8)),true,Color("91a5b5"))
 audit={"view":ui.view,"panel":g.panel,"category":category,"chapter":chapter,"rows":visible.size(),"offset":catalog_offset,"count":list.size(),"catalog_index":catalog_index,"layout":"chapter-sidebar","list":g.list,"chapters":g.chapters}

func draw():
 art.audit.clear();controls.clear();background()
 if ui.view=="memory_settings":draw_settings()
 elif ui.view=="memory_catalog":draw_catalog()
 else:draw_reader()
 text_audit=art.audit.duplicate()
