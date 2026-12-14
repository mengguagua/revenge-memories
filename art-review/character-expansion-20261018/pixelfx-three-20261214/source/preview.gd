# Injected only in the isolated capture process, after setup and before playback.
func install_preview(job: Dictionary, chosen: Dictionary, event: Dictionary) -> void:
	var renderer = ui.battle_animation
	var recipe: Dictionary = renderer.ReviewFx.battle_plan(str(chosen.key),event)
	print(job.title, " ", recipe.get("case","?"), " ", renderer.origin(ui.game.find_unit(event.attacker),ui.combat),
		" -> ",renderer.origin(ui.game.find_unit(event.defender),ui.combat)," tick ",chosen.variant.contact_tick)
	if str(recipe.get("case","")) != str(job.id):
		errors.append("Unmatched animation: "+str(job.id))
		return
	var path := OS.get_environment("TRIAL_DIR")
	if path.is_empty():
		return
	var assets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("manifest.json")))
	var table: Dictionary = renderer.ReviewFx.data()
	var layers: Array = assets.plans[str(job.id)]
	for layer in layers:
		var graphic: Dictionary = assets.effects[layer.effect]
		for filename in graphic.paths:
			var img := Image.load_from_file(path.path_join(filename))
			if img == null or img.is_empty():
				errors.append("Missing atlas "+filename)
				return
			ui.textures[filename] = ImageTexture.create_from_image(img)
			ui.texture_last_used[filename] = ui.texture_cache_clock
		table.effects[layer.effect] = graphic
	# Keep the live actor, recoil, reaction, timebase and hit handling.
	recipe.layers = layers
	recipe.density = 1.0
	recipe.replace = [recipe.first, recipe.end]
	var sound_dir := OS.get_environment("TRIAL_SFX")
	if not sound_dir.is_empty():
		install_sounds(job, sound_dir, table, recipe)

# These three fixtures use the campaign SFX voices only for HP ticks. Keep
# their original sample and trigger count, but lower them on the trial bus.
var trial_audio_bus := -1
func install_sounds(job: Dictionary, folder: String, table: Dictionary, recipe: Dictionary) -> void:
	if trial_audio_bus < 0:
		trial_audio_bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(trial_audio_bus,"TrialHp")
		AudioServer.set_bus_send(trial_audio_bus,"BattleReviewCapture")
		AudioServer.set_bus_volume_db(trial_audio_bus,-10.0)
		for player in ui.audio._sfx_players:
			player.bus = "TrialHp"
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("cues.json")))
	var name_for_id := {"4e7caa4960c9":"wind","aac78e3c35ec":"stone","8dfde75f5769":"sun"}
	var entries: Array = index[name_for_id[str(job.id)]]
	for entry in entries:
		var key := str(entry.key)
		var sample := AudioStreamWAV.load_from_file(folder.path_join(key+".wav"))
		var temp_path := out.path_join(key+".res")
		if sample == null or ResourceSaver.save(sample,temp_path) != OK:
			errors.append("Cannot prepare "+key)
			return
		table.audio[key] = temp_path
	recipe.audio = entries
