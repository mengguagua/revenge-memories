extends "res://reports/f25-redesign-20261130/v2/source/play.gd"

const RouteCanvas = preload("res://reports/f25-redesign-20261130/v2/source/route_canvas.gd")
const OUTPUT := "/private/tmp/f25-route-review"
var route_canvas: Node
var map_viewport: SubViewport
var snapshots: Array = []
var approach: Array = []

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var save_hash := FileAccess.get_sha256(V2_SOURCE)
	phantom_screen = SubViewport.new()
	phantom_screen.size = Vector2i(1334, 750)
	phantom_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(phantom_screen)
	phantom_phone = Phone.new()
	phantom_phone.journal_directory_override = OUTPUT
	phantom_screen.add_child(phantom_phone)
	await process_frame
	ui = phantom_phone.game_ui
	ui.instant_mode = true
	ui.game.save_path = V2_SOURCE
	assert(ui.game.load_game())
	ui.game.save_path = OUTPUT + "/working.json"
	assert(ui.game.retry_battle())
	ui._resume_journey()
	await settle()
	ui.set_physics_process(false)

	map_viewport = SubViewport.new()
	map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(map_viewport)
	route_canvas = RouteCanvas.new()
	map_viewport.add_child(route_canvas)
	route_canvas.prepare(205)
	map_viewport.size = Vector2i(ui.game.battle_data.map.width * 16 + 64, ui.game.battle_data.map.height * 16 + 64)
	route_canvas.size = Vector2(map_viewport.size)

	var prior: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(V2_OUT + "real-play.json"))
	assert(prior.passed)
	var g = ui.game
	for turn in range(1, 7):
		if abort:break
		assert(g.turn == turn)
		if turn <= 5:
			await capture_turn(turn)
		for step: Dictionary in prior.trace:
			if int(step.turn) != turn:continue
			var actor: Dictionary = g.find_unit(step.unit)
			var to := Vector2i(int(step.to[0]), int(step.to[1]))
			if step.unit == "eileen":
				var path: Array[Vector2i] = g.path_to(actor, to)
				approach.append({"turn":turn, "to":to, "path":path})
			if not await step_menu(actor, to):break
			choose("interact:myth_box" if turn == 6 and step.unit == "eileen" else "wait")
			await settle()
			if g.F25Infiltration.alerted(g):
				record_failure("Calm route was exposed on " + str(turn) + ": " + str(step.unit))
				break
		if not abort and g.turn == turn:
			key(KEY_S)
			choose("end_turn")
			await settle()

	var box_obtained: bool = g.flags.quest.objects.get("myth_box", false)
	if not abort and (not box_obtained or g.turn != 7 or g.F25Infiltration.alerted(g)):
		record_failure("Ambush start differs from successful playthrough.")
	if not abort:
		copy_state()
		route_canvas.watch = []
		route_canvas.show_route = true
		route_canvas.route_points = approach
		route_canvas.retreat_points = prior.trace.filter(func(step):return step.unit == "eileen" and int(step.turn) >= 7).map(func(step):
			return {"turn":int(step.turn), "to":Vector2i(int(step.to[0]), int(step.to[1]))})
		await save_map("ambush-and-exit")

	var result := {"passed":not abort, "input_count":inputs, "stages":snapshots, "box_obtained":box_obtained,
		"alerted":g.F25Infiltration.alerted(g), "source_unchanged":save_hash == FileAccess.get_sha256(V2_SOURCE), "failures":failures}
	var file := FileAccess.open(OUTPUT + "/snapshot-data.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	print("F25_ROUTE_REPLAY ", not abort, " snapshots=", snapshots.size(), " inputs=", inputs, " failures=", failures)
	map_viewport.queue_free()
	phantom_phone.queue_free()
	await process_frame
	quit(0 if not abort else 1)

func copy_state() -> void:
	var g = ui.game
	route_canvas.game.units = g.units.duplicate(true)
	route_canvas.game.turn = g.turn
	route_canvas.game.flags = g.flags.duplicate(true)

func capture_turn(turn: int) -> void:
	copy_state()
	var g = ui.game
	var enemies: Array = g.living("enemy")
	var enemy_data: Array = []
	var markers := {}
	for index in range(enemies.size()):
		var actor: Dictionary = enemies[index]
		var number := index + 1
		var color: Color = RouteCanvas.WATCH_COLORS[index % RouteCanvas.WATCH_COLORS.size()]
		var cell: Vector2i = g.pos(actor)
		var name := str(actor.name_zh)
		var direction := int(actor.f25_facing)
		var cells: Array[Vector2i] = g.F25Infiltration.sight_cells(g, actor)
		enemy_data.append({"id":actor.id, "name":name, "number":number, "color":"#" + color.to_html(false),
			"direction":direction, "facing":g.F25Infiltration.facing_text(actor), "depth":int(actor.f25_sight),
			"position":cell, "cells":cells, "reinforcement":index >= 6})
		if index >= 6:
			markers[actor.id] = {"text":"+"}
	snapshots.append({"turn":turn, "enemies":enemy_data})
	route_canvas.watch = enemy_data
	route_canvas.mob_tags = markers
	await save_map("turn-%d" % turn)
	route_canvas.mob_tags = {}

func save_map(name: String) -> void:
	route_canvas.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(map_viewport.get_texture().get_image().save_png(OUTPUT + "/" + name + ".png") == OK)
