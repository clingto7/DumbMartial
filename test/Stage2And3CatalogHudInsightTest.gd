extends GdUnitTestSuite

const CapsuleSolver = preload("res://capsule_solver.gd")
const MoveCatalog = preload("res://move_catalog.gd")


func test_full_55_plus_move_catalog_has_baked_3d_capsules_and_rig_clips() -> void:
	assert_int(MoveCatalog.total_move_count()).is_greater_equal(55)
	assert_int(MoveCatalog.base_moves().size()).is_greater_equal(24)
	assert_int(MoveCatalog.style_moves().size()).is_greater_equal(24)

	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame
	var anim_player: AnimationPlayer = game.fighters[0].anim_player
	for move_name in MoveCatalog.CATALOG.keys():
		var m: Dictionary = MoveCatalog.CATALOG[move_name]
		var clip: String = str(m.get("clip", ""))
		assert_bool(CapsuleSolver.has_clip(clip)).is_true()
		assert_bool(anim_player.has_animation(clip)).is_true()


func test_5_category_tactical_hud_selected_pop_and_option_a_insight_tab_toggle() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame

	# Initial tab 0 = CORE (6 quick moves), selected card 0 pops upward to y=602
	assert_int(game.category_idx).is_equal(0)
	assert_float(game.hud._move_bgs[0].position.y).is_equal_approx(602.0, 0.5)
	assert_float(game.hud._move_bgs[1].position.y).is_equal_approx(616.0, 0.5)

	# Press E to enter PUNCH category (9 BASE moves -> 2 pages!)
	await runner.simulate_key_pressed(KEY_E)
	assert_int(game.category_idx).is_equal(1)
	assert_int(game.active_moves.size()).is_greater_equal(8)
	assert_str(game.hud._cat_page_label.text).contains("PAGE 1/")

	# Press E twice more -> SLIP category (5 BASE evasion moves)
	await runner.simulate_key_pressed(KEY_E)
	await runner.simulate_key_pressed(KEY_E)
	assert_int(game.category_idx).is_equal(3)
	assert_bool("Slip Left" in game.active_moves).is_true()

	# Option A Insight: high insight locks intent; uncertain neutral spawns 3 candidates and TAB cycles assumed enemy!
	game.beat.units[0].insight = 5
	game.beat.units[1].insight = 2
	game.opening()
	assert_bool(game.insight_locked).is_true()
	assert_str(game.hud._telegraph_label.text).contains("LOCKED")

	# Force uncertain neutral state with 3 candidates and verify TAB cycles assumption cleanly
	game.insight_locked = false
	game.insight_candidates = game.run.telegraph_candidates(1, game.intent)
	game.assumed_enemy_idx = 0
	assert_int(game.insight_candidates.size()).is_equal(3)
	await runner.simulate_key_pressed(KEY_TAB)
	assert_int(game.assumed_enemy_idx).is_equal(1)
	assert_str(game.hud._telegraph_label.text).contains("ASSUME")

	# Grounded auto-gating locks active_moves to the 5 legal ground recovery moves
	game.beat.units[0].support = "GROUNDED_BACK"
	game.opening()
	assert_int(game.active_moves.size()).is_equal(5)
	assert_bool("Kip-Up" in game.active_moves).is_true()
	assert_str(game.hud._cat_page_label.text).contains("GROUNDED")
