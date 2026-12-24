extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_hit_cancel_window_and_stale_move_pushback_scaling() -> void:
	var b := Beat.new(12)
	b.units[0].force = 12
	b.units[1].hp = 6
	var r1 := b.simulate_beat(Beat.JAB, Beat.STEP)
	assert_bool(b.hit_cancel_ready).is_true()
	assert_float(float(r1.contacts[0].get("stale_push", 1.0))).is_equal_approx(1.0, 0.001)

	# Repeating Straight Jab inside same combo scales pushback by 1.25x.
	var r2 := b.simulate_beat(Beat.JAB, Beat.STEP)
	assert_float(float(r2.contacts[0].get("stale_push", 1.0))).is_equal_approx(1.25, 0.001)


func test_speed_lines_and_replay_speed_step_controls() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	assert_object(game.hud.speed_lines).is_not_null()
	game.hud.pulse_speed_lines(1.0)
	game.hud.step_fx(0.032)
	assert_bool(game.hud.speed_lines.visible).is_true()

	# Force a quick replay test
	game.beat.units[1].hp = 1
	game.beat.units[0].force = 15
	await runner.simulate_key_pressed(KEY_1)
	game.hud.hide_dice_roll()
	game._begin_choreography()
	for _t in 120:
		if game.phase == "Upgrade":
			break
		await get_tree().physics_frame
	assert_str(game.phase).is_equal("Upgrade")

	await runner.simulate_key_pressed(KEY_SPACE)
	assert_str(game.phase).is_equal("Replay")
	await runner.simulate_key_pressed(KEY_1)
	assert_float(game.replay.speed_mult).is_equal_approx(0.25, 0.001)
	await runner.simulate_key_pressed(KEY_2)
	assert_float(game.replay.speed_mult).is_equal_approx(0.5, 0.001)
	await runner.simulate_key_pressed(KEY_3)
	assert_float(game.replay.speed_mult).is_equal_approx(1.0, 0.001)
	await runner.simulate_key_pressed(KEY_P)
	assert_bool(game.replay.paused).is_true()
