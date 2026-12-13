extends SceneTree
## Exercise real selectors and score visible position changes on both sides of each seam.
const Registration = preload("res://core/battle_registration.gd")
const ReviewFx = preload("res://core/reviewed_battle_fx.gd")
const Reviewed = preload("res://core/reviewed_animations.gd")
const Slash = preload("res://core/xsxb_slash.gd")
const PROBES := {
	# Frame count, contact, and inclusive windows measured on the body atlas.
	"eileen": [312, 128, [[55, 66], [111, 124]]],
	"eileen_promoted": [312, 128, [[55, 66], [111, 124]]],
	"11_ally": [312, 128, [[55, 66], [111, 124]]],
	"22_ally": [535, 245, [[325, 326], [530, 531]]],
	"22_enemy": [535, 245, [[325, 326], [530, 531]]],
	"1_ally": [210, 101, [[0, 76], [130, 208]]],
	"1_enemy": [210, 101, [[0, 76], [130, 208]]],
	"6_ally": [219, 82, [[0, 63], [148, 216]]],
	"10_ally": [385, 195, []],
	"10_enemy": [385, 195, []],
	"3_ally": [187, 108, []],
	"5_ally": [158, 79, []],
	"5_enemy": [58, 38, []],
	# His feet are fixed with a shared anchor in battle_art, including idle and reactions.
	"23_ally": [208, 95, []]
}
var ui
var errors := []
var metrics := {}
var clips := {}
var blade_samples := {}
var palette_paths := {}
var checks := 0
var frames := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		errors.append(label)
		if errors.size() <= 10:
			push_error(label)

func fixture(profile: String, art: Dictionary) -> Dictionary:
	var hero := "hunapu" if profile == "23_ally" else "eileen" if profile.begins_with("eileen") else ""
	var a: Dictionary = ui.game.characters.get(hero, ui.game.characters.eileen).duplicate(true)
	a.merge({"id":hero if hero else "test_actor", "class_id":int(art.reviewed_class_id),
		"side":"enemy" if profile.ends_with("enemy") else "player", "character_id":a.character_id if hero else 0,
		"position":[4,4], "hp":30, "max_hp":30, "promoted":false}, true)
	if profile in ["eileen_promoted","23_ally"]:
		ui.game.HeroProfessions.apply(a)
	var b: Dictionary = ui.game.characters.hunapu.duplicate(true)
	b.merge({"id":"test_target", "side":"player" if a.side=="enemy" else "enemy", "class_id":6,
		"character_id":0, "position":[5,4], "hp":30, "max_hp":30}, true)
	ui.game.units = [a,b]
	ui.combat = {"attacker":a.id, "defender":b.id, "distance":1, "initiative_side":a.side}
	return {"attacker":a.id,"defender":b.id,"weapon_index":1003 if profile=="5_enemy" else 0,
		"hit":true,"critical":false,"hp_before":30,"hp_after":29}

func measure(img: Image, art: Dictionary, slot: int, score_motion: bool) -> Dictionary:
	var size := Vector2i(art.frame_size[0], art.frame_size[1])
	var start := Vector2i(slot % int(art.columns), floori(float(slot) / int(art.columns))) * size
	var tile := img.get_region(Rect2i(start, size))
	var used := tile.get_used_rect()
	var result := {"bounds":Rect2(used.position + start, used.size), "center":Vector2.ZERO}
	if not score_motion or not used.has_area():
		return result
	var sum := Vector2.ZERO
	var area := 0.0
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var weight := tile.get_pixel(x, y).a
			sum += Vector2(x + 0.5, y + 0.5) * weight
			area += weight
	result.center = sum / area / float(art.native_density)
	return result

func clipped(art: Dictionary, slot: int, at: Vector2, flip: bool, bounds: Rect2) -> bool:
	if not bounds.has_area(): # Deliberate offscreen vanish poses.
		return false
	var region: Dictionary = ui.battle_animation.clipped_region(art, slot, at, flip)
	return region.is_empty() or not region.source.encloses(bounds)

func check_blade(profile: String, fx, art: Dictionary, origin: Vector2, tick: int, slot: int, at: Vector2, flip: bool):
	var spec: Dictionary = Slash.data().registration.profiles[fx.profile]
	for phase in range(2):
		var reg: Dictionary = fx.weapon_registration(phase, 7, art, origin, profile.ends_with("enemy"), tick)
		if tick < reg.start_tick or tick > reg.end_tick:
			continue
		var mark: Dictionary = spec.anchors[str(slot)]
		check(reg.pose == slot, "synchronized blade pose " + profile)
		for name in ["hilt","tip"]:
			var local := Vector2(mark[name][0], mark[name][1]) / float(art.native_density)
			if flip:
				local.x = float(art.frame_size[0])/art.native_density - local.x
			check(reg[name].distance_to(at + local) < 0.001, "body and slash " + profile + "/" + str(tick))
		blade_samples[profile][phase] += 1

func run():
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Registration.DATA)).offsets
	check(table.size() == PROBES.size() - 1, "registration probe coverage")
	check(Registration.offset("unregistered", 56) == Vector2.ZERO, "other programs stay unchanged")
	ui = load("res://scenes/main.tscn").instantiate()
	ui.game.save_path = "/private/tmp/battle-registration-unused.json"
	ui.game.slot_directory = "/private/tmp/battle-registration-unused-slots"
	root.add_child(ui)
	await process_frame
	ui.set_process(false)
	ui.game.new_game()
	ui.instant_mode = true
	ui.audio.stop_all()
	ui.audio.set_sfx_enabled(false)
	ui.audio.set_music_enabled(false)
	ui.audio.set_process(false)
	var controller = ui.battle_animation
	var owner := Control.new()
	var fx := Slash.new(owner)
	var palette: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_style_20261212.json"))
	for path in palette:
		var texture: Texture2D = ui._tex(path)
		var base: String = palette[path].path
		check(Reviewed.style(path).path == base and texture != null and texture.resource_path == Reviewed.Poses.texture_path(base), "style route " + path)
		if texture != null:
			palette_paths[path] = base
	for profile in PROBES:
		controller.reset()
		var art: Dictionary = Reviewed.metadata().battle[profile]
		var e := fixture(profile, art)
		controller.active_event = e.duplicate(true)
		var chosen: Dictionary = controller.selection(e)
		var program := str(chosen.get("key",""))
		check((table.has(program) or profile == "23_ally") and program in art.reviewed_variants.values(), "active program " + profile)
		if program not in art.reviewed_variants.values():
			continue
		var current: Dictionary = chosen.sprite
		var actor: Dictionary = ui.game.find_unit(e.attacker)
		var origin: Vector2 = controller.origin(actor, ui.combat)
		var slash_enabled := fx.prepare(actor, e, chosen)
		check(slash_enabled == (profile in ["10_ally","10_enemy","eileen_promoted","23_ally"]), "slash routing " + profile)
		if slash_enabled:
			blade_samples[profile] = [0, 0]
		if profile == "23_ally":
			check(Vector2(current.anchor[0],current.anchor[1]) == Vector2(40,68) and
				Vector2(art.anchor[0],art.anchor[1]) == Vector2(40,64), "promoted anchor without mutating metadata")
		var spec: Array = PROBES[profile]
		var variant: Dictionary = chosen.variant
		var source := variant.duplicate(true)
		check(variant.frames.size() == spec[0] and int(variant.contact_tick) == spec[1], "timing " + profile)
		var lift := -1 if profile in ["eileen", "eileen_promoted", "10_ally", "10_enemy"] else -3 if profile=="5_enemy" else 0
		check(Registration.offset(program, spec[1]) == Vector2(0,lift), "contact alignment " + profile)
		var previous := -1
		for row in table.get(program, []):
			check(previous < row[0] and row[0] <= row[1] and row[1] < spec[0], "ordered ranges " + profile)
			previous = int(row[1])
		var plan := ReviewFx.battle_plan(program, e)
		controller.review_fx.prepare(plan, e)
		var original: Image = load(art.path).get_image()
		# Measure the archived December 12 registration against its own atlas.
		# The new display spans are exercised by character_poses_20261213.gd.
		var atlas: Image = load(palette_paths.get(current.path,current.path)).get_image()
		for img in [original,atlas]:
			if img.is_compressed():
				img.decompress()
		check(original.get_size() == atlas.get_size(), "same atlas geometry " + profile)
		clips[profile] = [0,0]
		var centers := {}
		var before := []
		var after := []
		var axis := 1 if int(art.reviewed_class_id) == 11 else 0
		for tick in range(spec[0]):
			var frame: Dictionary = variant.frames[tick]
			var delta := Registration.offset(program, tick)
			var raw := Vector2(frame.offset[0] + frame.get("shake",0), frame.offset[1])
			var stamp: String = profile + "/" + str(tick)
			frames += 1
			check(controller.show_frame(e, tick), "controller seek " + stamp)
			check(ui.combat_offsets[e.attacker] == raw + delta and ui.combat_poses[e.attacker] == frame.frame, "pose " + stamp)
			if plan.has("actor") and delta != Vector2.ZERO:
				controller.review_fx.seek((tick - spec[1]) / float(variant.native_fps), false)
				check(controller.review_fx.actor_pose().is_empty(), "no staged actor override " + stamp)
			var slot := int(frame.frame)
			var flip: bool = bool(frame.flip) != profile.ends_with("enemy")
			var shift := Vector2.ZERO
			if flip and slot < int(art.source_oam_frame_count):
				shift = Vector2(art.oam_flip_origin_offset[0], art.oam_flip_origin_offset[1])
			var source_at := origin + raw + shift - Vector2(art.anchor[0], art.anchor[1])
			var at: Vector2 = origin + ui.combat_offsets[e.attacker] + shift - Vector2(current.anchor[0], current.anchor[1])
			if slash_enabled:
				check_blade(profile, fx, current, origin, tick, slot, at, flip)
			var body := fx.actor_graphic(current,slot)
			var draw_slot := 0 if int(body.frames)==1 else int(body.get("xsxb_frame",slot))
			if not centers.has(slot):
				var old_image: Image = original if body.path == current.path else load(body.path).get_image()
				var new_image: Image = atlas if body.path == current.path else ui._tex(body.path).get_image()
				if body.path != current.path:
					for img in [old_image,new_image]:
						if img.is_compressed():
							img.decompress()
				centers[slot] = [measure(old_image, body, draw_slot, not spec[2].is_empty()), measure(new_image, body, draw_slot, not spec[2].is_empty())]
			for side in range(2):
				var tile: Dictionary = centers[slot][side]
				var position := source_at if side == 0 else at
				if clipped(body, draw_slot, position, flip, tile.bounds):
					clips[profile][side] += 1
				var point: Vector2 = tile.center
				if flip:
					point.x = float(art.frame_size[0]) / art.native_density - point.x
				var track := before if side == 0 else after
				track.append((point + position)[axis])
		check(clips[profile][1] == 0, "body fits field " + profile)
		if spec[2].is_empty() or axis == 1:
			check(clips[profile][0] > 0, "original clip reproduced " + profile)
		if slash_enabled:
			check(0 not in blade_samples[profile], "both blade phases " + profile)
		if not spec[2].is_empty():
			metrics[profile] = []
		for window in spec[2]:
			var old := 0.0
			var new := 0.0
			for tick in range(window[0] + 1, window[1] + 1):
				old = maxf(old, absf(before[tick] - before[tick-1]))
				new = maxf(new, absf(after[tick] - after[tick-1]))
			check(new < 0.7 * old, "smaller visible jump " + profile + str(window))
			metrics[profile].append([window, snappedf(old,0.01), snappedf(new,0.01)])
		check(source == variant, "cached frames intact " + profile)
		controller.reset()
		await controller.play(e)
		check(controller.contact_calls == 1 and ui.game.find_unit(e.defender).hp == 29, "single contact " + profile)
		check(ui.combat_offsets[e.attacker] == Vector2.ZERO and controller.effects.is_empty(), "cleanup " + profile)
	fx.reset()
	owner.free()
	controller.reset()
	print("BATTLE_REGISTRATION ", JSON.stringify({"checks":checks,"frames":frames,"peak_steps":metrics,
		"clipped_frames":clips,"blade_samples":blade_samples,"palette_paths":palette_paths,"errors":errors}))
	ui.queue_free()
	# Let the dummy audio backend release pending streams on a headless runner.
	await create_timer(0.08).timeout
	quit(0 if errors.is_empty() else 1)
