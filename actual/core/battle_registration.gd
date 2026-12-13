extends RefCounted
## Body registration in logical pixels. Keep cached animation programs immutable.
## Each row covers [first tick, last tick, delta x, delta y], inclusive, zero-based.
const DATA := "res://data/battle_registration_20261212.json"
static var _tracks: Dictionary = {}

static func offset(program: String, tick: int) -> Vector2:
	if _tracks.is_empty():
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		for key in table.offsets:
			var rows: Array = table.offsets[key]
			var track := PackedVector2Array()
			track.resize(int(rows.back()[1]) + 1)
			for row in rows:
				var delta := Vector2(row[2], row[3])
				for index in range(int(row[0]), int(row[1]) + 1):
					track[index] = delta
			_tracks[key] = track
	if not _tracks.has(program):
		return Vector2.ZERO
	var track: PackedVector2Array = _tracks[program]
	return track[tick] if tick >= 0 and tick < track.size() else Vector2.ZERO
