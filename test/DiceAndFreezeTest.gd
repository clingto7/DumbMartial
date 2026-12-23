extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_2d6_probability_and_critical_fumble_tiers() -> void:
	assert_int(Beat.pass_chance_pct(6, 0)).is_equal(72)
	assert_int(Beat.pass_chance_pct(12, 0)).is_equal(3)
	assert_int(Beat.pass_chance_pct(8, 3)).is_equal(83)

	var seen := {}
	for s in 300:
		var b := Beat.new(s)
		b.units[0].force = 2
		var ex: Dictionary = b.simulate_beat(Beat.CROSS, Beat.STEP).player_exec
		seen[ex.tier] = true
		if seen.size() == 4:
			break
	assert_bool(seen.has("PASS")).is_true()
	assert_bool(seen.has("PARTIAL")).is_true()
	assert_bool(seen.has("FUMBLE")).is_true()


func test_live_dice_roll_animation_and_freeze_frame_preview() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame

	assert_str(game.phase).is_equal("DecisionWindow")
	assert_bool(game.hud._odds_panel.visible).is_true()
	assert_bool(game.arena.ghost_root.visible).is_true()

	# Cycle previewed move via Right key before committing
	var prev_sel: int = game.selected_move
	await runner.simulate_key_pressed(KEY_RIGHT)
	assert_int(game.selected_move).is_equal((prev_sel + 1) % game.run.hand.size())

	# Commit enters visible animated DiceRoll phase
	await runner.simulate_key_pressed(KEY_ENTER)
	assert_str(game.phase).is_equal("DiceRoll")
	assert_bool(game.hud.is_dice_rolling()).is_true()
	assert_bool(game.hud._dice_root.visible).is_true()

	# Advance past dice animation -> enters result-bound Choreography
	game.hud.step_fx(0.6)
	assert_str(game.hud._dice_verdict.text).is_not_empty()
	game.hud.step_fx(0.6)
	assert_bool(game.hud.is_dice_rolling()).is_false()
	await get_tree().process_frame
	assert_str(game.phase).is_equal("Choreography")
