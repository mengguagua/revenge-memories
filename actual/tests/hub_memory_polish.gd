extends SceneTree
const State=preload("res://core/game_state.gd")
const Rules=preload("res://core/story_memory_rules.gd")
const Balance=preload("res://core/enemy_balance.gd")
class MemoryState extends "res://core/game_state.gd":
	func save_game()->bool:return true
class FailingState extends "res://core/game_state.gd":
	func save_game()->bool:return false
var ui
var checks=0
var errors=[]
var sounds=[]
func check(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);push_error(label)
func story(code:String)->Dictionary:
	return Rules.data().stories.filter(func(e):return e.category=="main" and e.code==code)[0]
func fresh():
	var g=MemoryState.new();g.new_game();g.mode="world";return g
func unlock(g):
	for e in Rules.data().stories:
		if e.get("stage",0)>0 and not g.cleared_stages.has(int(e.stage)):g.cleared_stages.append(int(e.stage))
		if not str(e.get("flag","")).is_empty():g.flags[str(e.flag)]=true
	for key in ["F22_confirmed","F23_confirmed","sea_chart_collected","chapter2_complete"]:g.flags[key]=true
func narratives():
	var g=fresh();g.flags.prologue_done=true
	var text="\n".join(Rules.paragraphs(g,story("D00")))
	check(text.contains("封印") and text.contains("第一、二章都退回半年前") and not text.contains("预先调光"),"prologue facts are corrected and later confrontation stays redacted")
	g.flags.D31_done=true;text="\n".join(Rules.paragraphs(g,story("D00")))
	check(not text.contains(Rules.REDACTED) and not text.contains("预先调光"),"finished prologue stays within its own scene after later progress")
	g=fresh();g.cleared_stages=[202]
	Rules.record(g,[{"speaker":"洛德","text":"跟着绿旗走。"}],{"stage":202,"return":"battle"})
	text="\n".join(Rules.paragraphs(g,story("F22")))
	check(not text.contains("亲历对话") and not text.contains("跟着绿旗走") and text.contains(Rules.REDACTED) and not text.contains("箭伤不治"),"main narrative excludes raw quotes and unspoken survivor testimony")
	g.flags.F22_confirmed=true
	check("\n".join(Rules.paragraphs(g,story("F22"))).contains("箭伤不治"),"survivor testimony reveals after actual handover")
	for e in Rules.data().stories:
		if e.category in ["main","side"] and int(e.chapter)<=2:
			check(e.get("narrative",[]).size()>=2 and e.get("narrative",[]).reduce(func(total,part):return total+str(part.text).length(),0)>=140,"detailed first-two-chapter narrative "+e.id)
func browser():
	var g=fresh();unlock(g);ui.game=g;ui.view="world";var m=ui.story_memories
	m.open_reader();m.open_catalog();m.change_category("main");m.change_chapter(2)
	var list=m.filtered();m.catalog_index=list.find(story("F22"));m.choose_catalog()
	check(ui.view=="memory_reader" and m.entry.code=="F22","chosen story opens")
	m.open_catalog();check(m.category=="main" and m.chapter==2,"return to directory retains tab and chapter")
	m.choose_catalog();m.page=m.spreads.size()-1;m.turn(1)
	check(m.entry.code=="F23" and m.page==0,"next page continues to next unlocked main story")
	m.page=0;m.turn(-1)
	check(m.entry.code=="F22" and m.page==m.spreads.size()-1,"previous page returns to preceding story's last spread")
	var before=sounds.size();m.mouse(m.header_button(true).get_center())
	check(sounds.size()==before+1,"directory button plays one click")
	before=sounds.size();m.mouse(m.catalog_geometry().close.get_center())
	check(sounds.size()==before+1,"directory return button plays click")
	before=sounds.size();m.page=0;m.mouse(m.footer_button(true).get_center())
	check(sounds.size()==before+1,"page button plays click")
	before=sounds.size();m.mouse(m.header_button(false).get_center())
	check(sounds.size()==before+1,"reader return plays click")
	for key in ["menu_confirm","menu_cancel"]:check(sounds.has(key),"menu sound present: "+key)
func traits():
	var g=fresh();g.roster.lord=g._initial_character("lord");g.party.append("lord");g.parties.alm=g.party.duplicate();ui.game=g;ui.view="world"
	var notes=ui.field_notes;notes.open_pending("lord","2");notes.choice=0;notes.accept();notes.choice=0;notes.accept()
	check(ui.view=="world" and g.roster.lord.progression_traits.has("2"),"automatic trait catch-up finishes without opening promotion list")
	var bad=FailingState.new();bad.new_game();bad.mode="world";bad.roster.lord=bad._initial_character("lord");bad.party.append("lord");ui.game=bad;ui.view="world"
	notes.open_pending("lord","2");notes.choice=0;notes.accept();notes.choice=0;notes.accept()
	check(ui.view=="field_notes" and notes.mode=="traits" and bad.Traits.missing(bad.roster.lord).has("2"),"failed save preserves choice screen and rolls back trait")
func enemies_and_hub():
	var g=fresh();ui.game=g
	var stage=g.stages[203]
	check(stage.enemies.all(func(u):return int(u.class_id) in [3,11,17]),"reef encounter contains only natural monsters")
	for id in ["F23_e9","F23_e10"]:
		var actor=stage.enemies.filter(func(u):return u.id==id)[0].duplicate(true)
		actor.class_id=2;actor.class="knight";actor.name_zh="重装兵";actor.class_name_zh="重装兵";actor.hp=7;actor.acted=true;actor.enemy_balance_revision=14
		var pos=actor.position.duplicate();Balance.prepare(203,[actor]);Balance.prepare(203,[actor])
		check(actor.class_id==17 and actor.name_zh=="骸卫" and actor.hp==7 and actor.acted and actor.position==pos,"old armor becomes skeleton without losing state: "+id)
	g.chapter=2;g.route="celica";g.flags.east_recruit_ready={"lord":true};ui.hub_controller.enter_room("H23",false,false)
	var h=ui.hub_controller;var sailor=h.objects.filter(func(o):return o.action=="prisoners_treat")[0]
	check(sailor.sprite=="actor" and sailor.name=="薇娅的舵手" and not h.objects.any(func(o):return o.sprite=="medicine_wagon"),"sailor owns the conversation; cart is scenery only")
	check(ui.Portraits.speaker(g,sailor.name).key=="old_sailor","sailor uses older male sailor portrait")
	for id in ["lord","lisa","carlo","mireille","lance","daan"]:
		var actor=g.characters[id];var sprite=ui._party_hub_sprite({"action":id,"name":actor.name_zh},{})
		var prior=ui.PartySprites.Reviewed.metadata().maps[ui.PartySprites.Reviewed.key(actor)]["tactical-idle"]
		check(sprite==prior and ResourceLoader.exists(sprite.path),"profession keeps approved idle artwork: "+id)
	for key in ["miner_foreman","village_man"]:
		var sprite=ui.PostbattleNpcs.compact_hub(key)
		check(sprite.native_density==6 and sprite.anchor==[8,16] and sprite.tile_origin==[0,0],"civilian has compact 16px frame and cell-aligned feet: "+key)
	var queue=[g.hub_position];var seen={g.hub_position:true}
	while not queue.is_empty():
		var p:Vector2i=queue.pop_front()
		for d in g.DIRECTIONS:
			var n=p+d
			if not seen.has(n) and h.east_walkable(n):seen[n]=true;queue.append(n)
	for o in h.objects:
		check(seen.keys().any(func(p):return g.DIRECTIONS.any(func(d):return h.object_occupies(o,p+d))),"reachable hub conversation: "+o.name)
	check(seen.has(Vector2i(6,8)),"south exit remains reachable")
	var original=g.formal_world.duplicate(true);var visual=ui.world_ambient.reef_visual(original,original)
	check(original==g.formal_world and visual.layers[0]!=original.layers[0] and visual.nodes==original.nodes and visual.routes==original.routes,"reef landscape changes visuals without changing routes or world data")
	var green=0;var purple=0
	for y in range(42,50):
		for x in range(37,48):
			if visual.layers[0][y][x]!=null and int(visual.layers[0][y][x]) in [0,1,2,3]:green+=1
			var tile=visual.layers[2][y][x]
			if tile!=null and int(tile)>=480 and int(tile)<=527:purple+=1
	check(green>=40 and purple==0,"reef retains green ground without the purple rock-edge overlay")
func _initialize():call_deferred("run")
func run():
	narratives()
	ui=load("res://scenes/main.tscn").instantiate();root.add_child(ui);await process_frame
	ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true;ui.audio.set_sfx_enabled(true);ui.audio.sfx_played.connect(func(key):sounds.append(key))
	browser();traits();enemies_and_hub()
	ui.audio.stop_all();ui.queue_free();await process_frame
	print("HUB_MEMORY_POLISH ",checks," checks; errors=",errors);quit(0 if errors.is_empty() else 1)
