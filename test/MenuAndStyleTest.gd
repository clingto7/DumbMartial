extends GdUnitTestSuite


func test_title_screen_pause_menu_and_stylized_archetypes() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame

	# Boots cleanly onto Title Screen instead of jumping straight into combat.
	assert_str(game.phase).is_equal("Title")
	assert_bool(game.hud._title_root.visible).is_true()
	assert_bool(game.hud._combat_root.visible).is_false()

	# Navigate Title menu with keyboard down/up and start via Enter.
	await runner.simulate_key_pressed(KEY_DOWN)
	assert_int(game.title_cursor).is_equal(1)
	await runner.simulate_key_pressed(KEY_UP)
	assert_int(game.title_cursor).is_equal(0)
	await runner.simulate_key_pressed(KEY_ENTER)

	assert_str(game.phase).is_equal("DecisionWindow")
	assert_bool(game.hud._title_root.visible).is_false()
	assert_bool(game.hud._combat_root.visible).is_true()

	# ESC pauses combat and freezes decision timer; ESC again resumes.
	await runner.simulate_key_pressed(KEY_ESCAPE)
	assert_str(game.phase).is_equal("Paused")
	assert_bool(game.hud._pause_root.visible).is_true()
	var frozen_ms: int = game.paused_remaining_ms
	await get_tree().process_frame
	assert_int(game.paused_remaining_ms).is_equal(frozen_ms)
	await runner.simulate_key_pressed(KEY_ESCAPE)
	assert_str(game.phase).is_equal("DecisionWindow")
	assert_bool(game.hud._pause_root.visible).is_false()

	# Stylized humanoid archetype props toggle cleanly across all profiles.
	var f0 = game.fighters[0]
	assert_bool(f0._style_nodes["player"].size() > 0).is_true()
	assert_bool((f0._style_nodes["player"][0] as MeshInstance3D).visible).is_true()
	for s_idx in game.run.PROFILES.size():
		var prof: Dictionary = game.run.PROFILES[s_idx]
		var st: String = str(prof.visual.style)
		game.fighters[1].apply_profile(prof.visual)
		assert_bool(game.fighters[1]._style_nodes[st].size() > 0).is_true()
		assert_bool((game.fighters[1]._style_nodes[st][0] as MeshInstance3D).visible).is_true()
