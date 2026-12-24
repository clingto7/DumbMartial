extends GdUnitTestSuite


func _finish_beat(game: Node) -> void:
	if game.phase == "DiceRoll":
		game.hud.hide_dice_roll()
		game._begin_choreography()
	for _tick in 120:
		if game.phase != "Choreography":
			break
		await get_tree().physics_frame
	assert_str(game.phase).is_not_equal("Choreography")


func test_freeze_frame_has_no_timeout_and_mouse_orbits_without_committing() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame
	assert_str(game.phase).is_equal("DecisionWindow")

	var start_yaw: float = game.arena._target_yaw
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(720, 340)
	motion.relative = Vector2(100, -30)
	game.get_viewport().push_input(motion, true)
	assert_float(game.arena._target_yaw).is_not_equal(start_yaw)
	assert_str(game.phase).is_equal("DecisionWindow")

	await runner.simulate_key_pressed(KEY_4)
	# Basic sidestep launches instantly into Choreography without pre-move DiceRoll stall!
	assert_str(game.phase).is_equal("Choreography")
	assert_str(game.beat.units[0].move).is_equal("Left")
	await _finish_beat(game)


func test_two_complete_fights_with_upgrade_and_reset() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)

	game.beat.units[1].hp = 1
	game.beat.units[0].force = 15
	await runner.simulate_key_pressed(KEY_1)
	await _finish_beat(game)
	assert_str(game.phase).is_equal("Upgrade")
	await runner.simulate_key_pressed(KEY_1)
	assert_int(game.run.fight).is_equal(2)

	game.beat.units[1].hp = 1
	game.beat.units[0].force = 15
	await runner.simulate_key_pressed(KEY_1)
	await _finish_beat(game)
	assert_str(game.phase).is_equal("Victory")

	await runner.simulate_key_pressed(KEY_R)
	assert_int(game.run.fight).is_equal(1)
	assert_int(game.number).is_equal(1)
	assert_int(game.beat.units[0].hp).is_equal(6)


func test_defeat_blocks_moves_until_restart() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	game.beat.units[0].hp = 1
	game.beat.units[0].agility = 0
	game.beat.units[0].insight = 0
	game.beat.units[1].force = 15
	await runner.simulate_key_pressed(KEY_6)
	await _finish_beat(game)
	assert_str(game.phase).is_equal("Defeat")
	await runner.simulate_key_pressed(KEY_2)
	assert_str(game.phase).is_equal("Defeat")
	await runner.simulate_key_pressed(KEY_R)
	assert_str(game.phase).is_equal("DecisionWindow")
	assert_int(game.beat.units[0].hp).is_equal(6)
