extends SceneTree
## Verify the authored arrow is visible up to the last pre-impact movie frame.
const Cinema=preload("res://core/critical_cinema.gd")
const Review=preload("res://core/reviewed_battle_fx.gd")
var errors:Array[String]=[]
func _initialize()->void:
	var owner:=Control.new()
	var player:=Cinema.new(owner)
	for key in Cinema.data().cases:
		player.spec=Cinema.data().cases[key]
		var packed:=FileAccess.get_file_as_bytes(str(player.spec.program))
		player.program=JSON.parse_string(packed.decompress_dynamic(32*1024*1024,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
		player._fx.prepare(Review.data().cinema.get(key,{}),{"hit":true,"hp_before":7,"hp_after":1})
		var is_bow:bool=player.spec.weapon=="弓"
		var flight:Array[int]=[]
		for frame in range(player.program.frames.size()):
			player.elapsed=float(frame)/float(player.program.fps)
			player._fx.clock=player.elapsed-float(player.spec.hit)
			var replace:bool=player._fx.replaces_native()
			var filtered:bool=player._replace_scene_rects(frame,replace)
			if not is_bow:
				if filtered!=(replace and player.elapsed>=2.65):errors.append("other choreography changed "+key)
				continue
			if player._fx.clock>=0:
				if not filtered:errors.append("duplicate impact at "+key+" "+str(frame))
				continue
			var visible_arrow_pixels:=0
			for op in player.program.frames[frame]:
				if int(op[0])==0 and int(op[5]) in [0xebe4d0ff,0xb6c8d2ff] and not filtered:
					visible_arrow_pixels+=1
			if visible_arrow_pixels>=40:flight.append(frame)
		if is_bow:
			var last:=ceili(float(player.spec.hit)*float(player.program.fps))
			var first:=ceili((float(player.spec.hit)-.65)*float(player.program.fps))
			if flight!=range(first,last):errors.append("broken arrow flight "+key+" "+str(flight))
			print(key," visible flight frames ",flight.size()," expected ",last-first)
	player.reset()
	owner.free()
	for msg in errors:push_error(msg)
	quit(0 if errors.is_empty() else 1)
