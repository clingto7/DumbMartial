extends GdUnitTestSuite

func test_live_contact_matches_simulation() -> void:
	var runner := scene_runner("res://main.tscn")
	for key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]:
		var game := runner.scene()
		game.run_seed = 31
		await runner.simulate_key_pressed(KEY_R)
		var expected := preload("res://beat.gd").new(31)
		expected.simulate(expected.MOVES[key - KEY_1], expected.JAB)
		await runner.simulate_key_pressed(key)
		for tick in 42:
			await get_tree().physics_frame
		assert_array(game.beat.contacts).is_equal(expected.contacts)
		for i in 2:
			assert_int(game.beat.units[i].hp).is_equal(expected.units[i].hp)
		assert_str(game.hud.log_label.text).contains("No contact" if expected.contacts.is_empty() else "vs")

func test_jab_log_distinguishes_pending_sweep_from_ko() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	for lethal in [false,true]:
		await runner.simulate_key_pressed(KEY_R)
		game.beat.units[1].force = 20
		if lethal:
			game.beat.units[0].hp = 1
		await runner.simulate_key_pressed(KEY_2)
		for tick in 24:
			if game.beat.contacts.size() == 1:
				break
			await get_tree().physics_frame
		assert_str(game.hud.log_label.text).contains(
			"Low Sweep cancelled by KO" if lethal else "Low Sweep pending")
		for tick in 18:
			await get_tree().physics_frame
		assert_int(game.beat.contacts.size()).is_equal(1 if lethal else 2)
		assert_str(game.hud.log_label.text).not_contains("pending")
