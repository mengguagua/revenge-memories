extends RefCounted
## Original tactical-map OAM/pose programs, separate from close-up combat.
## Assets and evidence: data/full_map_effects.json. No invented spell substitute.
const FPS = 60.0988
const ReviewFx = preload("res://core/reviewed_battle_fx.gd")
const POTION_ICON = "res://assets/shop-ui/potion.png"
const POTION_CONTACT_TICK := 12
const POTION_END_TICK := 61
const CAVE_SIGIL = "res://assets/s22-altar-20261119/cave-stone-sigil.png"
const CAVE_SIGIL_SIZE := Vector2(40, 40)
const CAVE_SIGIL_COLUMNS := 5
const CAVE_SIGIL_FRAMES := 19
const CAVE_SIGIL_FPS := 16.0
const CAVE_SIGIL_PIVOT := Vector2(20, 30)
static var _cache: Dictionary = {}
var _owner: WeakRef
var _generation := 0
var _program: Dictionary = {}
var _cell := Vector2i.ZERO
var _frame = 0
var _active = false
var _altar_frame := -1
var _altar_caption := ""
var _review_time := 0.0
var _review_effect := ""
var _potion_tick := -1
var _potion_hp := 0
var _hidden_ids: Array[String] = []
var _saved_alpha: Dictionary = {}
var _saved_modulate := Color.WHITE
var _emphasis_active = false
var emphasis_register = 0
var missing_programs: Array[int] = []
var ticks_played = 0

func _init(owner) -> void:
	_owner = weakref(owner)

func _ui():
	return _owner.get_ref() if _owner != null else null

static func source() -> Dictionary:
	if _cache.is_empty():
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign_map_effects.json"))
		if raw is Dictionary: _cache = raw
	return _cache

static func summon_program(unit: Dictionary, disappearing: bool = false) -> int:
	if str(unit.get("side", "player")) == "player": return 1
	var cid = int(unit.get("class_id", 0))
	return int(({5: 4, 3: 11, 11: 6, 17: 8, 16: 2, 18: 11} if disappearing else {5: 3, 3: 11, 11: 5, 17: 7, 16: 1, 18: 11}).get(cid, -1))

func reset() -> void:
	_generation += 1
	var ui = _ui()
	if ui != null:
		for id in _hidden_ids:
			if _saved_alpha[id] == null: ui.map_actor_alpha.erase(id)
			else: ui.map_actor_alpha[id] = _saved_alpha[id]
		if _emphasis_active: ui.self_modulate = _saved_modulate
		ui.map_offset = Vector2.ZERO
		ui.queue_redraw()
	_hidden_ids.clear()
	_saved_alpha.clear()
	_emphasis_active = false
	emphasis_register = 0
	_active = false
	_program = {}
	_altar_frame = -1
	_altar_caption = ""
	_review_effect = ""
	_potion_tick = -1
	_potion_hp = 0

func dispose() -> void:
	reset()
	_owner = null

func _hide(unit: Dictionary) -> void:
	var ui = _ui()
	if ui == null: return
	var id = str(unit.id)
	if not _hidden_ids.has(id):
		_hidden_ids.append(id)
		_saved_alpha[id] = ui.map_actor_alpha.get(id)
	ui.map_actor_alpha[id] = 0.0

func _restore(id: String) -> void:
	var ui = _ui()
	if not _hidden_ids.has(id): return
	if ui != null:
		if _saved_alpha[id] == null: ui.map_actor_alpha.erase(id)
		else: ui.map_actor_alpha[id] = _saved_alpha[id]
	_hidden_ids.erase(id)
	_saved_alpha.erase(id)

func draw() -> void:
	var ui = _ui()
	if ui == null: return
	if _altar_frame >= 0:
		var source_cell := Vector2(_altar_frame % CAVE_SIGIL_COLUMNS, floori(float(_altar_frame) / CAVE_SIGIL_COLUMNS))
		var origin: Vector2 = ui._battle_cell_screen(_cell) + Vector2(8, 15) - CAVE_SIGIL_PIVOT
		ui.draw_texture_rect_region(ui._tex(CAVE_SIGIL), Rect2(origin, CAVE_SIGIL_SIZE), Rect2(source_cell * CAVE_SIGIL_SIZE, CAVE_SIGIL_SIZE))
	if _potion_tick>=0:_draw_potion(ui)
	if not _active or _program.is_empty(): return
	var offset = Vector2(_program.tile_origin_offset[0], _program.tile_origin_offset[1])
	var anchor = Vector2(_program.anchor[0], _program.anchor[1])
	ui._draw_frame(_program, _frame, ui._battle_cell_screen(_cell) + offset - anchor)
	if not _review_effect.is_empty():
		var point: Vector2 = ui._battle_cell_screen(_cell)+Vector2(8,8)
		ReviewFx.draw_effect(ui,_review_effect,_review_time,point,false,.9,ui._visible_native_rect())

func _draw_potion(ui) -> void:
	var tile: Vector2=ui._battle_cell_screen(_cell)
	var bounds: Rect2=ui._visible_native_rect()
	if _potion_tick<POTION_CONTACT_TICK:
		var icon := tile+Vector2(0,-18-roundf(_potion_tick*.4))
		icon=icon.clamp(bounds.position,bounds.end-Vector2(16,16))
		ui.draw_texture(ui._tex(POTION_ICON),icon.round())
		return
	var tick := _potion_tick-POTION_CONTACT_TICK
	ReviewFx.draw_effect(ui,"map-heal",float(tick)/ReviewFx.REVIEW_FPS,tile+Vector2(8,15),false,1.0,bounds,2.0)
	if tick<4:return
	var label := "+%d HP"%_potion_hp
	var width: float=ui._text_width(label)
	var at := tile+Vector2(8.0-width/2.0,-17.0-floorf(float(tick)/4.0))
	at=at.clamp(bounds.position+Vector2.ONE,bounds.end-Vector2(width+1,13)).round()
	var alpha := minf(1.0,float(POTION_END_TICK-_potion_tick)/10.0)
	ui._text(label,at+Vector2(1,1),Color(.06,.12,.10,alpha),false)
	ui._text(label,at,Color(.71,1.0,.79,alpha),false)

func play_potion(actor: Dictionary, recovered: int) -> void:
	var ui = _ui()
	if ui==null or ui.instant_mode:return
	var token := _generation
	_cell=Vector2i(int(actor.position[0]),int(actor.position[1]))
	_potion_hp=recovered
	_potion_tick=0
	ui._focus_battle(_cell,true)
	ReviewFx.play_sound(ui,"heal-charge",.92)
	var previous := Time.get_ticks_usec()
	var elapsed := 0.0
	ui.queue_redraw()
	while _potion_tick<POTION_END_TICK:
		await ui.get_tree().process_frame
		if token!=_generation or _ui()==null:return
		var now := Time.get_ticks_usec()
		elapsed+=float(now-previous)*.000001*ui.effective_animation_speed()
		previous=now
		var tick := floori(elapsed*FPS)
		if _potion_tick<POTION_CONTACT_TICK and tick>=POTION_CONTACT_TICK:
			ReviewFx.play_sound(ui,"heal-resolve",1.12)
		_potion_tick=tick
		ui.queue_redraw()
	_potion_tick=-1
	_potion_hp=0
	ui.queue_redraw()

func draw_caption() -> void:
	if _altar_caption.is_empty(): return
	var ui = _ui()
	if ui == null: return
	var bounds: Rect2 = ui._visible_native_rect()
	var width: float = ui._text_width(_altar_caption) + 40.0
	var panel := Rect2(floorf(bounds.get_center().x - width / 2.0), bounds.end.y - 46, width, 36)
	ui._panel(panel)
	ui._center_text(_altar_caption, panel.grow(-10), Color(.95, .88, .72))

func play_altar_summon(caster: Dictionary, minion: Dictionary, spell_name: String, hp_cost: int) -> void:
	var ui = _ui()
	if ui == null or ui.instant_mode: return
	var token := _generation
	var previous_mode: String = ui.ui_mode
	ui.ui_mode = "whole_capture"
	_cell = Vector2i(int(caster.position[0]), int(caster.position[1]))
	ui._focus_battle(_cell, true)
	_hide(minion)
	_altar_caption = "%s · 消耗%d生命" % [spell_name, hp_cost]
	ReviewFx.play_sound(ui, "summon-charge", .55)
	for frame in range(CAVE_SIGIL_FRAMES):
		if _ui() == null or token != _generation: break
		_altar_frame = frame
		ui.queue_redraw()
		await ui._wait(1.0 / CAVE_SIGIL_FPS)
	if _ui() != null and token == _generation:
		_altar_frame = -1
		await play_program(summon_program(minion), minion, "summon")
		_altar_caption = ""
	if _ui() != null and ui.ui_mode == "whole_capture":
		ui.ui_mode = previous_mode
		ui.queue_redraw()

func play_program(program: int, unit: Dictionary, family := "") -> void:
	var ui = _ui()
	if ui == null: return
	if not source().programs.has(str(program)):
		if not missing_programs.has(program):
			missing_programs.append(program)
			push_warning("Original map effect program missing: %d" % program)
		return
	var token = _generation
	_program = source().programs[str(program)]
	_cell = Vector2i(int(unit.position[0]), int(unit.position[1]))
	ui._focus_battle(_cell, true)
	var hide_body = program != 9 and program != 10
	if hide_body: _hide(unit)
	_active = true
	var sound := family
	if sound.is_empty():
		sound = str({1:"phantom",2:"warp",3:"summon",4:"expel",5:"summon",6:"expel",7:"summon",8:"expel",
			9:"quake",10:"heal",11:"summon"}.get(program,""))
	var reviewed: bool = not sound.is_empty() and not ui.instant_mode and ui.audio.has_method("play_reviewed_sfx")
	if reviewed:
		_review_effect = "map-hit" if program==9 else "map-heal" if program==10 else "map-warp"
		ReviewFx.play_sound(ui,sound+"-charge",.67)
	else:
		ui.audio.play_request(int(_program.sound_request))
	var timeline: Array = _program.cycle_timeline
	# Source35=6 for service10/11, source35=2 for target feedback. The
	# native player starts the shared divide-by-ten timer at its full phase.
	var duration := 20 if program in [9, 10] else 60
	var show_ticks := maxi(duration,42) if reviewed else duration
	for tick in range(show_ticks):
		if _ui() == null or token != _generation: return
		if tick < duration:
			_frame = int(timeline[tick % timeline.size()])
			ticks_played += 1
		_review_time = float(tick)/FPS-.08
		if reviewed and tick == mini(18,duration-1):
			ReviewFx.play_sound(ui,sound+"-resolve")
		ui.queue_redraw()
		await ui._wait(1.0 / FPS)
	if token != _generation or _ui() == null: return
	if not reviewed:
		ui.audio.play_request(int(_program.end_sound_request))
	_active = false
	_program = {}
	_review_effect = ""
	if hide_body: _restore(str(unit.id))
	ui.queue_redraw()

func flash(kind: String) -> void:
	var ui = _ui()
	if ui == null: return
	var token = _generation
	if kind == "quake":
		var quake = source().routing.quake
		ui.audio.play_request(int(quake.music_request))
		var phase = int(ui.game.frame_counter) & 3
		var frames: Array = quake.timeline_by_initial_frame_counter_mod4[str(phase)]
		for offset in frames:
			if _ui() == null or token != _generation: return
			ui.map_offset = Vector2(float(offset[0]), float(offset[1]))
			ticks_played += 1
			ui.queue_redraw()
			await ui._wait(1.0 / FPS)
		if _ui() != null and token == _generation:
			ui.map_offset = Vector2.ZERO
			ui.queue_redraw()
		return
	var name = "expel_flash" if kind == "expel" else "invoke_flash"
	var info = source().routing[name]
	_saved_modulate = ui.self_modulate
	_emphasis_active = true
	for tick in range(int(info.ticks)):
		if _ui() == null or token != _generation: return
		var enabled = ((int(info.ticks) - tick) & 1) == 0
		emphasis_register = int(info.even_remaining_ticks_ppumask_or) if enabled else 0
		# PPUMASK emphasizes one channel by attenuating the other channels.
		# NES analog color response is approximate with the fixed RGB palette;
		# preserve original bit/tick pattern instead of adding white flashes.
		var emphasis = Color(1.0, 0.75, 0.75) if kind == "expel" else Color(0.75, 0.75, 1.0)
		ui.self_modulate = _saved_modulate * emphasis if enabled else _saved_modulate
		ticks_played += 1
		ui.queue_redraw()
		await ui._wait(1.0 / FPS)
	if _ui() == null or token != _generation: return
	ui.self_modulate = _saved_modulate
	_emphasis_active = false
	emphasis_register = 0
	ui.queue_redraw()

func teleport(unit: Dictionary, landing: Vector2i) -> void:
	var ui = _ui()
	if ui == null: return
	var token = _generation
	_hide(unit)
	await play_program(2, unit, "warp")
	if _ui() == null or token != _generation: return
	# play_program restores its owner alpha; keep actor hidden at the new
	# coordinate until the original appearance OAM finishes.
	_hide(unit)
	unit.position = [landing.x, landing.y]
	ui._focus_battle(landing, true)
	await play_program(1, unit, "warp")
	if _ui() == null or token != _generation: return
	_restore(str(unit.id))
	ui.queue_redraw()
