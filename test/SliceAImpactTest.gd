extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const Sfx = preload("res://sfx.gd")


func test_real_knockback_permanently_displaces_defender_and_records_slide() -> void:
	var b := Beat.new(12)
	b.units[0].force = 12
	b.units[1].hp = 6
	var start_x: float = b.units[1].pos.x
	var res := b.simulate_beat(Beat.CROSS, Beat.GUARD)
	assert_bool(res.contacts.size() >= 1).is_true()
	# Defender must be genuinely knocked back along +X (not snapped back to start).
	assert_float(b.units[1].pos.x).is_greater(start_x + 0.35)
	var saw_slide := false
	for snap in res.trace:
		var kb: Array = snap.get("kb_speed", [0.0, 0.0])
		if float(kb[1]) > 0.05:
			saw_slide = true
			break
	assert_bool(saw_slide).is_true()


func test_sfx_tiers_shader_impact_flash_and_decoupled_hitstop_slowmo() -> void:
	var keys := Sfx.bank_keys()
	for expected in ["hit_light", "hit_heavy", "hit_bone_crack", "hit_wall_splat"]:
		assert_bool(expected in keys).is_true()

	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)

	# Trigger heavy Guard Break and verify hitstop freezes modifier, then releases slow-mo AFTER hitstop ends.
	game.beat.units[0].force = 15
	game.beat.units[1].hp = 6
	game.beat.units[1].agility = 1
	await runner.simulate_key_pressed(KEY_1)
	game.hud.hide_dice_roll()
	game._begin_choreography()

	var saw_hitstop := false
	var saw_slowmo_after_stop := false
	for _t in 70:
		await get_tree().physics_frame
		if game.hitstop > 0.0:
			saw_hitstop = true
			assert_float(Engine.time_scale).is_equal_approx(1.0, 0.01)
			assert_bool(game.fighters[1].hit_modifier.paused).is_true()
		elif saw_hitstop and game._slow_tail > 0.0:
			saw_slowmo_after_stop = true
			assert_float(Engine.time_scale).is_less(0.95)
			assert_bool(game.fighters[1].hit_modifier.paused).is_false()
			break
	assert_bool(saw_hitstop).is_true()
	assert_bool(saw_slowmo_after_stop).is_true()

	# Verify bone contact point helper & 3D strike arc ribbon pool.
	var pt: Vector3 = game.fighters[0].get_strike_contact_point(Beat.JAB, game.fighters[1], true)
	assert_bool(pt.y > 0.5 and pt.y < 2.2).is_true()
	game.vfx.record_arc(0, Vector3(0.0, 1.2, 0.0), Vector3(-0.3, 1.1, 0.0), Color.CYAN)
	game.vfx.record_arc(0, Vector3(0.3, 1.3, 0.0), Vector3(0.0, 1.1, 0.0), Color.CYAN)
	assert_bool(game.vfx._arc_nodes[0].visible).is_true()
	game.pixel_stage.trigger_impact_flash(0.05, true, 0.12)
	game.pixel_stage.step(0.016)
	assert_float(game.pixel_stage._impact_timer).is_greater(0.0)
