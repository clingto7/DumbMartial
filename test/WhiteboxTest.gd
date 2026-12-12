extends GdUnitTestSuite

func test_timeout_then_restart_and_evade() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	# Finish initial scene layout before measuring the restart input.
	await get_tree().process_frame
	await get_tree().process_frame
	var start := Time.get_ticks_msec()
	await runner.simulate_key_pressed(KEY_R)
	assert_float(Engine.time_scale).is_equal_approx(.08,.001)
	while game.phase == "DecisionWindow" and Time.get_ticks_msec() - start < 2400:
		await get_tree().physics_frame
	assert_int(Time.get_ticks_msec() - start).is_between(1700,2200)
	assert_str(game.beat.units[0].move).is_equal("Hasty Guard")
	assert_float(Engine.time_scale).is_equal(1.0)
	for tick in 32:
		await get_tree().physics_frame
	assert_str(game.hud.log_label.text).contains("Hasty Guard")
	await runner.simulate_key_pressed(KEY_R)
	await runner.simulate_key_pressed(KEY_4)
	await finish_execution(game)
	assert_float(game.beat.units[0].pos.y).is_less(0)
	assert_int(game.beat.units[0].hp).is_equal(100)
	assert_str(game.hud.log_label.text).contains("Depth Sidestep")
	assert_str(game.hud.log_label.text).contains("No Check")

func finish_execution(game: Node) -> void:
	for tick in 75:
		if game.phase != "Execution":
			break
		await get_tree().physics_frame
	assert_str(game.phase).is_not_equal("Execution")

func test_simultaneous_guard_break_and_parry() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 2
	await runner.simulate_key_pressed(KEY_R)
	await runner.simulate_key_pressed(KEY_1)
	await finish_execution(game)
	assert_str(game.hud.log_label.text).contains("Guard Break")
	assert_str(game.hud.log_label.text).contains("Parried Off-Balance")
	assert_int(game.beat.units[1].hp).is_equal(64)
	assert_str(game.beat.units[1].posture).is_equal("Off-Balance")

func test_two_complete_fights_with_upgrade_and_reset() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	for fight in [1,2]:
		assert_int(game.run.fight).is_equal(fight)
		assert_int(game.beat.units[0].hp).is_equal(100)
		for n in (6 if fight == 1 else 4):
			assert_str(game.phase).is_equal("DecisionWindow")
			await runner.simulate_key_pressed(KEY_2)
			await finish_execution(game)
		assert_int(game.beat.units[1].hp).is_zero()
		if fight == 1:
			assert_str(game.phase).is_equal("Upgrade")
			await runner.simulate_key_pressed(KEY_3)
			assert_str(game.run.upgrade).is_equal("+4 Low Sweep")
	assert_str(game.phase).is_equal("Victory")
	assert_str(game.hud.log_label.text).contains("+4 Low Sweep")
	await runner.simulate_key_pressed(KEY_1)
	assert_str(game.phase).is_equal("Victory")
	await runner.simulate_key_pressed(KEY_R)
	assert_int(game.run.fight).is_equal(1)
	assert_int(game.number).is_equal(1)
	assert_str(game.run.upgrade).is_empty()
	assert_int(game.beat.units[0].hp).is_equal(100)

func test_click_sidestep_during_decision_window() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame
	# Inject viewport-local coordinates so display scaling cannot move the click.
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(725,660)
	game.get_viewport().push_input(motion,true)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = motion.position
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		game.get_viewport().push_input(click,true)
	assert_str(game.phase).is_equal("Execution")
	assert_str(game.beat.units[0].move).is_equal("Left")

func test_defeat_blocks_moves_until_restart() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.beat.units[0].hp = 1
	game.beat.units[1].force = 20
	await runner.simulate_key_pressed(KEY_3)
	await finish_execution(game)
	assert_str(game.phase).is_equal("Defeat")
	await runner.simulate_key_pressed(KEY_2)
	assert_str(game.phase).is_equal("Defeat")
	await runner.simulate_key_pressed(KEY_R)
	assert_str(game.phase).is_equal("DecisionWindow")
	assert_int(game.beat.units[0].hp).is_equal(100)
