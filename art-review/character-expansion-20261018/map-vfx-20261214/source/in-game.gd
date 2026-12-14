extends "capture.gd"
## This capture uses the unmodified game player and draws live FX at 60 Hz.
## The old comparison plates and their baseline recordings are never overwritten.
const DEST="/private/tmp/map-vfx-integration-1214/"
func record(actor,center):
 var g=ui.game
 var player=ui.hero_map_animation
 ui._clear_menu();ui.busy=true;ui.ui_mode="whole_capture";ui.notice_time=0;ui.phase_time=0;ui.elapsed=.4
 g.battle_outcome="";g.cursor=center;g.selected_id=actor.id
 var receipt=Map.apply(g,actor.id,center,Vector2i.RIGHT)
 if not receipt.get("valid",false):
  errors.append(str(actor.id)+": "+str(receipt.get("reason","invalid")))
  return
 var key=str(receipt.key)
 var jobs=JSON.parse_string(FileAccess.get_file_as_string(capture_directory+"/../qa/records.json")).jobs
 var sample=jobs.filter(func(j):return j.key==key)[0]
 var box=Rect2i(sample.rect[0],sample.rect[1],sample.rect[2],sample.rect[3])
 box.position-=Vector2i(phone.game_rect.position)
 var before=g.units.duplicate(true)
 player.prepare(receipt)
 var file=FileAccess.open(DEST+key+".rgba",FileAccess.WRITE)
 var frames=roundi(player.duration()*60)
 for i in range(frames):
  player._step(i/60.)
  await picture()
  if i==0:await picture()
  var im=phone.game_view.get_texture().get_image().get_region(box)
  im.convert(Image.FORMAT_RGBA8)
  file.store_buffer(im.get_data())
 file.close()
 player._step(player.duration())
 if g.units!=before or player.audit.contacts.size()!=receipt.targets.size():errors.append(key+": display side effects or missing hit")
 if int(sample.frames)!=frames:errors.append(key+": changed clock")
 if sample.audit.sounds.size()!=player.audit.sounds.size():errors.append(key+": missing cue")
 for i in range(player.audit.sounds.size()):
  if sample.audit.sounds[i].key!=player.audit.sounds[i].key or absf(sample.audit.sounds[i].time-player.audit.sounds[i].time)>.0001:errors.append(key+": cue shifted")
 var row=player.audit.duplicate(true)
 row["width"]=box.size.x;row["height"]=box.size.y;row["frames"]=frames
 records.append(row)
 player.reset()
 if not ui.map_actor_alpha.is_empty():errors.append(key+": residual actor mask")
 var logFile=FileAccess.open(capture_directory+"/../qa/in-game.json",FileAccess.WRITE)
 logFile.store_string(JSON.stringify({"records":records,"errors":errors},"  "));logFile.close()
 print("IN_GAME_MAP ",key," ",frames," frames ",player.audit.contacts.size()," hits")
 await check_direction(receipt)

# Rotate the captured arrangement for rendering checks. This does not re-cast
# the skill, use another charge or consume any gameplay randomness.
func check_direction(receipt):
 var key=str(receipt.key)
 var rotations=[2]
 if key in ["hunapu_advanced","hunapu_bow","cross_rain"]:rotations=[1,2,3]
 if key=="bastion":return
 var caster=Vector2i(receipt.actor_unit.position[0],receipt.actor_unit.position[1])
 var p=ui.hero_map_animation
 var units=ui.game.units
 ui.game.units=[]
 var middle=Vector2i(13,14)
 for turn in rotations:
  var facing=Vector2i.RIGHT
  for k in range(turn):facing=Vector2i(-facing.y,facing.x)
  var base=middle-facing*2
  var convert=func(cell):
   var delta=Vector2i(cell[0],cell[1])-caster
   return base+facing*delta.x+Vector2i(-facing.y,facing.x)*delta.y
  var r=receipt.duplicate(true)
  r.actor_unit.position=[base.x,base.y]
  r.facing=[facing.x,facing.y]
  var c=convert.call(r.center)
  r.center=[c.x,c.y]
  for hit in r.targets:
   var to=convert.call(hit.position)
   hit.position=[to.x,to.y];hit.unit.position=hit.position
  r.cells=r.cells.map(convert)
  ui._focus_battle(middle,true)
  p.prepare(r)
  var sampleTime=.55 if r.male else .43
  if key=="cross_rain":sampleTime=1.55
  if key=="hunapu_advanced":sampleTime=.66
  p._step(sampleTime)
  await picture();await picture()
  var pos=point([middle.x,middle.y])
  var viewport=phone.game_view.get_texture().get_image()
  viewport.get_region(Rect2i(Vector2i(pos*4)-Vector2i(456,412),Vector2i(912,824))).save_png(DEST+key+"-"+str(turn)+".png")
  p._step(p.duration())
  if p.audit.contacts.size()!=r.targets.size():errors.append(key+" angle contacts")
  p.reset()
 ui.game.units=units
