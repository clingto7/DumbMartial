extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_live_beat_matches_single_truth_simulation() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 31
	await runner.simulate_key_pressed(KEY_R)
	assert_str(game.phase).is_equal("DecisionWindow")

	var expected := Beat.new(31)
	expected.units[0].hp = 6
	expected.units[0].max_hp = 6
	expected.units[1].hp = 3
	expected.units[1].max_hp = 3
	expected.units[1].force = 2
	expected.units[1].agility = 2
	var exp_res := expected.simulate_beat(Beat.JAB, game.intent)

	await runner.simulate_key_pressed(KEY_1)
	assert_str(game.phase).is_equal("DiceRoll")
	assert_array(game.pending_sim.contacts).is_equal(exp_res.contacts)
	# Fast-forward animated dice into choreography
	game.hud.hide_dice_roll()
	game._begin_choreography()
	assert_str(game.phase).is_equal("Choreography")
	for _tick in 120:
		if game.phase != "Choreography":
			break
		await get_tree().physics_frame

	for i in 2:
		assert_int(game.beat.units[i].hp).is_equal(expected.units[i].hp)
	assert_str(game.hud.log_label.text).is_not_empty()
