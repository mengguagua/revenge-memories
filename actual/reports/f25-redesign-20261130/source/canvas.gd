extends "res://tools/map_catalog_canvas.gd"
const WATCH_COLORS=[Color("#ffd078"),Color("#75dee2"),Color("#eeac75"),Color("#b4da83"),Color("#cbb9fb"),Color("#f49cb4")]
const REINFORCEMENT_COLORS={"armored":Color("#75dee2"),"sniper":Color("#b4da83"),"gargoyle":Color("#cbb9fb"),"sword":Color("#ffd078"),"titan":Color("#f49cb4")}
var sight_view := -2
var reinforcement_view := 0
func _tex(path:String)->Texture2D:
 if not textures.has(path):textures[path]=load(path)
 return textures[path]

func prepare(id:int)->void:
 super.prepare(id)
 game.battle_data.objects=game.battle_data.objects.filter(func(o):return o.kind=="visit" or not str(o.get("sprite","")).is_empty())

func _draw()->void:
 super._draw()
 if game.battle_data.is_empty() or not is_node_ready():return
 _draw_art_props(game.VisitBuildings.markers(game.battle_data,game.flags.get("quest",{}).get("objects",{})),Vector2(PAD,PAD))
 if reinforcement_view!=0:_draw_reinforcement_preview()
 if sight_view < -1:return
 var rules=game.F25Infiltration
 var watchers=game.living("enemy").filter(rules.can_see)
 var origin=Vector2(PAD,PAD)
 for i in range(watchers.size()):
  if sight_view>=0 and sight_view!=i:continue
  var guard=watchers[i]
  var fill:Color=WATCH_COLORS[i]
  for cell in rules.sight_cells(game,guard):
   var at=origin+Vector2(cell)*16
   draw_rect(Rect2(at+Vector2.ONE,Vector2(14,14)),Color(fill,.38))
   draw_rect(Rect2(at+Vector2(2,2),Vector2(3,3)),fill)
 for i in range(watchers.size()):
  if sight_view>=0 and sight_view!=i:continue
  var guard=watchers[i]
  var at=origin+Vector2(game.pos(guard))*16+Vector2(8,8)
  var forward=Vector2(rules.FACING[int(guard.f25_facing)])
  var side=Vector2(-forward.y,forward.x)
  var fill:Color=WATCH_COLORS[i]
  draw_colored_polygon(PackedVector2Array([at+forward*14,at+forward*8+side*4,at+forward*8-side*4]),fill)
  draw_circle(at,7,Color("#16232d"))
  draw_string(ThemeDB.fallback_font,at+Vector2(-3.5,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,11,fill)

func _draw_reinforcement_preview()->void:
 var plan=game.F25Infiltration.reinforcement_plan(game.battle_data)
 for i in range(plan.size()):
  var order:Dictionary=plan[i]
  if reinforcement_view>0 and reinforcement_view!=int(order.turn):continue
  var cell=Vector2(order.position[0],order.position[1])
  var at=Vector2(PAD,PAD)+cell*16+Vector2(8,8)
  var color:Color=REINFORCEMENT_COLORS[order.profile]
  draw_circle(at,7,Color("#16232d"))
  draw_arc(at,6.5,0,TAU,12,color,1.2,true)
  var label=str(i+1)
  var font=ThemeDB.fallback_font
  var width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
  draw_string(font,at+Vector2(-width/2,3.5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,color)
