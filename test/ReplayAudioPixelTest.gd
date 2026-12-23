extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const Replay = preload("res://replay.gd")
const Sfx = preload("res://sfx.gd")


func test_replay_records_and_steps_full_speed_without_leaking_state() -> void:
	var rec := Replay.new()
	var b := Beat.new(5)
	rec.begin_beat(b.units)
	b.commit(Beat.JAB, Beat.SWEEP)
	rec.set_moves(b.units[0].move, b.units[1].move)
	for t in range(1, 46):
		b.advance()
		rec.record_tick(t, [b.units[0].pos, b.units[1].pos], [b.units[0].posture, b.units[1].posture], ["", ""], [])
	assert_bool(rec.has_frames()).is_true()
	assert_int(rec.beat_count()).is_equal(1)
	assert_bool(rec.start_playback()).is_true()

	var frames_played := 0
	var first_pos := Vector2.ZERO
	var last_pos := Vector2.ZERO
	while true:
		var step := rec.step_playback()
		if not step.get("active", false):
			break
		if frames_played == 0:
			first_pos = step.pos[0]
		last_pos = step.pos[0]
		frames_played += 1
	assert_int(frames_played).is_equal(45)
	assert_bool(rec.playing).is_false()


func test_sfx_bank_and_pixel_stage_work_in_live_scene_with_zero_orphans() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await get_tree().process_frame

	assert_int(Sfx.bank_keys().size()).is_greater_equal(11)
	assert_object(game.sfx).is_not_null()
	assert_object(game.pixel_stage).is_not_null()

	var before_pixel: bool = game.pixel_stage.enabled
	await runner.simulate_key_pressed(KEY_P)
	assert_bool(game.pixel_stage.enabled).is_equal(not before_pixel)
	await runner.simulate_key_pressed(KEY_P)
	assert_bool(game.pixel_stage.enabled).is_equal(before_pixel)

	var before_mute: bool = game.sfx.muted
	await runner.simulate_key_pressed(KEY_M)
	assert_bool(game.sfx.muted).is_equal(not before_mute)

	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	game.beat.units[1].hp = 1
	game.beat.units[0].force = 15
	await runner.simulate_key_pressed(KEY_1)
	game.hud.hide_dice_roll()
	game._begin_choreography()
	for _tick in 65:
		if game.phase == "Upgrade":
			break
		await get_tree().physics_frame
	assert_str(game.phase).is_equal("Upgrade")
	assert_bool(game.replay.has_frames()).is_true()

	await runner.simulate_key_pressed(KEY_SPACE)
	assert_str(game.phase).is_equal("Replay")
	assert_float(Engine.time_scale).is_equal(1.0)
	await runner.simulate_key_pressed(KEY_SPACE)
	assert_str(game.phase).is_equal("Upgrade")

	await runner.simulate_key_pressed(KEY_7)
	assert_int(game.run.fight).is_equal(2)
	assert_int(game.run.player_relics.size()).is_equal(1)
