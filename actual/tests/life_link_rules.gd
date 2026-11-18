extends SceneTree
const State=preload("res://core/game_state.gd")
const Award=preload("res://core/campaign_experience.gd")
var errors:Array=[]
var checks:Array=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func fixture(enabled:bool=true):
	var g=State.new();g.new_game();g.mode="world"
	for id in ["hunapu","daan","otto"]:
		if not g.roster.has(id):g.roster[id]=g._initial_character(id)
		if not g.party.has(id):g.party.append(id)
	g.parties.alm=g.party.duplicate()
	if enabled:g.LifeLink.configure(g,["hunapu","daan"])
	g.world_node=2;g.start_battle(101);g.story_events.clear()
	g.save_path="/private/tmp/life-link-rules/save.json";g.slot_directory="/private/tmp/life-link-rules/slots"
	return g
func hp(g,a:int=31,b:int=23):
	g.find_unit("hunapu").max_hp=31;g.find_unit("hunapu").hp=a;g.find_unit("daan").hp=b
func enemy(g):return g.living("enemy")[0]
func hit(g,amount:int,kind:String="physical",affected:Array=[]):return g.apply_tactical_damage(enemy(g),g.find_unit("hunapu"),amount,kind,affected)
func run():
	DirAccess.make_dir_recursive_absolute("/private/tmp/life-link-rules")
	var g=fixture(false);hp(g);hit(g,10)
	check(g.find_unit("hunapu").hp==21 and g.find_unit("daan").hp==23,"off uses original damage")
	g=fixture();hp(g);var e=hit(g,10)
	check(g.find_unit("hunapu").hp==26 and g.find_unit("daan").hp==18,"one real hit splits 10 into 5 and 5")
	g.commit_strike(e);check(g.find_unit("daan").hp==18,"recommitting receipt cannot double subtract shared HP")
	g=fixture();hp(g);hit(g,11)
	check(g.find_unit("hunapu").hp==25 and g.find_unit("daan").hp==18,"odd point stays with original target")
	g=fixture();hp(g,28,3);hit(g,10);hit(g,10)
	check(g.find_unit("hunapu").hp==10 and g.find_unit("daan").hp==1,"overflow and subsequent hits preserve partner at one")
	g.find_unit("daan").hp=11;hit(g,10)
	check(g.find_unit("hunapu").hp==5 and g.find_unit("daan").hp==6,"healing above one restores sharing")
	g=fixture();hp(g,4,23);hit(g,10)
	check(g.find_unit("hunapu").hp==0 and g.find_unit("daan").hp==18 and g.LifeLink.battle(g).ended,"target can reach zero and permanently ends this battle link")
	g.find_unit("hunapu").hp=31;check(g.LifeLink.split(g,g.find_unit("hunapu"),10,{}).is_empty(),"reviving does not restart an ended pair")
	g=fixture();hp(g);hit(g,10,"magic",["hunapu","daan"])
	check(g.find_unit("hunapu").hp==21 and g.find_unit("daan").hp==23,"same-wave area hitting both never recursively shares")
	g=fixture();hp(g);hit(g,10,"terrain")
	check(g.find_unit("hunapu").hp==21 and g.find_unit("daan").hp==23,"terrain is excluded")
	g=fixture();hp(g);var a=g.find_unit("hunapu");var guard=g.find_unit("otto");a.position=[6,13];guard.position=[7,13];a.acted=true;g.selected_id=guard.id;g.begin_cover(a.id)
	e=hit(g,10)
	check(not e.cover.is_empty() and e.life_link.is_empty() and g.find_unit("daan").hp==23,"effective cover takes precedence without adding a second split")
	g=fixture();hp(g);a=g.find_unit("hunapu");a.position=[6,13];var foe=enemy(g);foe.position=[6,12];foe.strength=20;foe.speed=20;foe.skill=30;foe.luck=0;a.speed=0;a.item_id=0
	var exchange={}
	for seed in range(64):
		g.rng_state=seed;exchange=g.plan_combat(foe.id,a.id)
		if exchange.get("events",[]).any(func(event):return not event.get("life_link",{}).is_empty()):break
	check(exchange.get("events",[]).any(func(event):return not event.get("life_link",{}).is_empty()),"actual randomized attack planner emits linked receipts")
	check(a.hp==31 and g.find_unit("daan").hp==23,"planning does not mutate either real HP")
	for event in exchange.events:g.commit_strike(event)
	check(g.find_unit("daan").hp<23,"actual event commits planned shared damage")
	g=fixture();a=g.find_unit("hunapu");var other=g.find_unit("otto")
	check(Award.award(g,a,20).gain==18,"combat reward receipt shows only real 90 percent gain")
	check(Award.award(g,other,20).gain==18,"unlinked deployed allies pay same enabled cost")
	g.flags.erase(g.LifeLink.REMAINDERS);var sum=0
	for i in range(10):sum+=Award.award(g,a,1).gain
	check(sum==9 and int(g.flags[g.LifeLink.REMAINDERS].hunapu)==0,"small rewards retain per-character tenths without rounding exploits")
	g.mode="world";check(Award.award(g,a,20).gain==20,"outside battle awards are unchanged")
	g=fixture();Award.award(g,g.find_unit("hunapu"),1)
	check(g.save_game(),"new fields pass ordinary atomic checkpoint writer")
	var loaded=State.new();loaded.save_path=g.save_path
	check(loaded.load_game() and loaded.LifeLink.battle(loaded).pair==["hunapu","daan"] and int(loaded.flags[loaded.LifeLink.REMAINDERS].hunapu)==9,"pair, entry enable and fractional remainder reload")
	var old=State.read_json(g.save_path)
	for field in [g.LifeLink.CONFIG,g.LifeLink.BATTLE,g.LifeLink.REMAINDERS]:
		old.flags.erase(field);old.battle_start_snapshot.flags.erase(field)
		for start in old.get("battle_rewind",{}).get("starts",[]):start.flags.erase(field)
	check(g.SaveValidation.campaign_valid(g,old,g.SAVE_FIELDS),"legacy checkpoints without feature fields remain valid")
	var bad=State.read_json(g.save_path);bad.flags.life_link.pair=["hunapu","hunapu"]
	check(not g.SaveValidation.campaign_valid(g,bad,g.SAVE_FIELDS),"malformed duplicate pair is rejected")
	check(g.retry_battle() and not g.flags.has(g.LifeLink.REMAINDERS) and g.LifeLink.battle(g).pair==["hunapu","daan"],"retry restores entry pair and pre-award remainder")
	g=fixture();hp(g);g.turn=2;g.Rewind.record(g);hit(g,10);Award.award(g,g.find_unit("hunapu"),1)
	check(g.Rewind.commit(g) and g.turn==1 and g.find_unit("daan").hp==23 and not g.flags.has(g.LifeLink.REMAINDERS) and not g.LifeLink.battle(g).ended,"rewind atomically restores linked HP, enabled pair and fractional carry")
	g=fixture();check(not g.LifeLink.configure(g,["hunapu","otto"]),"battle pair cannot be edited after entry")
	check(g.LifeLink.split(g,g.find_unit("hunapu"),0,{}).is_empty(),"miss and zero damage transfer nothing")
	hp(g);hit(g,10,"reflection");check(g.find_unit("hunapu").hp==21 and g.find_unit("daan").hp==23,"reflected damage is excluded")
	g=fixture();hp(g);g.find_unit("daan").escaped=true;g.LifeLink.refresh(g)
	check(g.LifeLink.battle(g).ended and g.LifeLink.partner(g,g.find_unit("hunapu")).is_empty(),"leaving the battle permanently ends the pair")
	g=fixture();g.flags[g.LifeLink.CONFIG]={"enabled":false,"pair":[]}
	check(Award.award(g,g.find_unit("hunapu"),20).gain==18,"battle entry enable snapshot controls cost independently of world configuration")
	g=fixture();var receipt=Award.award(g,g.find_unit("hunapu"),1);g.battle_outcome="victory";g.mode="victory"
	var member=g.find_unit("hunapu");var before_exp=int(member.exp);var clear_gain=g.Rules.victory_experience_gain(member)+int(g.stages[g.stage_id].get("clear_training_exp",0))
	check(g.complete_battle() and int(g.roster.hunapu.exp)-before_exp==int((clear_gain*9+9)/10),"real battle completion applies the retained 90 percent cost before settlement")
	g=fixture();g.mode="world";g.flags.erase("active_plot");g.story_events=[];g.cleared_stages.append(103)
	var choices=g.Training.choices(g)
	check(not choices.is_empty() and g.Training.start(g,int(choices[0].id)),"training fixture enters existing authored exercise")
	if g.Training.active(g):
		check(g.LifeLink.partner(g,g.find_unit("hunapu")).is_empty() and g.adjust_battle_experience(g.find_unit("hunapu"),20)==20,"training retains original rules and experience")
	var report={"passed":errors.is_empty(),"checks":checks,"errors":errors}
	DirAccess.make_dir_recursive_absolute("res://reports/life-link-20261114")
	var f=FileAccess.open("res://reports/life-link-20261114/rules.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "))
	print("LIFE_LINK_RULES ",checks.size()," ",errors);quit(0 if errors.is_empty() else 1)
