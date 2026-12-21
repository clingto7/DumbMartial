extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_wide_hook_catches_depth_sidestep() -> void:
	var beat := Beat.new(42)
	var hits := beat.simulate("Left", Beat.HOOK)
	assert_array(hits).has_size(1)
	assert_int(hits[0].attacker).is_equal(1)
	assert_str(hits[0].move).is_equal(Beat.HOOK)


func test_low_slide_ducks_high_strikes_in_simulation_and_live_scene() -> void:
	for high_move in [Beat.JAB, Beat.CROSS]:
		var beat := Beat.new(25)
		var hits := beat.simulate(Beat.SLIDE, high_move)
		# Only Low Slide's low strike hits; high strike ducks overhead cleanly.
		assert_array(hits).has_size(1)
		assert_int(hits[0].attacker).is_equal(0)
		assert_str(hits[0].move).is_equal(Beat.SLIDE)

	# Live SceneRunner Area3D physics parity: Heavy Cross passes over Low Slide Hurtbox.
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 25
	await runner.simulate_key_pressed(KEY_R)
	game.run.hand[0] = Beat.SLIDE
	game.intent = Beat.CROSS
	await runner.simulate_key_pressed(KEY_1)
	for tick in 36:
		await get_tree().physics_frame
	assert_int(game.beat.units[0].hp).is_equal(100)
	assert_array(game.beat.contacts).has_size(1)
	assert_str(game.beat.contacts[0].move).is_equal(Beat.SLIDE)


func test_shoulder_rush_closes_gap_from_range() -> void:
	var beat := Beat.new(12)
	beat.units[0].pos = Vector2(-1.45, 0.0)
	beat.units[1].pos = Vector2(1.45, 0.0)
	assert_array(beat.simulate(Beat.JAB, Beat.GUARD)).is_empty()

	var rush := Beat.new(12)
	rush.units[0].pos = Vector2(-1.45, 0.0)
	rush.units[1].pos = Vector2(1.45, 0.0)
	var hits := rush.simulate(Beat.RUSH, Beat.GUARD)
	assert_array(hits).has_size(1)
	assert_str(hits[0].move).is_equal(Beat.RUSH)


func test_evasive_roll_evades_and_cleanses_off_balance() -> void:
	var beat := Beat.new(19)
	beat.units[0].posture = "Off-Balance"
	var rng_before := beat.rng.state
	var hits := beat.simulate(Beat.ROLL, Beat.HOOK)
	assert_array(hits).is_empty()
	assert_int(beat.rng.state).is_equal(rng_before)
	assert_str(beat.units[0].posture).is_equal("Stable")


func test_expanded_skeletal_clips_and_ko_drive_bones() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame
	var f: Node3D = game.fighters[0]
	var sk: Skeleton3D = f.skeleton
	var hand_r := sk.find_bone("hand_r")
	var pelvis := sk.find_bone("pelvis")

	f.pose(Beat.CROSS, "Stable", 0.72, "")
	var cross_wind := sk.get_bone_global_pose(hand_r).origin
	f.pose(Beat.CROSS, "Stable", 22.0, "")
	var cross_peak := sk.get_bone_global_pose(hand_r).origin
	assert_float(cross_peak.distance_to(cross_wind)).is_greater(0.25)

	f.pose(Beat.SLIDE, "Stable", 24.0, "")
	var slide_pelvis := sk.get_bone_global_pose(pelvis).origin
	f.pose("", "Stable", 0.5, "")
	var idle_pelvis := sk.get_bone_global_pose(pelvis).origin
	assert_float(slide_pelvis.y).is_less(idle_pelvis.y - 0.1)

	assert_bool(f.anim_player.has_animation("Death01")).is_true()
	f.pose(Beat.JAB, "Off-Balance", 18.0, "KO")
	var ko_start := sk.get_bone_global_pose(pelvis).origin
	f.pose(Beat.JAB, "Off-Balance", 42.0, "KO")
	var ko_end := sk.get_bone_global_pose(pelvis).origin
	assert_float(ko_end.distance_to(ko_start)).is_greater(0.25)
