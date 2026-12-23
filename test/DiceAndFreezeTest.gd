extends GdUnitTestSuite

const Beat = preload("res://beat.gd")


func test_2d6_probability_and_critical_fumble_tiers() -> void:
	assert_int(Beat.pass_chance_pct(6, 0)).is_equal(72)
	assert_int(Beat.pass_chance_pct(12, 0)).is_equal(3)
	assert_int(Beat.pass_chance_pct(8, 3)).is_equal(83)

	var seen := {}
	for s in 300:
		var b := Beat.new(s)
		b.units[0].force = 2
		var ex: Dictionary = b.simulate_beat(Beat.CROSS, Beat.STEP).player_exec
		seen[ex.tier] = true
		if seen.size() == 4:
			break
	assert_bool(seen.has("PASS")).is_true()
	assert_bool(seen.has("PARTIAL")).is_true()
	assert_bool(seen.has("FUMBLE")).is_true()


func test_live_dice_roll_animation_and_freeze_frame_preview() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame

	assert_str(game.phase).is_equal("DecisionWindow")
	assert_bool(game.hud._odds_panel.visible).is_true()
	assert_bool(game.hud._matchup_panel.visible).is_true()
	assert_bool(game.ghosts[0].visible).is_true()
	assert_bool(game.ghosts[1].visible).is_true()

	# Cycle previewed move via Right key before committing
	var prev_sel: int = game.selected_move
	await runner.simulate_key_pressed(KEY_RIGHT)
	assert_int(game.selected_move).is_equal((prev_sel + 1) % game.run.hand.size())

	# Commit enters visible animated DiceRoll phase
	await runner.simulate_key_pressed(KEY_ENTER)
	assert_str(game.phase).is_equal("DiceRoll")
	assert_bool(game.hud.is_dice_rolling()).is_true()
	assert_bool(game.hud._dice_root.visible).is_true()

	# Advance past brisk 0.28s roll + 0.22s hold dice strip -> enters result-bound Choreography
	game.hud.step_fx(0.32)
	assert_str(game.hud._dice_verdict.text).is_not_empty()
	game.hud.step_fx(0.28)
	assert_bool(game.hud.is_dice_rolling()).is_false()
	await get_tree().process_frame
	assert_str(game.phase).is_equal("Choreography")


func test_spatial_preview_and_speed_interrupt_never_touch_rng() -> void:
	var b := Beat.new(77)
	var rng_before := b.rng.state
	var jab_vs_sweep: Dictionary = b.preview_spatial_matchup(Beat.JAB, Beat.SWEEP)
	assert_str(jab_vs_sweep.label).contains("INTERRUPT")
	var slide_vs_cross: Dictionary = b.preview_spatial_matchup(Beat.SLIDE, Beat.CROSS)
	assert_str(slide_vs_cross.label).contains("DUCK")
	var left_vs_hook: Dictionary = b.preview_spatial_matchup("Left", Beat.HOOK)
	assert_str(left_vs_hook.label).contains("HOOK")
	assert_int(b.rng.state).is_equal(rng_before)

	# Off-Balance adds +4F startup penalty.
	var slow_b := Beat.new(77)
	slow_b.units[0].posture = "Off-Balance"
	assert_int(slow_b.effective_tick(0, Beat.JAB)).is_equal(22)

	# Faster Clean Hit interrupts slower Low Sweep (no second hit landed).
	var int_b := Beat.new(12)
	int_b.units[0].force = 12
	int_b.units[1].force = 12
	var hits := int_b.simulate(Beat.JAB, Beat.SWEEP)
	assert_array(hits).has_size(1)
	assert_bool(bool(hits[0].get("interrupted", false))).is_true()


func test_structure_break_follow_clips_and_hit_modifier() -> void:
	var b := Beat.new(12)
	b.units[0].force = 14
	b.units[1].hp = 6
	b.units[1].structure = 85
	var res := b.simulate_beat(Beat.JAB, Beat.STEP)
	assert_bool(res.follow_clips[0] != "").is_true()
	assert_bool(bool(res.contacts[0].get("structure_break", false))).is_true()
	assert_int(b.units[1].structure).is_equal(0)

	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame
	assert_object(game.fighters[0].hit_modifier).is_not_null()
	game.fighters[0].apply_hit_impulse(Vector3.RIGHT, 1.0, true)
	assert_bool(game.fighters[0].hit_modifier._head_offset.angle_to(Quaternion.IDENTITY) > 0.05).is_true()
