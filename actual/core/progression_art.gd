extends RefCounted
const INK=Color("edf3ff")
const GOLD=Color("c5dcff")
const MUTED=Color("a9bbd8")
const GREEN=Color("b4dbbf")
var ui
var audit=[]
var surfaces=[]
var icon_audit=[]
var surface_audit=[]
var icon_crops={}
var profile_style := false
var profile_focus := StyleBoxFlat.new()
func _init(owner):
 ui=owner
 profile_focus.bg_color=Color.TRANSPARENT
 profile_focus.shadow_color=Color(.68,.53,.31,.40)
 profile_focus.shadow_size=4
func panel(r:Rect2,selected:bool=false,kind:String="panel"):
 surfaces.append(r.grow(-8))
 surface_audit.append({"bounds":r,"safe":r.grow(-8),"kind":kind,"selected":selected})
 if profile_style:
  _profile_panel(r,selected,kind)
  return
 var t=ui._tex("res://assets/progression-traits-blue-20261114/"+(("button-selected" if kind=="button" else "selected") if selected else kind)+".png")
 var m=6;var sx=[0,int(t.get_width()/2),t.get_width()-m];var sy=[0,int(t.get_height()/2),t.get_height()-m]
 var dx=[r.position.x,r.position.x+m,r.end.x-m];var dy=[r.position.y,r.position.y+m,r.end.y-m]
 var dw=[m,r.size.x-2*m,m];var dh=[m,r.size.y-2*m,m]
 for y in range(3):
  for x in range(3):
   ui.draw_texture_rect_region(t,Rect2(dx[x],dy[y],dw[x],dh[y]),Rect2(sx[x],sy[y],1 if x==1 else m,1 if y==1 else m))
func _profile_panel(r:Rect2,selected:bool,kind:String):
 match kind:
  "panel":
   ui._panel(r)
  "card":
   ui.draw_rect(r,Color("2b364a") if selected else Color("1d283b"))
  "button":
   if selected:
    ui.draw_style_box(profile_focus,r.grow(-1))
   ui.draw_rect(r,Color("3d4657") if selected else Color("202c40"))
func text(value:String,r:Rect2,color:Color=INK,small:bool=false,left:bool=false):
 if profile_style:
  if color==GOLD:color=Color("efdfb4")
  elif color==MUTED:color=Color("b3bdcd")
  elif color==INK:color=Color("f1eddf")
 var safe=r
 for surface in surfaces:
  if surface.has_point(r.get_center()) and surface.get_area()<safe.get_area()+100000:
   safe=safe.intersection(surface)
 r=safe
 var size=Vector2(ui._small_text_width(value),8) if small else Vector2(ui._text_width(value),ui._text_height(value))
 var at=Vector2(r.position.x if left else r.get_center().x-size.x/2,r.get_center().y-size.y/2).round();var ink=Rect2(at,size)
 audit.append({"text":value,"bounds":ink,"safe":r,"small":small})
 if not r.encloses(ink):ui.layout_errors.append("Progression text outside safe area: "+value)
 var previous=ui.safe_panels.duplicate();ui.safe_panels.clear();ui.safe_panels.append(r)
 if small:ui._small_text(value,at,color)
 else:ui._text(value,at,color)
 ui.safe_panels.assign(previous)
func wrapped(value:String,r:Rect2,color:Color=INK,small:bool=false,left:bool=false):
 var lines=ui._small_lines(value,r.size.x) if small else ui._wrapped_lines(value,r.size.x)
 # Avoid leaving a number or punctuation alone on the final line.
 if lines.size()>1 and not value.contains("\n"):
  var tail_width=ui._small_text_width(lines[-1]) if small else ui._text_width(lines[-1])
  if tail_width<r.size.x*.3:
   var total_width=ui._small_text_width(value) if small else ui._text_width(value)
   var balanced=minf(r.size.x,ceilf(total_width/lines.size()*1.1))
   var candidate=ui._small_lines(value,balanced) if small else ui._wrapped_lines(value,balanced)
   if candidate.size()==lines.size():lines=candidate
 for i in range(lines.size()-1):
  if lines[i].ends_with("＋") or lines[i].ends_with("－"):
   lines[i]=lines[i].left(-1);lines[i+1]="＋"+lines[i+1]
 var step=12 if small else 14
 var height=lines.size()*step
 if height>r.size.y:ui.layout_errors.append("Progression paragraph outside safe area: "+value)
 var y=r.get_center().y-height/2
 for l in lines:text(l,Rect2(r.position.x,y,r.size.x,step),color,small,left);y+=step

func divider(x:float,y:float,width:float):
 ui.draw_line(Vector2(x,y),Vector2(x+width,y),Color("40597c"))

func portrait(face:Dictionary,r:Rect2):
 if face.is_empty():return
 ui.draw_texture_rect(ui._tex(face.path),r,false)
 var safe:Rect2=surfaces.back()
 if not safe.encloses(r):ui.layout_errors.append("Progression portrait outside safe area: "+str(face.key))
 icon_audit.append({"id":face.key,"path":face.path,"bounds":r,"slot":r,"safe":safe})

func icon(spec:Dictionary,r:Rect2):
 var path=str(spec.get("icon_small" if r.size.x<24 else "icon",""))
 if path.is_empty():ui.layout_errors.append("Missing trait icon: "+str(spec.get("id","")));return
 var texture=ui._tex(path)
 if not icon_crops.has(path):
  var bitmap=texture.get_image()
  if bitmap.is_compressed():bitmap.decompress()
  icon_crops[path]=bitmap.get_used_rect()
 var crop:Rect2i=icon_crops[path]
 if not crop.has_area():ui.layout_errors.append("Empty trait icon: "+str(spec.id));return
 # Centre the visible pixels, preserving their native scale and source asset.
 var scale_=minf(1.0,minf(r.size.x/crop.size.x,r.size.y/crop.size.y))
 var size=Vector2(crop.size)*scale_
 var bounds=Rect2((r.get_center()-size/2).floor(),size)
 ui.draw_texture_rect_region(texture,bounds,Rect2(crop))
 var safe=ui._visible_native_rect()
 for surface in surfaces:
  if surface.has_point(r.get_center()) and surface.get_area()<safe.get_area():safe=surface
 if not safe.encloses(r):ui.layout_errors.append("Progression icon outside safe area: "+str(spec.id))
 icon_audit.append({"id":spec.id,"path":path,"bounds":bounds,"slot":r,"safe":safe})
func trait_header(spec:Dictionary,r:Rect2,prefix:String=""):
 var name=prefix+str(spec.name);var total=24+8+ui._text_width(name);var x=roundf(r.get_center().x-total/2)
 icon(spec,Rect2(x,r.get_center().y-12,24,24))
 text(name,Rect2(x+32,r.position.y,total-32,r.size.y),GOLD)
func status_traits(unit:Dictionary,r:Rect2):
 var specs=[];var traits=preload("res://core/progression_traits.gd")
 for n in traits.nodes(unit):
  for spec in traits.data()[n].choices:
   if traits.has(unit,str(spec.id)):specs.append(spec)
 var total=0.0
 for spec in specs:total+=16+4+ui._text_width(str(spec.name))+10
 total-=10
 var x=roundf(r.get_center().x-total/2)
 for spec in specs:
  icon(spec,Rect2(x,r.get_center().y-8,16,16));x+=20
  text(str(spec.name),Rect2(x,r.position.y,ui._text_width(str(spec.name)),r.size.y));x+=ui._text_width(str(spec.name))+10
