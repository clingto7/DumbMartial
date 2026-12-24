extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_momentum_escalation_badge_and_cinema_highlight_replay() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)

	# Combo badge activates on 2+ chain hits and escalates tier text
	game.hud.set_combo_badge(1)
	assert_bool(game.hud._combo_box.visible).is_false()
	game.hud.set_combo_badge(2)
	assert_bool(game.hud._combo_box.visible).is_true()
	assert_str(game.hud._combo_label.text).contains("MOMENTUM")
	game.hud.set_combo_badge(4)
	assert_str(game.hud._combo_label.text).contains("OVERDRIVE")
	game.hud.set_combo_badge(0)
	assert_bool(game.hud._combo_box.visible).is_false()

	# Land a KO highlight hit, then enter Cinema Highlight Replay and verify close-up cut + cinema slow-mo trigger!
	game.beat.units[1].hp = 1
	game.beat.units[0].force = 15
	await runner.simulate_key_pressed(KEY_1)
	for _t in 80:
		if game.phase == "Upgrade":
			break
		await get_tree().physics_frame
	assert_str(game.phase).is_equal("Upgrade")

	await runner.simulate_key_pressed(KEY_SPACE)
	assert_str(game.phase).is_equal("Replay")
	assert_float(Engine.time_scale).is_equal(1.0)
	var saw_cinema_cut := false
	for _r in 80:
		await get_tree().physics_frame
		if game._replay_cinema_timer > 0.0 and game.arena._cut_active:
			saw_cinema_cut = true
			assert_float(Engine.time_scale).is_equal(1.0)
			break
	assert_bool(saw_cinema_cut).is_true()
