extends "res://core/main.gd"
## Offline fixed-clock capture adapter; all spell rules and effects stay native.
var website_recorder
func _wait(seconds:float)->void:
	if website_recorder!=null and website_recorder.recording:
		await website_recorder.record_wait(seconds)
