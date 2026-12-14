extends SceneTree
const Map=preload("res://core/map_skills.gd")
const TMP="/private/tmp/revenge-mapfx-dec14/"
var vp
var ui
var phone
var errors=[]
var records=[]
var capture_directory
func _initialize():
 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")!="1":quit(1);return
 call_deferred("run")
func hero_job(job:Dictionary):
 ui.hero_map_animation.reset();ui.game.new_game();ui.game.save_path="/private/tmp/revenge-mapfx-dec14/hero.json"
 ui.game.world_node=int(ui.game.stages[int(job.stage)].node);ui.game.stage_id=int(job.stage)
 ui.game.battle_data=ui.game.stages[int(job.stage)].duplicate(true);ui.game.chapter=int(ui.game.battle_data.chapter);ui.game.route=str(ui.game.battle_data.route);ui.game.mode="battle"
 ui.game.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false}
 ui.game.ChapterTwo.initialize(ui.game)
 if ui.game.chapter==4:ui.game.ChapterFour.initialize(ui.game)
 ui.game.story_events.clear()
 var hero=job.hero_data.duplicate(true);hero.side="player";hero.position=job.hero_at;hero.acted=false;hero.no_experience=true
 ui.game.MapSkills.clear(hero)
 if job.advanced:ui.game.HeroProfessions.apply(hero);hero.hp=hero.max_hp
 if str(job.key)=="hunapu-bow":hero.item_id=22
 var friend=ui.game.characters.otto.duplicate(true);friend.id="map_preview_friend";friend.side="player";friend.position=job.friend;friend.acted=false
 ui.game.units=[hero,friend]
 for item in job.enemies_data:
  var enemy=item.unit.duplicate(true);enemy.acted=false;ui.game.units.append(enemy)
 ui.game.party=[hero.id,friend.id];ui.game.phase="player";ui.game.turn=1;ui.game.selected_id=hero.id;ui.game.cursor=Vector2i(job.hero_at[0],job.hero_at[1])
 ui.game.move_origin=ui.game.cursor
 ui.view="battle";ui.ui_mode="inspect";ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui.elapsed=.4;ui._clear_menu()
 ui._focus_battle(Vector2i(job.center[0],job.center[1]),true)
 return hero
func setup(job:Dictionary,tier:int):
 ui.hero_map_animation.reset();ui.presentation_audit.clear()
 ui.game.new_game();ui.game.save_path="/private/tmp/revenge-mapfx-dec14/heal.json"
 ui.game.stage_id=int(job.stage);ui.game.world_node=int(ui.game.stages[int(job.stage)].node);ui.game.battle_data=ui.game.stages[int(job.stage)].duplicate(true);ui.game.chapter=int(ui.game.battle_data.chapter);ui.game.route=str(ui.game.battle_data.route);ui.game.mode="battle"
 ui.game.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false};ui.game.ChapterTwo.initialize(ui.game)
 if ui.game.chapter==4:ui.game.ChapterFour.initialize(ui.game)
 var caster=job.caster.duplicate(true);caster.position=job.caster_at;caster.acted=false;caster.hp=caster.max_hp;caster.no_experience=true;Map.clear(caster);caster.map_uses=tier
 var target=job.target.duplicate(true);target.position=job.target_at;target.hp=3;Map.clear(target)
 var friend=job.friend.duplicate(true);friend.position=job.other_at;Map.clear(friend)
 var enemy=job.enemy.duplicate(true);enemy.position=job.enemy_at
 ui.game.units=[caster,target,friend,enemy];ui.game.party=[caster.id,target.id,friend.id];ui.game.phase="player";ui.game.turn=3;ui.game.selected_id=caster.id;ui.game.cursor=ui.game.pos(target);ui.game.move_origin=ui.game.pos(caster);ui.game.story_events.clear()
 ui.view="battle";ui.ui_mode="map_target";ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui.elapsed=.4;ui._clear_menu();ui._focus_battle(Vector2i(job.focus[0],job.focus[1]),true)
 ui._refresh_map_forecast()
func fixture(wall:bool=false,mounted:bool=false):
 ui.hero_map_animation.reset();ui.map_status_detail_page=-1;ui._clear_menu();ui.audio.stop_all()
 var g=ui.game;g.new_game();g.save_path="/private/tmp/revenge-mapfx-dec14/profession.json";g.stage_id=105;g.world_node=int(g.stages[105].node);g.battle_data=g.stages[105].duplicate(true);g.chapter=1;g.route="alm";g.mode="battle";g.phase="player";g.turn=3;g.rng_state=17
 g.flags.quest={"objects":{},"evacuated":[],"freed":[],"burn_streak":0,"reinforced":false,"mid_done":false};g.story_events.clear();g.battle_outcome=""
 var a=g._initial_character("otto" if wall else "roan");a.class_id=22 if wall else 20;a.side="player";a.position=[16,21] if wall else [9,21];a.hp=40;a.max_hp=40;a.strength=22 if wall else 16;a.defence=18 if wall else 10;a.item_id=2 if wall else 22;a.acted=false;a.no_experience=true;Map.clear(a)
 var offsets=[Vector2i(0,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(-1,0),Vector2i(2,1)] if wall else [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i(1,1)]
 var units=[a];var template=g.battle_data.enemies.filter(func(u):return int(u.class_id)==6)[0]
 for i in range(offsets.size()):
  var e=template.duplicate(true);e.id="capture_enemy_"+str(i);e.name_zh="演示敌兵";e.side="enemy";e.acted=false;e.position=[16+offsets[i].x,21+offsets[i].y];e.hp=38;e.max_hp=38;e.strength=31;e.defence=[8,6,16,10,18,8][i];e.item_id=0;e.class_id=1 if i==0 and mounted else 6;e.no_experience=true;units.append(e)
 var friend=g._initial_character("hunapu");friend.side="player";friend.position=[16,22] if wall else [10,21];friend.acted=false
 if wall:units.append(friend)
 g.units=units;g.party=[a.id,friend.id];g.selected_id=a.id;g.cursor=Vector2i(16,21);g.move_origin=g.pos(a)
 ui.view="battle";ui.ui_mode="whole_capture";ui.busy=false;ui.notice_time=0;ui.phase_time=0;ui.elapsed=0;ui.instant_mode=true;ui._focus_battle(Vector2i(13,21),true)
 return a
func picture():
 ui.queue_redraw();phone._sync_controls();phone.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 for msg in ui.layout_errors+phone.layout_errors:
  if not errors.has(msg):errors.append(msg)
func point(pos:Array)->Vector2:
 return ui._canvas_offset()+ui.map_offset+ui._battle_cell_screen(Vector2i(pos[0],pos[1]))+Vector2(8,8)
func relative(pos:Array,crop:Rect2i)->Array:
 var v=point(pos)-Vector2(crop.position);return [v.x,v.y]
func record(actor,center):
 var g=ui.game;var orig=ui.hero_map_animation
 ui._clear_menu();ui.busy=true;ui.ui_mode="whole_capture";ui.notice_time=0;ui.phase_time=0;ui.elapsed=.4
 g.battle_outcome="";g.cursor=center;g.selected_id=actor.id
 var r=Map.apply(g,actor.id,center,Vector2i.RIGHT)
 if not r.get("valid",false):errors.append(str(actor.id)+": "+str(r.get("reason","invalid")));return
 var key=str(r.key);orig.prepare(r)
 var sw=160;var bias=7
 if key in ["eileen_advanced","eileen_base"]:sw=208 if r.advanced else 160;bias=14 if r.advanced else 9
 if key in ["hunapu_advanced","hunapu_bow"]:sw=176
 if key in ["saint","healer","cross_rain"]:sw=224 if key=="saint" else 208;bias=28 if key=="cross_rain" else 8
 var focus=(point(r.actor_unit.position)+point(r.center))*.5
 if r.get("male",false):focus=point(r.actor_unit.position)+Vector2(float(r.depth)*8,0)
 if r.get("magic",false):focus=point(r.center)-Vector2(10,0)
 var size=Vector2i(sw,sw*5/8);var view=phone.game_view.size_2d_override
 var top=Vector2i((focus-Vector2(size)/2-Vector2(0,bias)).round())
 top.x=clampi(top.x,0,view.x-size.x);top.y=clampi(top.y,0,view.y-size.y)
 var crop=Rect2i(top,size);var box=Rect2i(top*4,size*4)
 var n=roundi(orig.duration()*60)
 var meta={"key":key,"name":r.name,"stage":g.battle_data.code,"map":g.battle_data.name_zh,"actor":r.actor,"caster":r.actor_unit.name_zh,"advanced":r.advanced,"from":relative(r.actor_unit.position,crop),"center":relative(r.center,crop),"targets":[],"seconds":orig.duration(),"release":orig.spec.release,"contact":orig.spec.impact,"frames":n,"width":size.x,"height":size.y,"rect":[box.position.x+phone.game_rect.position.x,box.position.y+phone.game_rect.position.y,box.size.x,box.size.y],"scale":phone.pixel_scale,"camera":[ui.battle_camera.x,ui.battle_camera.y],"screen":[vp.size.x,vp.size.y],"actorSprite":orig.spec.actor.path,"poses":orig.spec.actor.timeline,"range":[],"other":[],"status":orig.spec.get("status",0)}
 for h in r.targets:
  var a={"id":h.id,"pos":relative(h.position,crop),"number":h.get("damage",h.get("heal",0)),"hit":orig.hit_time(h),"before":h.hp_before,"after":h.hp_after,"taunted":h.get("taunted",false),"status":h.get("status_name",""),"bonus":h.get("center_bonus",0)}
  meta.targets.append(a)
 for c in r.cells:meta.range.append(relative([c.x,c.y],crop))
 for u in g.units:
  if u.id!=r.actor and not r.targets.any(func(h):return h.id==u.id):meta.other.append(relative(u.position,crop))
 if key=="cross_rain":
  var v=orig.profession_context.launch-ui.battle_camera+ui._canvas_offset()+ui.map_offset-Vector2(top)
  meta.launch=[v.x,v.y];meta.gravity=orig.spec.gravity
 var prefix=TMP+key
 for pass_id in range(2):
  var player=orig
  if pass_id==1:
   player=load(capture_directory+"/plate.gd").new(ui)
   ui.hero_map_animation=player
   player.prepare(r);player.bare=true
   var alpha=ui.map_actor_alpha.duplicate(true)
   for u in g.units:ui.map_actor_alpha[u.id]=0.
   await picture();await picture()
   phone.game_view.get_texture().get_image().get_region(box).save_png(prefix+"-terrain.png")
   ui.map_actor_alpha=alpha;player.bare=false
  var out=FileAccess.open(prefix+("-original" if pass_id==0 else "-plate")+".rgba",FileAccess.WRITE)
  for frame in range(n):
   player._step(frame/60.);await picture()
   if frame==0:
    await picture()
    if pass_id==0:vp.get_texture().get_image().save_png(prefix+"-full.png")
   var pixels=phone.game_view.get_texture().get_image().get_region(box)
   pixels.convert(Image.FORMAT_RGBA8);out.store_buffer(pixels.get_data())
  out.close()
  if pass_id==0:
   meta.audit=player.audit.duplicate(true);meta.cues=orig.spec.get("sounds",[])
  player.reset()
 ui.hero_map_animation=orig
 records.append(meta)
 var data=FileAccess.open(capture_directory+"/../qa/records.json",FileAccess.WRITE)
 data.store_string(JSON.stringify({"jobs":records,"errors":errors,"fps":60,"source":"Godot phone SubViewport · exact game renderer and separate no-FX plate, directed placements"}, "  "));data.close()
 print("MAP_FX_CAPTURE ",key," ",n," ",meta.targets.size()," ",meta.rect)
func run():
 capture_directory=get_script().resource_path.get_base_dir()
 DirAccess.make_dir_recursive_absolute(TMP+"slots")
 vp=SubViewport.new();vp.size=Vector2i(2556,1179);vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
 phone=load("res://scenes/phone.tscn").instantiate();phone.safe_area_override=Rect2(177,0,2202,1116);phone.journal_directory_override=TMP+"slots";vp.add_child(phone);await process_frame
 ui=phone.game_ui;ui.set_process(false);ui.set_physics_process(false);ui.instant_mode=true
 assert(phone.pixel_scale==4)
 var jobs=JSON.parse_string(FileAccess.get_file_as_string("res://reports/map-skills-20261029/visual-fixtures.json"))
 for job in jobs:
  var a=hero_job(job);await record(a,Vector2i(job.center[0],job.center[1]))
 var heals=JSON.parse_string(FileAccess.get_file_as_string(capture_directory+"/../../../healer-map-20261104/sources/runtime.json")).jobs
 for job in heals:
  setup(job,0);await record(ui.game.units[0],ui.game.pos(ui.game.units[1]))
 for wall in [true,false]:
  var a=fixture(wall);ui._focus_battle(Vector2i(16,21) if wall else Vector2i(13,21),true)
  await record(a,Vector2i(16,21))
 ui.audio.stop_all();phone.queue_free();await process_frame;vp.queue_free();await process_frame
 print("MAP_FX_COMPLETE ",records.size()," ",errors);quit(0 if records.size()==9 and errors.is_empty() else 1)
