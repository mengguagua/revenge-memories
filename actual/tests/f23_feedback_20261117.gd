extends SceneTree
const State=preload("res://core/game_state.gd")
const Story=preload("res://core/chapter2_tail_story.gd")
const Faces=preload("res://core/portrait_library.gd")
const OUT="/private/tmp/f23-feedback-20261117"
const BEFORE="res://../art-review/f23-feedback-20261117/source/before-F23.json"
var checks=[]
var errors=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func fixture():
	var g=State.new();g.save_path=OUT+"/fixture.json";g.slot_directory=OUT+"/slots"
	g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true
	check(g.begin_chapter_two(),"chapter two initializes")
	g.world_node=int(g.stages[203].node);check(g.start_battle(203),"F23 starts normally")
	return g
func words(pages:Array)->String:return "／".join(pages.map(func(p):return str(p.speaker)+"："+str(p.text).replace("\n","")))
func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BEFORE));var g=fixture()
	check(g.find_unit("fishers").is_empty() and g.battle_data.npc_units.size()==1,"only Roan remains as temporary reef NPC")
	check(State.pos(g.find_unit("roan"))==Vector2i(6,21) and g.find_unit("roan").battle_guard,"Roan keeps southwest beach post and ordinary guard combat")
	for before in old.enemies:
		var u=g.find_unit(before.id);var boss=before.id==old.boss_id
		check(int(u.level)==(7 if boss else int(before.level)+2),str(u.id)+" correct level")
		check(int(u.strength)==(14 if boss else int(before.strength)+2),str(u.id)+" correct strength")
		check(int(u.max_hp)==(36 if boss or u.id=="F23_e4" else int(before.max_hp)+4) and int(u.hp)==int(u.max_hp),str(u.id)+" correct initial full HP")
		check(int(u.exp_value)==g.EnemyExperience.value_for(203,u),str(u.id)+" profession and new level determine experience value")
		check(int(u.resistance)==int(before.resistance)+(1 if boss else 0),str(u.id)+" correct magic resistance")
		for field in ["speed","skill","defence","move","position","item_id"]:
			check(u[field]==before[field],str(u.id)+" preserves "+field)
	var begin=words(Story.resolve(g,"F23-BEGIN"));var talk=words(Story.resolve(g,"CH2-TALK:roan"));var visit=words(Story.resolve(g,"F23_visit_0-VISIT"))
	check(begin.contains("渔村的船坞") and begin.contains("村民出海时候临时住的") and not begin.contains("矮墙"),"opening matches the reviewed shore sheds and explains their ownership")
	check(talk.contains("飞行魔物") and talk.contains("移动速度很快") and not talk.contains("草坡"),"optional conversation keeps the reviewed flying-enemy warning")
	check(visit.contains("村里的渔棚都住满了") and visit.contains("钢剑给你们"),"cottage visit agrees with the reviewed shelter and reward")
	check(not Story.known(g,"roan") and g.find_unit("roan").name_zh=="持弓的渔民","spatial rewrite does not reveal name before introduction")
	var face=Faces.unit(g,g.find_unit("F23_e9"));var img=Image.load_from_file(ProjectSettings.globalize_path(face.path))
	check(face.path.contains("monster-portraits-20261117") and img.get_size()==Vector2i(48,48),"skeleton status uses approved native 48px gray body")
	var pink=0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c=img.get_pixel(x,y)
			if c.a>.1 and c.r>.6 and c.b>.5 and c.g<c.r*.65:pink+=1
	check(pink==0,"skeleton portrait contains no old pink placeholder pixels")
	g.find_unit(old.boss_id).hp=0
	check(g.check_outcome()=="","boss defeat still requires clearing remaining monsters")
	g.find_unit("roan").hp=0
	check(g.check_outcome()=="","optional Roan casualty is not a missing camp failure")
	for u in g.living("enemy"):u.hp=0
	check(g.check_outcome()=="victory","clearing all monsters wins without camp unit")
	g.ChapterTwo.on_victory(g);check(not g.flags.east_recruit_ready.roan,"fallen Roan remains unavailable for recruitment")
	# Recreate a revision-15 active journal, including its genuine retry/rewind
	# records. Loading must migrate rather than restart or duplicate bonuses.
	g=fixture();g.story_events.clear();var old_units=[]
	for u in g.units:
		var prior=old.enemies.filter(func(e):return e.id==u.id)
		var v=(prior[0] if not prior.is_empty() else u).duplicate(true)
		if v.side=="enemy":v.enemy_balance_revision=15
		old_units.append(v)
	old_units.append(old.npc_units.filter(func(u):return u.id=="fishers")[0].duplicate(true))
	g.units=old_units.duplicate(true);g.find_unit("F23_e1").hp=19;g.find_unit("F23_e1").acted=true
	g.find_unit("F23_e2").hp=0;g.find_unit("F23_e2").dead=true
	g.battle_start_snapshot.units=old_units.duplicate(true);g.battle_rewind.starts[0].units=old_units.duplicate(true)
	g.turn=2;g.rng_state=91;g.save_path=OUT+"/legacy.json"
	check(g.save_game(),"legacy battle journal saves")
	var loaded=State.new();loaded.save_path=g.save_path
	check(loaded.load_game(),"legacy active battle loads")
	if not loaded.find_unit("F23_e1").is_empty():
		check(loaded.turn==2 and loaded.rng_state==91 and loaded.find_unit("F23_e1").acted,"migration keeps turn, RNG and spent action")
		check(loaded.find_unit("F23_e1").hp==23 and loaded.find_unit("F23_e1").max_hp==27,"migration preserves missing HP")
		check(loaded.find_unit("F23_e2").hp==0 and loaded.find_unit("F23_e2").dead,"migration cannot revive a defeated monster")
		check(loaded.find_unit("fishers").is_empty() and loaded.battle_start_snapshot.units.all(func(u):return u.id!="fishers") and loaded.battle_rewind.starts.all(func(s):return s.units.all(func(u):return u.id!="fishers")),"obsolete camp removed from live, retry and rewind records")
		check(loaded.save_game(),"migrated journal can save")
		var again=State.new();again.save_path=g.save_path;check(again.load_game(),"migrated journal reloads")
		check(again.find_unit("F23_e1").hp==23 and again.find_unit("F23_e1").level==5 and again.find_unit("F23_e1").strength==11,"reloading never stacks stat bonuses")
		check(again.Rewind.commit(again) and again.turn==1 and again.find_unit("fishers").is_empty() and again.find_unit("F23_e1").max_hp==27,"rewind retains updated stats and does not restore camp")
		check(loaded.retry_battle() and loaded.find_unit("fishers").is_empty() and loaded.find_unit("F23_boss").strength==14 and loaded.find_unit("F23_boss").hp==36 and loaded.find_unit("F23_boss").level==7 and loaded.find_unit("F23_boss").resistance==8,"retry retains updated roster and final boss stats")
	var interim=old.enemies[0].duplicate(true);interim.enemy_balance_revision=16;interim.strength=13;interim.max_hp=34;interim.hp=23
	g.EnemyBalance.prepare(203,[interim]);g.EnemyBalance.prepare(203,[interim])
	check(interim.level==7 and interim.resistance==8 and interim.hp==25 and interim.max_hp==36 and interim.strength==14,"interim revision-16 boss gets follow-up stats once without changing wounds")
	var report={"checks":checks.size(),"errors":errors,"passed":errors.is_empty(),"scope":"F23 authored values, spatial dialogue, objectives, native skeleton portrait and active-save/retry/rewind migration"}
	var f=FileAccess.open(OUT+"/logic.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("F23_FEEDBACK ",JSON.stringify(report));quit(0 if errors.is_empty() else 1)
