extends RefCounted
const Traits=preload("res://core/progression_traits.gd")
var notes_ref
var f:
 get:return notes_ref.get_ref()
var ui
var art
func _init(notes):notes_ref=weakref(notes);ui=f.ui;art=load("res://core/progression_art.gd").new(ui)
func panel()->Rect2:
 var b=ui._visible_native_rect();var size=Vector2(minf(400,b.size.x-16),232)
 return Rect2((b.get_center()-size/2).floor(),size)
func narrow()->bool:return panel().size.x<320
func button(i:int)->Rect2:
 var r=panel();var w=(r.size.x-36)/2
 return Rect2(r.position.x+12+i*(w+12),r.end.y-42,w,30)
func card(i:int)->Rect2:
 var r=panel()
 if narrow():return Rect2(r.position+Vector2(12,59),Vector2(r.size.x-24,112))
 var w=(r.size.x-36)/2
 return Rect2(r.position+Vector2(12+i*(w+12),53),Vector2(w,119))
func label(s:String,x:float,y:float,w:float,h:float=16,c:Color=Color("edf3ff")):
 art.text(s,Rect2(x,y,w,h),c)
func selected_spec()->Dictionary:
 return Traits.data()[f.trait_node].choices[f.trait_choice] if not f.trait_node.is_empty() else {}
func draw():
 art.audit.clear();art.surfaces.clear();art.icon_audit.clear();f.bodies.clear();var r=panel();ui.draw_rect(ui._visible_native_rect(),Color("101b30"));art.panel(r)
 var x=r.position.x;var y=r.position.y;var w=r.size.x
 if f.mode=="list":
  label("职业进阶",x+12,y+12,w-24,16,art.GOLD)
  label(f.message if not f.message.is_empty() else "选择同伴，查看成长与特性",x+12,y+33,w-24,14,art.MUTED)
  for slot in range(3):
   var i=int(f.selected/3)*3+slot
   if i>=f.entries.size():break
   var e=f.entries[i];var u=ui.game.roster[e.id];var row=Rect2(x+12,y+50+slot*44,w-24,42);art.panel(row,i==f.selected,"card")
   var target=Traits.data()[e.node].title if e.has("node") else f.profession_name(e.target) if e.target>0 else "查看条件"
   label(str(u.name_zh)+" · "+str(target),row.position.x+10,row.position.y+8,row.size.x-20,12)
   var info="待选特性" if e.has("node") else f.Review.preview(ui.game,e.id,e.target).reason
   if ui._text_width(info)>row.size.x-20:info="查看进阶条件"
   label(info,row.position.x+10,row.position.y+22,row.size.x-20,12,art.MUTED)
  for i in range(2):art.panel(button(i),false,"button");art.text("上页" if i==0 else "下页",button(i).grow(-9))
 elif f.mode=="preview":
  label(str(f.record.before.name_zh)+" · 进阶预览",x+12,y+12,w-24,16,art.GOLD)
  var target=f.profession_name(f.record.target) if f.record.target>0 else "剧情进阶" if f.record.id in ["hunapu","eileen"] else "最终职业"
  label(f.profession_name(f.record.before.class_id)+" → "+target,x+12,y+34,w-24)
  if not f.record.rows.is_empty():
   if narrow():
    for i in range(2):
     var well=Rect2(x+12+i*(w-24)/2,y+51,(w-32)/2,69);art.panel(well,false,"card")
     art.text("当前" if i==0 else "进阶后",Rect2(well.position+Vector2(8,8),Vector2(well.size.x-16,12)),art.MUTED)
     f.draw_body(f.record.before if i==0 else f.record.after,Rect2(well.position+Vector2(10,24),Vector2(well.size.x-20,36)),"before" if i==0 else "after")
     if not f.bodies.is_empty():f.bodies[-1].well_safe=well.grow(-8)
    for n in range(f.record.rows.size()):
     var stat=f.record.rows[n];var cw=(w-36)/2;var cx=x+12+int(n/4)*(cw+12)
     label(("生命" if n==0 else str(stat.label))+" %d→%d"%[stat.before,stat.after],cx,y+126+(n%4)*14,cw,12,art.GREEN if stat.delta>0 else art.INK)
   else:
    for i in range(2):
     var well=Rect2(x+12+i*76,y+54,70,116);art.panel(well,false,"card")
     art.text("当前" if i==0 else "进阶后",Rect2(well.position+Vector2(8,9),Vector2(54,12)),art.MUTED)
     f.draw_body(f.record.before if i==0 else f.record.after,Rect2(well.position+Vector2(8,30),Vector2(54,76)),"before" if i==0 else "after")
     if not f.bodies.is_empty():f.bodies[-1].well_safe=well.grow(-8)
    for n in range(f.record.rows.size()):
     var stat=f.record.rows[n]
     label(("生命" if n==0 else str(stat.label))+"  %d → %d"%[stat.before,stat.after],x+174,y+58+n*14,w-186,12,art.GREEN if stat.delta>0 else art.INK)
    label("等级归1 · 经验归0 · 生命回满",x+12,y+176,w-24,12,art.MUTED)
  else:
   f.draw_body(f.record.before,Rect2(x+w/2-36,y+60,72,72),"before")
   art.wrapped(str(f.record.reason),Rect2(x+20,y+143,w-40,38),art.MUTED)
  for i in range(2):art.panel(button(i),f.choice==i,"button");art.text(("选择特性" if f.record.valid and Traits.data().has(str(f.record.target)) else "继续确认" if f.record.valid else "查看其他") if i==0 else "返回",button(i).grow(-9))
 elif f.mode in ["traits","trait_confirm","trait_read"]:
  var u=ui.game.roster[f.record.id]
  label(str(u.name_zh)+" · "+str(Traits.data()[f.trait_node].title),x+12,y+12,w-24,16,art.GOLD)
  label("选择进阶特性" if f.mode=="traits" else "已选特性 · %d/%d"%[f.info_index+1,f.info_nodes.size()] if f.mode=="trait_read" else "确认永久选择",x+12,y+34,w-24,14,art.MUTED)
  if f.mode=="traits":
   var options=Traits.data()[f.trait_node].choices
   for i in range(2):
    if narrow() and i!=f.trait_choice:continue
    var c=card(i);art.panel(c,i==f.trait_choice,"card")
    art.trait_header(options[i],Rect2(c.position+Vector2(10,10),Vector2(c.size.x-20,24)))
    art.wrapped(str(options[i].text),Rect2(c.position+Vector2(12,44),Vector2(c.size.x-24,c.size.y-54)))
   label("确认后不可修改"+(" · 左右切换" if narrow() else ""),x+12,y+176,w-24,12,art.GOLD)
  else:
   var spec=selected_spec();var c=Rect2(x+12,y+57,w-24,112);art.panel(c,true,"card")
   art.trait_header(spec,Rect2(c.position+Vector2(12,10),Vector2(c.size.x-24,24)),"选定 · ")
   art.wrapped(str(spec.text),Rect2(c.position+Vector2(14,43),Vector2(c.size.x-28,59)))
   label("已永久选定 · 左右查看其他特性" if f.mode=="trait_read" else "此项将永久保存，无法更换",x+12,y+176,w-24,12,art.GOLD)
  for i in range(2):
   art.panel(button(i),f.choice==i,"button");art.text(("上一项" if f.mode=="trait_read" else "继续确认" if f.mode=="traits" else "确认选定") if i==0 else "返回" if f.mode=="trait_read" else "返回比较",button(i).grow(-9))
 elif f.mode=="confirm":
  label("确认职业进阶",x+12,y+12,w-24,16,art.GOLD)
  art.wrapped("等级归1，经验归0，生命回满。已有更高属性保留。",Rect2(x+20,y+60,w-40,75))
  for i in range(2):art.panel(button(i),f.choice==i,"button");art.text("返回" if i==0 else "确认进阶",button(i).grow(-9))
 ui.presentation_audit.field_notes={"mode":f.mode,"panel":r,"text":art.audit.duplicate(true),"trait_node":f.trait_node,"trait_choice":f.trait_choice,"icons":art.icon_audit.duplicate(true),"bodies":f.bodies.duplicate(true)}
func mouse(at:Vector2):
 if f.mode=="trait_read":
  if button(0).has_point(at):f.direction(Vector2i.LEFT)
  elif button(1).has_point(at):f.cancel()
  return
 if f.mode=="list":
  var r=panel()
  for slot in range(3):
   if Rect2(r.position+Vector2(12,50+slot*44),Vector2(r.size.x-24,42)).has_point(at):
    var i=int(f.selected/3)*3+slot
    if i<f.entries.size():f.selected=i;f._detail();return
  for i in range(2):
   if button(i).has_point(at):f.selected=posmod(f.selected+(-3 if i==0 else 3),maxi(1,f.entries.size()));return
 else:
  if f.mode=="traits":
   if narrow() and card(0).has_point(at):f.trait_choice=1-f.trait_choice;return
   for i in range(2):
    if card(i).has_point(at):f.trait_choice=i;return
  for i in range(2):
   if button(i).has_point(at):f.choice=i;f.accept();return
