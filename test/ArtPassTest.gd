extends GdUnitTestSuite


func test_art_pass_defaults_stages_pooled_vfx_and_toon_materials() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame

	assert_bool(game.pixel_stage.enabled).is_true()
	assert_object(game.arena.stage).is_not_null()

	var bg0 := Color.BLACK
	var bg3 := Color.BLACK
	for s in 5:
		var theme: Dictionary = game.arena.apply_stage(s)
		assert_bool(theme.has("name")).is_true()
		if s == 0:
			bg0 = game.arena.world_env.environment.background_color
		elif s == 3:
			bg3 = game.arena.world_env.environment.background_color
	assert_that(bg0).is_not_equal(bg3)

	var before_children: int = game.vfx.get_child_count()
	for i in 40:
		game.vfx.burst(Vector3(0.0, 1.0, 0.0), Vector3.RIGHT, "Guard Break" if i % 2 == 0 else "Clean Hit")
	for i in 5:
		game.vfx.shockwave(Vector3(0.0, 0.02, 0.0), Color("ffd36b"))
	for i in 20:
		game.vfx.dust(Vector3(0.0, 0.0, 0.0), 3)
	for _step in 10:
		game.vfx.step(0.016)
	assert_int(game.vfx.get_child_count()).is_equal(before_children)

	assert_int(game.fighters[0]._body_mat.diffuse_mode).is_equal(BaseMaterial3D.DIFFUSE_TOON)
