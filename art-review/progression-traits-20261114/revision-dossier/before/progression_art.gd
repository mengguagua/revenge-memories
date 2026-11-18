extends RefCounted
const INK=Color("edf3ff")
const GOLD=Color("c5dcff")
const MUTED=Color("a9bbd8")
const GREEN=Color("b5d4ff")
var ui
var audit=[]
var surfaces=[]
var icon_audit=[]
func _init(owner):ui=owner
func panel(r:Rect2,selected:bool=false,kind:String="panel"):
 surfaces.append(r.grow(-8))
 var t=ui._tex("res://assets/progression-traits-blue-20261114/"+(("button-selected" if kind=="button" else "selected") if selected else kind)+".png")
 var m=6;var sx=[0,int(t.get_width()/2),t.get_width()-m];var sy=[0,int(t.get_height()/2),t.get_height()-m]
 var dx=[r.position.x,r.position.x+m,r.end.x-m];var dy=[r.position.y,r.position.y+m,r.end.y-m]
 var dw=[m,r.size.x-2*m,m];var dh=[m,r.size.y-2*m,m]
 for y in range(3):
  for x in range(3):
   ui.draw_texture_rect_region(t,Rect2(dx[x],dy[y],dw[x],dh[y]),Rect2(sx[x],sy[y],1 if x==1 else m,1 if y==1 else m))
func text(value:String,r:Rect2,color:Color=INK):
 var safe=r
 for surface in surfaces:
  if surface.has_point(r.get_center()) and surface.get_area()<safe.get_area()+100000:
   safe=safe.intersection(surface)
 r=safe
 var size=Vector2(ui._text_width(value),ui._text_height(value));var at=(r.get_center()-size/2).round();var ink=Rect2(at,size)
 audit.append({"text":value,"bounds":ink,"safe":r})
 if not r.encloses(ink):ui.layout_errors.append("Progression text outside safe area: "+value)
 var previous=ui.safe_panels.duplicate();ui.safe_panels.clear();ui.safe_panels.append(r);ui._text(value,at,color);ui.safe_panels.assign(previous)
func wrapped(value:String,r:Rect2,color:Color=INK):
 var lines=ui._wrapped_lines(value,r.size.x)
 for i in range(lines.size()-1):
  if lines[i].ends_with("＋") or lines[i].ends_with("－"):
   lines[i]=lines[i].left(-1);lines[i+1]="＋"+lines[i+1]
 var height=lines.size()*14
 if height>r.size.y:ui.layout_errors.append("Progression paragraph outside safe area: "+value)
 var y=r.get_center().y-height/2
 for l in lines:text(l,Rect2(r.position.x,y,r.size.x,14),color);y+=14

func icon(spec:Dictionary,r:Rect2):
 var path=str(spec.get("icon_small" if r.size.x<24 else "icon",""))
 if path.is_empty():ui.layout_errors.append("Missing trait icon: "+str(spec.get("id","")));return
 ui.draw_texture_rect(ui._tex(path),r,false)
 icon_audit.append({"id":spec.id,"path":path,"bounds":r})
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
