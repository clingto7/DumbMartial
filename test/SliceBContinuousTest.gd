extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_continuous_timeline_preserves_enemy_hitstun_and_frame_advantage() -> void:
	var b := Beat.new(12)
	b.units[0].force = 12
	b.units[1].hp = 6
	b.reset_continuous_state()

	# First segment: Jab hits at 18F, player reaches Hit-Cancel at 26F while enemy is still in HITSTUN!
	var seg1 := b.simulate_segment(Beat.JAB, Beat.SWEEP)
	assert_bool(seg1.contacts.size() >= 1).is_true()
	assert_str(str(seg1.enemy_state)).is_equal("HITSTUN")
	assert_int(int(seg1.enemy_hitstun)).is_greater(0)
	assert_int(int(seg1.frame_adv)).is_greater(0)
	assert_int(int(b.units[0].combo_count)).is_equal(1)

	# Second segment: enemy stays stunned on entry and gets cleanly comboed!
	var seg2 := b.simulate_segment(Beat.ELBOW, Beat.SWEEP)
	assert_bool(seg2.contacts.size() >= 1).is_true()
	assert_int(int(b.units[0].combo_count)).is_greater_equal(2)


func test_animated_ghost_and_instant_basic_moves() -> void:
	var b := Beat.new(77)
	b.reset_continuous_state()
	var rng_before := b.rng.state
	var preview := b.simulate_ghost_preview(Beat.JAB, Beat.SWEEP, 36)
	assert_int(b.rng.state).is_equal(rng_before)
	assert_bool(preview.frames.size() >= 10).is_true()
	assert_bool(bool(preview.p_hits)).is_true()
	assert_str(str(preview.label)).contains("@")

	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame

	assert_bool(not game._ghost_preview.is_empty()).is_true()
	assert_bool(game.ghosts[0].visible).is_true()

	# Basic Jab launches directly into Choreography (no pre-move DiceRoll), and stamps Hitstop 2d6 on contact
	game.beat.units[0].force = 15
	game.beat.units[1].hp = 6
	await runner.simulate_key_pressed(KEY_1)
	assert_str(game.phase).is_equal("Choreography")
	var saw_clash_dice := false
	for _t in 60:
		await get_tree().physics_frame
		if game.hud._clash_dice_root.visible:
			saw_clash_dice = true
			break
	assert_bool(saw_clash_dice).is_true()
