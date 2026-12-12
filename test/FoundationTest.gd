extends GdUnitTestSuite

func test_restart_restores_fighters() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	var start: Transform3D = game.fighters[0].transform
	game.fighters[0].position += Vector3.FORWARD
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame
	assert_that(game.fighters[0].transform).is_equal(start)
	assert_bool(game.fighters[0].position.x < game.fighters[1].position.x).is_true()
