extends "res://core/main.gd"
var review_before=false
func _party_hub_sprite(object:Dictionary,original:Dictionary)->Dictionary:
 if not review_before:return super._party_hub_sprite(object,original)
 if game.hub_record=="H23" and object.get("action","")=="lord":return PartySprites.Reviewed.metadata().maps["2_ally"]["tactical-idle"].duplicate(true)
 return prior_hub_sprite(object,original)
func _speaker_portrait(speaker:String,emotion:String="")->Dictionary:
 if review_before and speaker=="薇娅的舵手":return Portraits.entry("sailor")
 return super._speaker_portrait(speaker,emotion)
func prior_hub_sprite(object: Dictionary,original: Dictionary) -> Dictionary:
 var action := str(object.get("action", ""))
 if (game.hub_record == "H06" and action == "treat") or (game.hub_record == "H22" and action == "s21_report"):
  return PartySprites.Reviewed.metadata().maps["18_ally"]["tactical-idle"].duplicate(true)
 if game.hub_record=="H21":
  var ids={"east_departure":"carlo","east_mireille":"mireille","east_lisa":"lisa"}
  var id=str(ids.get(str(object.get("action","")),""))
  if not id.is_empty() and str(object.get("name",""))==str(game.characters[id].name_zh):
   var actor:Dictionary=game.roster.get(id,game.characters[id])
   return PartySprites.Reviewed.metadata().maps[PartySprites.Reviewed.key(actor)]["tactical-idle"].duplicate(true)
 if str(object.get("name",""))=="赫兰":
  var art=GameState.read_json("res://data/prologue_cast.json").actors.herlan.duplicate(true)
  art.directions={"down":[0,0],"up":[0,0],"side":[0,0]};art.tile_origin=[8,8];return art
 if str(object.get("action","")) in ["lena","lance"]:
  var id=str(object.action);var actor:Dictionary=game.roster.get(id,game.characters[id])
  return PartySprites.Reviewed.metadata().maps[PartySprites.Reviewed.key(actor)]["tactical-idle"].duplicate(true)
 var civilian=PostbattleNpcs.hub(game,object)
 if CampaignArt.valid(civilian):return civilian
 var id=str(object.get("action",""))
 if id=="transport":return CampaignArt.map_or(PartySprites.Reviewed.metadata().maps["14_ally"]["tactical-idle"],"hub",{"id":id,"class_id":14,"side":"player"})
 if id=="fula" and game.hub_record=="H02":
  var actor:Dictionary=game.roster.get("fula",game.characters.fula)
  return CampaignArt.map_or(PartySprites.Reviewed.metadata().maps[PartySprites.Reviewed.key(actor)]["tactical-idle"],"hub",actor).duplicate(true)
 if id=="hervi" and game.hub_record=="H09":return CampaignArt.map_or(PartySprites.Reviewed.metadata().maps["15_ally"]["tactical-idle"],"hub",{"id":id,"class_id":15,"side":"player"})
 if id=="staff" and game.hub_record=="H09":return CampaignArt.map_or(PartySprites.Reviewed.metadata().maps["18_ally"]["tactical-idle"],"hub",{"id":id,"class_id":18,"side":"player"})
 if id=="guard" or str(object.get("name","")) in ["教团守卫","教团兵","教团守军"]:
  var guard: Dictionary=PartySprites.data().get("story_npc_profiles",{}).get("guard",{}).get("hub",{})
  if CampaignArt.valid(guard):return guard
 if not game.characters.has(id):
  id=""
  for candidate in game.characters:
   if str(game.characters[candidate].name_zh)==str(object.get("name","")).trim_suffix(" · 濒死"):id=candidate;break
 # This surrendered soldier is a friendly story NPC without a roster ID.
 # Do not infer profession from source=5: civilians and captains reuse it too.
 if id.is_empty() and str(object.get("name",""))=="投降兵":
  return PartySprites.sprite("hub",{"class_id":6,"side":"player"},game.chapter)
 if id.is_empty():return CampaignArt.map_sprite("hub",{"class_id":14,"side":"player","neutral":true,"id":str(object.get("name",""))})
 var art=PartySprites.sprite("hub",game.roster.get(id,game.characters[id]),game.chapter)
 return art if CampaignArt.valid(art) else CampaignArt.map_sprite("hub",game.roster.get(id,game.characters[id]))
