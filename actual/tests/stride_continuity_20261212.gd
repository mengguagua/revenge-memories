extends SceneTree
## Sample the campaign movement controller without rendering or touching a save.
class Probe extends "res://core/main.gd":
	var actor: Dictionary
	var poses: Array[int] = []
	var positions: Array[Vector2] = []
	var idle_ok := true
	var observer: Dictionary
	var waits: Array[float] = []

	func _focus_battle(_cell: Vector2i, _force: bool = false) -> void:
		pass

	func _wait(seconds: float) -> void:
		var sprite = _map_unit_sprite(actor)
		if sprite.has("native_cycle"):
			poses.append(_native_map_pose(sprite, moving_id == actor.id))
		else:
			poses.append(int(sprite.directions.right[moving_frame]))
		positions.append(moving_position)
		var idle = _map_unit_sprite({"id":"observer", "class_id":21, "side":"player"})
		idle_ok = idle_ok and _native_map_pose(idle) == int(idle.idle_alignment.frame)
		if not observer.is_empty():
			var other = _map_unit_sprite(observer)
			var phase = int(elapsed * 60.0988) % int(other.cycle_ticks.reduce(func(a,b):return a+b))
			for n in range(other.native_cycle.size()):
				if phase < int(other.cycle_ticks[n]):
					idle_ok = idle_ok and _native_map_pose(other, false) == int(other.native_cycle[n])
					break
				phase -= int(other.cycle_ticks[n])
			waits.append(seconds)
		elapsed += seconds / animation_speed

var checks := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func puppet_strides(ui: Probe) -> void:
	var path = [Vector2i(3,3), Vector2i(4,3), Vector2i(4,4), Vector2i(3,4), Vector2i(3,3)]
	for cid in ui.game.Mechanical.MODELS:
		var model = ui.game.Mechanical.MODELS[cid]
		var actor = {"id":"moving", "side":"enemy", "unit_kind":"mechanical_puppet",
			"mechanical_model":model, "position":[3,3], "class_id":cid}
		ui.game.Mechanical.prepare(actor)
		var keys = ui.game.Mechanical.part_keys(actor)
		for mask in range(1 << keys.size()):
			for speed in [1.0, 3.0]:
				ui.actor = actor.duplicate(true)
				for n in range(keys.size()):
					if mask & (1 << n): ui.actor.parts[keys[n]].hp = 0
				ui.observer = ui.actor.duplicate(true)
				ui.observer.id = "same_model_idle"
				ui.elapsed = 0.0 if speed == 1.0 else 1.31
				ui.animation_speed = speed
				ui.poses.clear()
				ui.positions.clear()
				ui.waits.clear()
				ui.idle_ok = true
				await ui._animate_move(ui.actor,path)
				var label = "%s state %d x%s" % [model,mask,speed]
				check(ui.poses.size()==16 and ui.waits.all(func(s):return is_equal_approx(s,.035)), label+" 4 ticks per tile")
				check(ui.idle_ok, label+" same model idle")
				check(ui.moving_id.is_empty() and not ui.busy and ui.game.cursor==path[-1], label+" completion")
				for t in range(ui.poses.size()):
					var leg = t >> 2
					var expected = [4,0,12,8][leg]+((t >> 1) & 3)
					var start = Vector2(path[leg])*16
					var direction = Vector2(path[leg+1]-path[leg])
					check(ui.poses[t]==expected, label+" pose "+str(t))
					check(ui.positions[t]==start+direction*4*((t%4)+1), label+" position "+str(t))

func run() -> void:
	var ui = Probe.new()
	ui.instant_mode = true
	var path = [Vector2i(3,3), Vector2i(4,3), Vector2i(4,4), Vector2i(4,5)]
	for id in ["hunapu", "eileen", "horse", "mage", "M11_refugees0"]:
		var cid: int = {"hunapu":21, "eileen":11, "horse":4, "mage":15, "M11_refugees0":14}[id]
		for speed in [1.0, 3.0]:
			ui.actor = {"id":id, "class_id":cid, "side":"enemy" if id=="mage" else "player",
				"position":[3,3], "neutral":id=="M11_refugees0"}
			ui.poses.clear()
			ui.positions.clear()
			ui.animation_speed = speed
			ui.elapsed = 0.0 if speed == 1.0 else 1.31
			var route = [path[0], path[1]] if id=="M11_refugees0" else path
			await ui._animate_move(ui.actor, route)
			var label = "%s x%s" % [id, speed]
			check(ui.poses.size() == 16 * (route.size()-1), label+" tick count")
			check(ui.moving_id.is_empty() and not ui.busy and ui.game.cursor==route[-1], label+" completion")
			check(ui.idle_ok, label+" simultaneous idle")
			for t in range(ui.poses.size()):
				var expected: int = (2 if t < 16 else 4) + ((t >> 3) & 1)
				if id == "horse" and t < 16:
					expected = [2,9,3,9][t >> 2]
				if id == "mage" and t >= 16:
					var phase = t % 22
					expected = 8 if phase < 7 else 9 if phase < 11 else 10 if phase < 18 else 9
				check(ui.poses[t] == expected, label+" stride "+str(t))
				check(ui.positions[t] == Vector2(48+mini(t+1,16),48+maxi(t-15,0)), label+" path "+str(t))
			if id=="hunapu":
				ui.moving_id = id
				ui.moving_direction = Vector2i.RIGHT
				ui.elapsed = 17.0 / 60.0988
				check(ui._native_map_pose(ui._map_unit_sprite(ui.actor))==3, label+" outside movement uses elapsed")
				ui.moving_id = ""
	await puppet_strides(ui)
	ui.free()
	print("STRIDE_CONTINUITY ", checks, " checks, ", errors, " errors")
	quit(1 if errors else 0)
