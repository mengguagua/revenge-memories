extends "capture.gd"
func run():
	profile="mobile";await setup();state(false)
	var enemy=ui.game.find_unit("F23_e9");var player=ui.game.find_unit("lisa")
	for d in ui.game.DIRECTIONS:
		var p=State.pos(enemy)+d
		if ui.game.in_bounds(p) and ui.game.unit_at(p).is_empty() and ui.game.movement_cost(player,p)<255:
			player.position=[p.x,p.y];break
	ui.game.phase="enemy";ui.instant_mode=false;ui.animation_speed=.5
	ui.call_deferred("_play_combat",str(enemy.id),str(player.id))
	var deadline=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if ui.view=="combat" and ui.battle_animation.active_variant.contains("professions-class-17-enemy-battle") and ui.battle_animation.active_tick>=8:
			await snap("mobile-bonewalker-combat")
			var report={"frames":jobs,"errors":errors,"guarded_background":true,"battle_body":ui.battle_animation.sprite(enemy).path,"runtime_variant":ui.battle_animation.active_variant,"source_tick":ui.battle_animation.active_tick,"scope":"Actual F23 skeleton starts ordinary adjacent combat against Lisa in an isolated review state. Only actor placement is controlled; stats and body art use current runtime."}
			var f=FileAccess.open(DEST+"combat-visual.json",FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close();print("BONEWALKER_COMBAT ",JSON.stringify(report));quit(0 if errors.is_empty() else 1);return
	push_error("Skeleton attack never entered its actual reviewed battle animation");quit(1)
