extends RefCounted
## Peaceful profession silhouettes. Combat maps keep their own action artwork.
const ROOT="res://assets/hub-standing-20261116/"
const POSES={1:1,2:0,3:7,4:0,5:7,6:1,7:0,8:3,9:3,10:3,11:4,12:2,13:2,15:6,16:4,17:6,18:5,19:6,20:2,22:0}

static func sprite(actor:Dictionary)->Dictionary:
	var cid=int(actor.get("class_id",0))
	if not POSES.has(cid):return {}
	var pose=4 if str(actor.get("id",""))=="lisa" else int(POSES[cid])
	return {"path":ROOT+"pose-%02d.png"%pose,"frame_size":[32,32],"frames":1,"columns":1,"tile_origin":[8,14],"native_density":1,"anchor":[16,29],"directions":{"down":[0,0],"up":[0,0],"side":[0,0]},"peaceful_standing":true}

static func actor(game,object:Dictionary)->Dictionary:
	var id=str(object.get("recruit",object.get("party",object.get("action",""))))
	var aliases={"east_departure":"carlo","east_mireille":"mireille","east_lisa":"lisa"}
	if aliases.has(id) and str(game.characters[str(aliases[id])].name_zh)!=str(object.get("name","")):return {}
	id=str(aliases.get(id,id))
	if not game.characters.has(id):
		id=""
		for key in game.characters:
			if str(game.characters[key].name_zh)==str(object.get("name","")).trim_suffix(" · 濒死"):id=key;break
	return game.roster.get(id,game.characters.get(id,{}))
