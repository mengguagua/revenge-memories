extends RefCounted
## Dossier layout: shared character stage, fixed stat columns, vertical traits.
## All coordinates are native pixels; phone rails scale them as a single canvas.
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
func narrow()->bool:return panel().size.x<344
func button(i:int)->Rect2:
 var r=panel()
 if f.mode=="list":
  var bw=(r.size.x-36)/2
  return Rect2(r.position.x+12+i*(bw+12),r.end.y-42,bw,30)
 # Primary action stays on the right; index 0 still means accept/commit.
 var left=r.position.x+12 if narrow() or f.mode=="confirm" else r.position.x+192
 var width=r.end.x-12-left;var bw=(width-8)/2
 return Rect2(left+(1-i)*(bw+8),r.end.y-42,bw,30)
func stage()->Rect2:
 var r=panel()
 if f.mode=="preview":return Rect2(r.position+Vector2(12,60),Vector2(r.size.x-24,68)) if narrow() else Rect2(r.position+Vector2(12,44),Vector2(168,134))
 return Rect2(r.position+Vector2(12,50 if narrow() else 44),Vector2(68 if narrow() else 88,124 if narrow() else 134))
func card(i:int)->Rect2:
 var r=panel()
 if narrow():return Rect2(r.position+Vector2(88,50),Vector2(r.size.x-100,124))
 return Rect2(r.position+Vector2(112,44+i*72),Vector2(r.size.x-124,64))
func label(s:String,x:float,y:float,w:float,h:float=16,c:Color=Color("edf3ff"),small:bool=false):
 art.text(s,Rect2(x,y,w,h),c,small)
func selected_spec()->Dictionary:
 return Traits.data()[f.trait_node].choices[f.trait_choice] if not f.trait_node.is_empty() else {}
func target_name()->String:
 if f.mode=="preview":return f.profession_name(f.record.target) if f.record.target>0 else "剧情进阶" if f.record.id in ["hunapu","eileen"] else "最终职业"
 return str(Traits.data()[f.trait_node].title)
func actor()->Dictionary:
 if f.record.has("after"):return f.record.after
 var u=ui.game.find_unit(str(f.record.id)) if ui.game.mode=="battle" else ui.game.roster[str(f.record.id)]
 return u
func heading(preview:bool):
 var r=panel();var u=f.record.before if preview else actor();var name=str(u.name_zh)
 var route=f.profession_name(f.record.before.class_id)+" → "+target_name() if f.record.has("before") else target_name()
 if narrow():
  label(name+" · "+("进阶预览" if preview else target_name()),r.position.x+12,r.position.y+11,r.size.x-24,16,art.GOLD)
  if preview:
   label(route,r.position.x+12,r.position.y+29,r.size.x-24,14)
   label(condition(),r.position.x+12,r.position.y+46,r.size.x-24,8,art.GREEN if f.record.valid else art.MUTED,true)
  else:label(("选定后不可更换 · %d/2"%[f.trait_choice+1] if f.mode=="traits" else "选定后不可更换") if f.mode!="trait_read" else "已永久选定 · %d/%d"%[f.info_index+1,f.info_nodes.size()],r.position.x+12,r.position.y+33,r.size.x-24,8,art.MUTED,true)
 else:
  var title=name+" · "+route;var available=r.size.x-24
  var status=condition() if preview else "选定后不可更换" if f.mode!="trait_read" else "已选 · %d/%d"%[f.info_index+1,f.info_nodes.size()]
  var status_width=ui._small_text_width(status)
  if ui._text_width(title)+status_width+16>available:title=name+" · "+("进阶预览" if preview else target_name())
  art.text(title,Rect2(r.position+Vector2(12,12),Vector2(available-status_width-16,16)),art.GOLD,false,true)
  art.text(status,Rect2(r.end.x-12-status_width,r.position.y+16,status_width,8),art.GREEN if preview and f.record.valid else art.MUTED,true)
  art.divider(r.position.x+12,r.position.y+34,r.size.x-24)
func condition()->String:
 if not f.record.valid:return "需%d级 · 当前%d级"%[f.record.required,f.record.before.level] if f.record.required>0 else "查看进阶条件"
 return "需要等级%d · 条件已满足"%f.record.required
func footnote():
 var r=panel()
 if f.mode=="traits" and f.trait_pending:
  label("补选进阶特性 · 不重置等级",r.position.x+12,r.position.y+180 if narrow() else r.position.y+196,r.size.x-24 if narrow() else 168,8,art.MUTED,true)
  return
 if narrow():label("等级归1 · 经验归0 · 生命回满",r.position.x+12,r.position.y+180,r.size.x-24,8,art.MUTED,true)
 else:
  label("等级归1 · 经验归0",r.position.x+12,r.position.y+191,168,12,art.MUTED,true)
  label("生命回满",r.position.x+12,r.position.y+205,168,12,art.MUTED,true)
func preview_stage():
 var s=stage();art.panel(s,false,"card")
 for i in range(2):
  var cw=(s.size.x-16)/2;var x=s.position.x+8+i*cw
  label("当前" if i==0 else "进阶后",x,s.position.y+8,cw,12,art.MUTED,narrow())
  var body=Rect2(x+4,s.position.y+(22 if narrow() else 29),cw-8,26 if narrow() else 76)
  f.draw_body(f.record.before if i==0 else f.record.after,body,"before" if i==0 else "after")
  if not f.bodies.is_empty():f.bodies[-1].well_safe=s.grow(-8)
  var name=f.profession_name(f.record.before.class_id) if i==0 else target_name()
  label(name,x,s.end.y-20,cw,12,art.INK,ui._text_width(name)>cw)
func stats():
 var r=panel()
 if narrow():
  var cw=(r.size.x-36)/2
  for n in range(f.record.rows.size()):
   var stat=f.record.rows[n];var x=r.position.x+12+int(n/4)*(cw+12);var y=r.position.y+135+(n%4)*10
   art.text("生命" if n==0 else str(stat.label),Rect2(x,y,24,8),art.INK,true,true)
   art.text("%d → %d"%[stat.before,stat.after],Rect2(x+24,y,cw-44,8),art.INK,true)
   art.text("+%d"%stat.delta if stat.delta>0 else "—",Rect2(x+cw-20,y,20,8),art.GREEN if stat.delta>0 else art.MUTED,true)
  return
 var x=r.position.x+192;var width=r.size.x-204
 var starts=[0,roundf(width*.22),roundf(width*.44),roundf(width*.73)]
 var widths=[floorf(width*.18),floorf(width*.18),maxf(36,floorf(width*.25)),floorf(width*.27)]
 for i in range(4):label(["属性","当前","进阶后","变化"][i],x+starts[i],r.position.y+44,widths[i],12,art.MUTED)
 art.divider(x,r.position.y+61,width)
 for n in range(f.record.rows.size()):
  var stat=f.record.rows[n];var values=["生命" if n==0 else str(stat.label),str(stat.before),str(stat.after),"+%d"%stat.delta if stat.delta>0 else "—"]
  for i in range(4):label(values[i],x+starts[i],r.position.y+65+n*14,widths[i],12,art.GREEN if i==3 and stat.delta>0 else art.MUTED if i==3 else art.INK)
 art.divider(x,r.position.y+183,width)
func trait_stage():
 var s=stage();art.panel(s,false,"card")
 label("进阶后" if f.mode!="trait_read" else "当前职业",s.position.x+8,s.position.y+9,s.size.x-16,12,art.MUTED,narrow())
 f.draw_body(actor(),Rect2(s.position+Vector2(8,31),Vector2(s.size.x-16,s.size.y-65)),"after")
 if not f.bodies.is_empty():f.bodies[-1].well_safe=s.grow(-8)
 var name=target_name() if f.mode!="trait_read" else f.profession_name(actor().class_id)
 label(name,s.position.x+8,s.end.y-22,s.size.x-16,14,art.INK,ui._text_width(name)>s.size.x-16)
func draw_trait(spec:Dictionary,c:Rect2,selected:bool,large:bool=false):
 art.panel(c,selected,"card")
 if narrow() or large:
  art.trait_header(spec,Rect2(c.position+Vector2(10,10),Vector2(c.size.x-20,24)))
  art.wrapped(str(spec.text),Rect2(c.position+Vector2(12,44),Vector2(c.size.x-24,c.size.y-56)),art.INK,false,true)
 else:
  art.icon(spec,Rect2(c.position+Vector2(12,20),Vector2(24,24)))
  art.text(str(spec.name),Rect2(c.position+Vector2(52,9),Vector2(c.size.x-64,14)),art.GOLD,false,true)
  var body=Rect2(c.position+Vector2(52,29),Vector2(c.size.x-64,28))
  var compact=c.size.x<260
  art.wrapped(str(spec.text),body,art.INK,compact,true)
func draw_buttons(first:String,second:String):
 for i in range(2):
  art.panel(button(i),f.choice==i,"button")
  art.text(first if i==0 else second,button(i).grow(-8))
func draw():
 art.audit.clear();art.surfaces.clear();art.surface_audit.clear();art.icon_audit.clear();f.bodies.clear()
 art.profile_style=f.mode=="trait_read"
 var r=panel();ui.draw_rect(ui._visible_native_rect(),Color("101b30"));art.panel(r)
 var x=r.position.x;var y=r.position.y;var w=r.size.x
 if f.mode=="list":
  label("职业进阶",x+12,y+12,w-24,16,art.GOLD)
  label(f.message if not f.message.is_empty() else "选择同伴，查看成长与特性",x+12,y+33,w-24,14,art.MUTED)
  for slot in range(3):
   var i=int(f.selected/3)*3+slot
   if i>=f.entries.size():break
   var e=f.entries[i];var u=ui.game.roster[e.id];var row=Rect2(x+12,y+50+slot*44,w-24,42);art.panel(row,i==f.selected,"card")
   var target=Traits.data()[e.node].title if e.has("node") else f.profession_name(e.target) if e.target>0 else "查看条件"
   art.portrait(ui._unit_portrait(u),Rect2(row.position+Vector2(12,8),Vector2(26,26)))
   var text_x=row.position.x+48
   var text_w=row.size.x-60
   label(str(u.name_zh)+" · "+str(target),text_x,row.position.y+8,text_w,12)
   var info="待选特性" if e.has("node") else f.Review.preview(ui.game,e.id,e.target).reason
   var compact_info=ui._text_width(info)>text_w
   if compact_info and ui._small_text_width(info)>text_w:info="查看进阶条件"
   label(info,text_x,row.position.y+22,text_w,12,art.MUTED,compact_info)
  draw_buttons("上页","下页")
 elif f.mode=="preview":
  heading(true)
  if not f.record.rows.is_empty():preview_stage();stats();footnote()
  else:
   f.draw_body(f.record.before,Rect2(x+w/2-36,y+64,72,68),"before")
   art.wrapped(str(f.record.reason),Rect2(x+20,y+143,w-40,38),art.MUTED)
  draw_buttons(("选择特性" if Traits.data().has(str(f.record.target)) else "继续确认") if f.record.valid else "查看其他","返回")
 elif f.mode in ["traits","trait_confirm","trait_read"]:
  heading(false);trait_stage()
  if f.mode=="traits":
   for i in range(2):
    if narrow() and i!=f.trait_choice:continue
    draw_trait(Traits.data()[f.trait_node].choices[i],card(i),i==f.trait_choice)
   if narrow():label("左右切换特性",x+12,y+180,w-24,8,art.MUTED,true)
   else:footnote()
  else:
   var c=card(0);c.size.y=124 if narrow() else 136
   draw_trait(selected_spec(),c,true,true)
   if narrow():label("已永久选定" if f.mode=="trait_read" else "确认后无法更换",x+12,y+180,w-24,8,art.MUTED,true)
   else:label("已永久选定" if f.mode=="trait_read" else "确认后无法更换",x+12,y+192,168,24,art.MUTED)
  draw_buttons("返回" if f.mode=="trait_read" else "继续确认" if f.mode=="traits" else "确认选定","上一项" if f.mode=="trait_read" else "返回比较" if f.mode=="trait_confirm" else "返回预览")
 elif f.mode=="confirm":
  label("确认职业进阶",x+12,y+12,w-24,16,art.GOLD)
  art.wrapped("等级归1，经验归0，生命回满。已有更高属性保留。",Rect2(x+20,y+60,w-40,75))
  # This legacy mode's primary commit index is 1, unlike trait selection.
  for i in range(2):art.panel(button(i),f.choice==i,"button");art.text("返回" if i==0 else "确认进阶",button(i).grow(-8))
 audit_content()
 art.profile_style=false
 ui.presentation_audit.field_notes={"mode":f.mode,"panel":r,"text":art.audit.duplicate(true),"trait_node":f.trait_node,"trait_choice":f.trait_choice,"icons":art.icon_audit.duplicate(true),"bodies":f.bodies.duplicate(true),"surfaces":art.surface_audit.duplicate(true)}
func audit_content():
 for icon in art.icon_audit:
  for text_ in art.audit:
   if icon.bounds.intersects(text_.bounds):ui.layout_errors.append("Progression icon overlaps text: "+str(icon.id))
 for body in f.bodies:
  for text_ in art.audit:
   if body.bounds.intersects(text_.bounds):ui.layout_errors.append("Progression character overlaps text: "+str(body.tag)+" "+str(text_.text))
 for i in range(art.audit.size()):
  for j in range(i+1,art.audit.size()):
   if art.audit[i].bounds.intersects(art.audit[j].bounds):ui.layout_errors.append("Progression text overlaps: "+str(art.audit[i].text)+" / "+str(art.audit[j].text))
func mouse(at:Vector2):
 if f.mode=="trait_read":
  if button(0).has_point(at):f.cancel()
  elif button(1).has_point(at):f.direction(Vector2i.LEFT)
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
