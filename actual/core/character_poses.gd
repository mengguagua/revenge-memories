extends RefCounted
## Display-only cell substitutions. An inclusive span is
## [first_tick, last_tick, cell, optional_relative_flip, dx, dy].
## The program still owns movement, timing, events and the contact tick.
const DATA = "res://data/character_poses_20261213.json"
static var _table: Dictionary = {}

static func data() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _table

static func texture_path(base: String) -> String:
	var target: String = data().replacements.get(base, "")
	return target if not target.is_empty() and ResourceLoader.exists(target) else base

static func span(program: String, tick: int) -> Array:
	for row in data().tracks.get(program, []):
		if tick < row[0]: break
		if tick <= row[1]: return row
	return []
