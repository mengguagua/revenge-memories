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
 var rows=[["部队整备","equipment","new:camp"],["当前任务","quest","new:tasks"],["世界全图","world","new:overview"],["剧情回忆","memories","memories"],["保存进度","save","new:save"],["返回标题","title","title"]]
 if ui.game.can_switch_route():rows.append(["切换队伍","equipment","new:switch"])
 rows.append(["返回大地图","return","close"])
 return rows
func open_reader():
 var mark=Rules.reading(ui.game);category=str(mark.get("category","main"));chapter=-1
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
  lines.append_array(ui._wrapped_lines(str(paragraph),width))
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
 return {"book":book,"left":left,"right":right,"title_lines":title_lines,
  "meta":Rect2(right.position+Vector2(12,10),Vector2(right.size.x-24,8)),
  "title":Rect2(right.position+Vector2(12,24),Vector2(right.size.x-24,title_height)),
  "body":Rect2(right.position+Vector2(12,30+title_height),Vector2(right.size.x-24,right.size.y-title_height-52)),
  "picture":Rect2(left.position+Vector2(10,10),Vector2(left.size.x-20,left.size.y-caption_height-37)),
  "caption":Rect2(left.position+Vector2(12,left.size.y-caption_height-24),Vector2(left.size.x-24,caption_height))}
func remember():
 if entry.is_empty():return
 Rules.remember(ui.game,str(entry.id),page,category,page_anchor())
func close_reader():
 remember();clear_motion();ui.view="memory_settings";ui.held_direction=Vector2i.ZERO
 # The ordinary world checkpoint owns gameplay state; this only adds a bookmark.
 if not ui.game.save_game():ui._notice("阅读位置未能保存",2.5)
 ui.queue_redraw()
func open_catalog():
 remember();clear_motion();ui.view="memory_catalog";chapter=-1;catalog_index=0;catalog_offset=0
 var list=filtered()
 for i in range(list.size()):
  if list[i].id==entry.get("id",""):catalog_index=i;break
 ensure_catalog_visible();ui.queue_redraw()
func filtered()->Array:
 return entries.filter(func(e):return e.category==category and (chapter<0 or int(e.chapter)==chapter))
func catalog_rows()->int:return maxi(1,floori((bounds().size.y-124)/32))
func ensure_catalog_visible():
 var count=filtered().size();catalog_index=clampi(catalog_index,0,maxi(0,count-1))
 catalog_offset=clampi(catalog_offset,0,maxi(0,count-catalog_rows()))
 if catalog_index<catalog_offset:catalog_offset=catalog_index
 if catalog_index>=catalog_offset+catalog_rows():catalog_offset=catalog_index-catalog_rows()+1
func choose_catalog():
 ensure_catalog_visible()
 var list=filtered()
 if list.is_empty() or not Rules.unlocked(ui.game,list[catalog_index]):return
 entry=list[catalog_index];page=0;ui.view="memory_reader";last_bounds=Rect2();reflow();ui.queue_redraw()
func turn(step:int):
 reflow()
 if turn_left>0 or entry.is_empty():return
 var next=clampi(page+step,0,spreads.size()-1)
 if next==page:return
 # Capture the old spread at its exact native proportions. Only its rectangular
 # visible region changes; neither text nor illustrations are squeezed.
 if DisplayServer.get_name()!="headless" and not ui.get_meta("memory_no_animation",false):
  var image=ui.get_viewport().get_texture().get_image()
  if image!=null and not image.is_empty():
   var logical=Vector2i(ui.get_viewport_rect().size);image.resize(logical.x,logical.y,Image.INTERPOLATE_NEAREST)
   var region=Rect2i(geometry().book.position+ui._canvas_offset(),geometry().book.size)
   snapshot=ImageTexture.create_from_image(image.get_region(region));turn_left=.38
 page=next;turn_direction=step;remember();ui.queue_redraw()
func process(delta:float):
 if ui.view=="memory_reader":reflow()
 if turn_left>0:turn_left=maxf(0,turn_left-delta);ui.queue_redraw()
 if turn_left==0:snapshot=null
func clear_motion():
 snapshot=null;turn_left=0;pointer_active=false;pointer_dragged=false
func cancel():
 if ui.view=="memory_reader":close_reader()
 elif ui.view=="memory_catalog":ui.view="memory_reader";clear_motion()
 else:ui.view="world";clear_motion();ui.held_direction=Vector2i.ZERO
 ui.queue_redraw()
func accept():
 if ui.view=="memory_reader":turn(1)
 elif ui.view=="memory_catalog":choose_catalog()
 else:
  var item=settings_items()[clampi(selected,0,settings_items().size()-1)]
  if item[2]=="memories":open_reader()
  elif item[2]=="close":cancel()
  else:ui.view="world";clear_motion();ui._menu_action(item[2],"world_system")
 ui.queue_redraw()
func direction(d:Vector2i):
 if ui.view=="memory_reader":turn(d.x if d.x!=0 else d.y)
 elif ui.view=="memory_catalog":
  if d.x!=0:
   category=CATEGORIES[posmod(CATEGORIES.find(category)+d.x,3)];catalog_index=0;catalog_offset=0
  else:catalog_index+=d.y;ensure_catalog_visible()
 else:selected=posmod(selected+(d.x if d.x!=0 else d.y*(2 if two_columns() else 1)),settings_items().size())
 ui.queue_redraw()
func two_columns()->bool:return bool(ui.get_meta("phone",false)) and bounds().size.x>=320
func settings_rect()->Rect2:
 var count=settings_items().size();var rows=ceili(count/2.0) if two_columns() else count
 var height=234 if not two_columns() and count>7 else 40+rows*27
 var size=Vector2(minf(bounds().size.x-16,310 if two_columns() else 214),height)
 return Rect2((bounds().get_center()-size/2).floor(),size)
func settings_button(i:int)->Rect2:
 var r=settings_rect();var columns=2 if two_columns() else 1;var w=floorf((r.size.x-24-(4 if columns==2 else 0))/columns)
 var crowded=columns==1 and settings_items().size()>7
 var step=25 if crowded else 27;var height=24 if crowded else 26
 return Rect2(r.position+Vector2(12+(i%columns)*(w+4),28+int(i/columns)*step),Vector2(w,height))
func header_button(right:bool)->Rect2:
 var b=bounds();return Rect2(b.end.x-75 if right else b.position.x+6,b.position.y+3,69,26)
func footer_button(right:bool)->Rect2:
 var b=bounds();return Rect2(b.get_center().x+40 if right else b.get_center().x-106,b.end.y-32,66,28)
func mouse(at:Vector2):
 if ui.view=="memory_settings":
  for i in range(settings_items().size()):
   if settings_button(i).has_point(at):selected=i;accept();return
  return
 if header_button(false).has_point(at):cancel() if ui.view=="memory_reader" else close_reader();return
 if header_button(true).has_point(at):open_catalog() if ui.view=="memory_reader" else cancel();return
 if ui.view=="memory_reader":
  for right in [false,true]:
   if footer_button(right).has_point(at):turn(1 if right else -1);return
  var g=geometry()
  if g.left.has_point(at):turn(-1)
  elif g.right.has_point(at):turn(1)
 else:
  for control in controls:
   if control.rect.has_point(at):
    match control.kind:
     "category":category=control.value;catalog_index=0;catalog_offset=0
     "chapter":chapter=control.value;catalog_index=0;catalog_offset=0
     "row":catalog_index=control.value;choose_catalog()
     "scroll":catalog_index+=control.value*catalog_rows();ensure_catalog_visible()
    ui.queue_redraw();return
func pointer(at:Vector2,pressed:bool,drag:bool=false):
 if drag:
  if not pointer_active:return
  var delta=at-pointer_last;pointer_last=at
  if at.distance_to(pointer_start)>8:pointer_dragged=true
  if ui.view=="memory_catalog" and absf(at.y-pointer_start.y)>16:
   catalog_index+=-1 if delta.y<0 else 1;ensure_catalog_visible();pointer_start=at;ui.queue_redraw()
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
  elif key==KEY_TAB and ui.view=="memory_reader":open_catalog()
 elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
  if event.button_index==MOUSE_BUTTON_LEFT:pointer(event.position-ui._canvas_offset(),event.pressed)
  elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and ui.view=="memory_catalog":
   catalog_index+=-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1;ensure_catalog_visible();ui.queue_redraw()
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
func draw_settings():
 var r=settings_rect();panel(r);label("设置",Rect2(r.position+Vector2(12,10),Vector2(r.size.x-24,14)))
 var rows=settings_items()
 for i in range(rows.size()):
  var b=settings_button(i);panel(b,i==selected)
  var icon=ui._tex(ASSET+"settings-icons/"+rows[i][1]+".png")
  ui.draw_texture(icon,Vector2(b.position.x+9,b.get_center().y-8).round())
  label(rows[i][0],Rect2(b.position+Vector2(30,7),Vector2(b.size.x-60,b.size.y-14)),true,Art.GOLD if i==selected else Art.INK)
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
 label(NAMES[entry.category],g.meta,true,MUTED,false)
 for i in range(g.title_lines.size()):label(g.title_lines[i],Rect2(g.title.position+Vector2(0,i*16),Vector2(g.title.size.x,12)),false,INK)
 var lines=spreads[page]
 for i in range(lines.size()):
  if not str(lines[i]).is_empty():label(lines[i],Rect2(g.body.position+Vector2(0,i*16),Vector2(g.body.size.x,12)),false,INK,false)
 label("%02d"%(page*2+1),Rect2(g.left.get_center().x-10,g.left.end.y-20,20,8),true,MUTED)
 label("%02d"%(page*2+2),Rect2(g.right.get_center().x-10,g.right.end.y-20,20,8),true,MUTED)
 if snapshot!=null and turn_left>0:
  var progress=floorf((1.0-turn_left/.38)*12)/12;var cut=floorf(g.book.size.x*(1.0-progress));var x=0.0 if turn_direction>0 else g.book.size.x-cut
  ui.draw_texture_rect_region(snapshot,Rect2(g.book.position+Vector2(x,0),Vector2(cut,g.book.size.y)),Rect2(x,0,cut,g.book.size.y))
  var edge_x=g.book.position.x+cut-6 if turn_direction>0 else g.book.end.x-cut-6
  ui.draw_rect(Rect2(edge_x-4,g.book.position.y,16,g.book.size.y),Color(.12,.09,.05,.12))
  ui.draw_texture_rect(edge,Rect2(edge_x,g.book.position.y,12,g.book.size.y),true)
 button("上一页",footer_button(false),false,page>0);button("下一页",footer_button(true),false,page+1<spreads.size())
 label("第 %d / %d 页"%[page+1,spreads.size()],Rect2(b.get_center().x-39,b.end.y-29,78,22),true,Art.GOLD)
 audit={"view":ui.view,"book":g.book,"picture":picture,"picture_area":g.picture,"body":g.body,"page":page,"pages":spreads.size(),"entry":entry.id,"image_size":t.get_size(),"turning":turn_left>0}
func draw_catalog():
 var b=bounds();var panel=Rect2(b.position+Vector2(6,3),b.size-Vector2(12,6));panel(panel)
 button("返回设置",header_button(false));label("故事目录",Rect2(b.get_center().x-44,b.position.y+5,88,22));button("回到书页",header_button(true))
 var w=floorf((panel.size.x-24-6)/3)
 for i in range(3):
  var c=CATEGORIES[i];var all=entries.filter(func(e):return e.category==c);var count=all.filter(func(e):return Rules.unlocked(ui.game,e)).size()
  var r=Rect2(panel.position+Vector2(12+i*(w+3),32),Vector2(w,26))
  button(NAMES[c]+" %d/%d"%[count,all.size()],r,category==c);controls.append({"kind":"category","value":c,"rect":r})
 var cw=floorf((panel.size.x-24)/7)
 for i in range(7):
  var r=Rect2(panel.position+Vector2(12+i*cw,61),Vector2(cw-1,23));var value=i-1
  button(["全部","序章","一章","二章","三章","四章","五章"][i],r,chapter==value);controls.append({"kind":"chapter","value":value,"rect":r})
 ensure_catalog_visible();var list=filtered();var rows=catalog_rows()
 for slot in range(rows):
  var index=catalog_offset+slot
  if index>=list.size():break
  var e=list[index];var known=Rules.unlocked(ui.game,e);var r=Rect2(panel.position+Vector2(12,87+slot*32),Vector2(panel.size.x-24,31))
  panel(r,index==catalog_index)
  label("序章" if int(e.chapter)==0 else "第%d章"%int(e.chapter),Rect2(r.position+Vector2(8,9),Vector2(32,12)),true,Art.MUTED)
  var title=str(e.title) if known else "未收录的故事";var lines=ui._small_lines(title,r.size.x-102)
  for n in range(lines.size()):label(lines[n],Rect2(r.position+Vector2(44,roundf((r.size.y-lines.size()*10)/2)+n*10),Vector2(r.size.x-102,8)),true,Art.INK if known else Art.MUTED,false)
  label("已收录" if known else "未经历",Rect2(r.end.x-50,r.position.y+9,42,12),true,Art.GOLD if known else Art.MUTED)
  controls.append({"kind":"row","value":index,"rect":r})
 for right in [false,true]:
  var r=footer_button(right);button("下一组" if right else "上一组",r);controls.append({"kind":"scroll","value":1 if right else -1,"rect":r})
 label("%d / %d"%[mini(catalog_offset+rows,list.size()),list.size()],Rect2(b.get_center().x-36,b.end.y-29,72,22),true,Art.MUTED)
 audit={"view":ui.view,"category":category,"chapter":chapter,"rows":rows,"offset":catalog_offset,"count":list.size(),"catalog_index":catalog_index}
func draw():
 art.audit.clear();controls.clear();background()
 if ui.view=="memory_settings":draw_settings()
 elif ui.view=="memory_catalog":draw_catalog()
 else:draw_reader()
 text_audit=art.audit.duplicate()
