extends SceneTree
const State=preload("res://core/game_state.gd")
const Palette=preload("res://core/reef_clasp_palette.gd")
const OUT="/private/tmp/reef-clasp-20261117/"
var checks=[]
var errors=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks.append(label)
	if not ok:errors.append(label);push_error(label)
func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	var g=State.new();g.save_path=OUT+"fixture.json";g.slot_directory=OUT+"slots";g.new_game();g.cleared_stages.append(105);g.flags.chapter1_complete=true;g.begin_chapter_two();g.world_node=int(g.stages[203].node);g.start_battle(203)
	var u=g.find_unit("F23_e4");var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://../art-review/f23-feedback-20261117/clasp/source/before-unit.json"))
	check(u.hp==36 and u.max_hp==36 and u.level==5 and State.pos(u)==Vector2i(13,10),"story monster starts with 36 HP at original level and position")
	for field in before:
		if field in ["hp","max_hp"]:continue
		var expected=before[field]+1 if field=="strength" else before[field]
		check(u[field]==expected,"authored field follows current balance: "+str(field))
	for hp in [17,0]:
		var old=before.duplicate(true);old.hp=hp;old.acted=true;old.enemy_balance_revision=17;old.dead=hp==0
		g.EnemyBalance.prepare(203,[old]);g.EnemyBalance.prepare(203,[old])
		check(old.max_hp==36 and old.hp==(0 if hp==0 else 28) and old.strength==11 and old.acted and old.dead==(hp==0),"known journal HP deficit/death preserved without stacking: "+str(hp))
	var other=g.find_unit("F23_e1");check(other.hp==27 and not Palette.applies(203,other) and not Palette.applies(204,u),"other monsters retain ordinary art and current balanced HP")
	var ui=load("res://scenes/main.tscn").instantiate();ui.game=g;root.add_child(ui);await process_frame;ui.set_process(false)
	var sprites=[]
	for moving in [false,true]:
		ui.moving_id=u.id if moving else "";ui.moving_direction=Vector2i.DOWN
		var art=ui._map_unit_sprite(u);var source=ui.PartySprites.sprite("map_move" if moving else "map",u,2);var original=ui._tex(source.path).get_image();var image=ui._tex(art.path).get_image()
		check(art.path.contains(":reef_clasp_mottled:ready") and art.frame_size==source.frame_size and art.frames==source.frames and art.anchor.size()==source.anchor.size(),"dedicated palette retains full animation atlas: moving="+str(moving))
		var alpha_ok=image.get_size()==original.get_size();var red=0;var purple=0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var c=image.get_pixel(x,y)
				if not is_equal_approx(c.a,original.get_pixel(x,y).a):alpha_ok=false
				if c.a<=0:continue
				if c.r>c.b+.05:red+=1
				if c.b>c.r+.02:purple+=1
		check(alpha_ok,"every source alpha and silhouette pixel retained: moving="+str(moving))
		check(red>0 and purple>0,"both red and purple patches remain visible: moving="+str(moving))
		image.save_png(OUT+("walk" if moving else "idle")+".png");sprites.append({"kind":"walk" if moving else "idle","red_pixels":red,"purple_pixels":purple,"frames":art.frames,"frame_size":art.frame_size,"native_density":art.native_density})
		u.acted=true;var spent=ui._map_unit_sprite(u)
		check(spent.path.contains(":spent") and spent.frame_size==art.frame_size,"spent action keeps same palette identity and frame size")
		u.acted=false
	ui.moving_id="";check(not ui._map_unit_sprite(other).path.contains("reef_clasp"),"shared original revenant texture remains unchanged")
	var report={"checks":checks.size(),"errors":errors,"sprites":sprites,"scope":"F23_e4-only HP, journal migration and every idle/walk alpha pixel; real renderer selects isolated ready/spent map palettes"}
	var f=FileAccess.open(OUT+"logic.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("REEF_CLASP ",JSON.stringify(report));quit(0 if errors.is_empty() else 1)
