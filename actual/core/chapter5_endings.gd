extends RefCounted
const L=preload("res://core/late_dialogue.gd")
static func text_at(name:String,index:int=0)->String:
 var result=[]
 for row in L.lines(name,"正文",index):result.append(str(row).trim_prefix("结局文字："))
 return "\n".join(result)
static func entry(name:String,index:int=0,source:int=0)->Dictionary:return {"title":name,"text":text_at(name,index),"source_id":source}
static func entries(g)->Array:
 # 配图「回到岸边」：港口交易和雪峡村送鱼分两页。缝红线的麦种仍在雪峡村。
 # 南口的车夫挨家送鱼干，山上房屋仍空着。店铺和诊室只在三次谈话齐全、两人都能行动时同框。
 var result=[entry("日光仍在")]
 for paragraph in text_at("回到岸边").split("\n"):
  result.append({"title":"回到岸边","text":paragraph,"source_id":0})
 var romance=g.parties.alm.has("daan") and g.parties.celica.has("mireille") and g.flags.get("seen_R01",false) and g.flags.get("seen_R02",false) and g.flags.get("seen_R03",false)
 for id in ["hunapu","eileen","daan","otto","beck","fula","hervi","lena","lance","german","mireille","lisa","carlo","lord","roan","shia","noya","celine"]:
  var name=str(g.characters[id].name_zh);var unit:Dictionary=g.roster.get(id,{})
  var owned=g.parties.alm.has(id) or g.parties.celica.has(id);var dying=g.is_dying(unit);var treated=int(unit.get("treatment_count",0))>0;var index=0
  var groups=L.groups(name,"正文")
  if not owned:
   var needle="且确有遇难" if unit.get("dead",false) else "未记录遇难"
   for i in range(groups.size()):
    if str(groups[i].condition).contains(needle):index=i;break
  elif id in ["daan","mireille"]:
   index=(2 if dying else 0)+(4 if treated else 0)+(1 if romance else 0)
  elif id=="carlo":
   var promised=g.flags.get("carlo_promise_completed",false)
   index=(7 if treated else 4) if dying and promised else (6 if treated else 1) if dying else (5 if treated else 3) if promised else (2 if treated else 0)
  elif id=="noya":
   var survived=g.flags.get("noya_brother_survived",false)
   index=(9 if treated else 6) if dying and survived else (8 if treated else 3) if dying else (7 if treated else 5) if survived else (4 if treated else 0)
  elif dying or treated:
   for i in range(groups.size()):
    var c=str(groups[i].condition)
    if (dying and c.contains("最终仍濒死") and (c.contains("此前已用") if treated else c.contains("未用过"))) or (not dying and c=="接受过一次救治后正常抵达"):index=i;break
  if owned and not dying:
   if id=="beck" and int(unit.class_id) in [20,6]:index=5 if int(unit.class_id)==20 else 6
   if id=="hervi" and g.parties.alm.has("fula") and g.is_dying(g.roster.fula):index=5
  var item=entry(name,index,int(g.characters[id].get("character_id",0)))
  # Older journeys can know Noya's fate but lack the separate east-camp
  # result. Keep only her own paragraph in that case.
  if owned and id=="noya" and not g.flags.has("noya_brother_survived"):
   item.text=str(item.text).get_slice("她弟弟",0)
  if owned and treated and not dying and ((id=="beck" and index in [5,6]) or (id=="hervi" and index==5)):
   item.text=str(item.text).replace(name,name+"伤好后，")
  if owned and id in ["daan","mireille"] and romance and not dying:
   var other="mireille" if id=="daan" else "daan"
   if g.is_dying(g.roster.get(other,{})):item.text=str(item.text).replace("两人后来在靠路的地方找到店面，旁边留了一间诊室。","两人商量过的店和诊室，要等伤养好再办。")
  result.append(item)
 # 配图「墓前与医舍」：接第一章未刻完的碑。仅保住名册才让胡纳普提到两份名单。
 # 医者问腿伤时转到门边的缇可。普罗米修斯检修与击毁分开取图，旧档没记过结果就略去。
 var memorial=L.lines("墓前与医舍","正文",0)
 if g.flags.get("S41_register_saved",false):memorial+=L.lines("墓前与医舍","正文",1)
 result.append({"title":"墓前与医舍","text":"\n".join(memorial),"source_id":0})
 # 医者开口再切到医舍，不让两处的答话落在同一页。
 result.append({"title":"墓前与医舍","text":"\n".join(L.lines("墓前与医舍","正文",2)),"source_id":0})
 var outcome=str(g.flags.get("prometheus_outcome",""))
 if outcome in ["maintenance","destroyed"]:result.append(entry("普罗米修斯",0 if outcome=="maintenance" else 1))
 result.append(entry("仍会相见"));result.append(entry("全篇结束"))
 return result
