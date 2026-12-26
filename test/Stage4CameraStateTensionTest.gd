extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const CapsuleSolver = preload("res://capsule_solver.gd")
const MoveCatalog = preload("res://move_catalog.gd")


func test_unrestricted_360_camera_orbit_and_zoom_controls() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await runner.simulate_key_pressed(KEY_R)
	await get_tree().process_frame

	var arena: Node3D = game.arena
	# Orbit past 180 degrees horizontally (previously clamped at +-1.05 rad)
	arena.orbit_by(Vector2(-420.0, 0.0))
	assert_float(absf(arena._target_yaw)).is_greater(3.0)
	for _i in 35:
		arena.frame_fighters(Vector3(-0.62, 0, 0), Vector3(0.62, 0, 0), true, 0.0, 0.05, false)
	# Camera can freely orbit behind fighters (z < 0, no more z >= 2.2 wall)
	assert_float(arena.camera.position.z).is_less(0.0)

	# Zoom in and zoom out change camera distance smoothly
	arena.reset_camera()
	for _i in 35:
		arena.frame_fighters(Vector3(-0.62, 0, 0), Vector3(0.62, 0, 0), true, 0.0, 0.05, false)
	var base_dist: float = arena.camera.position.distance_to(Vector3(0, 0.98, 0))
	arena.zoom_by(-1.8)
	for _i in 35:
		arena.frame_fighters(Vector3(-0.62, 0, 0), Vector3(0.62, 0, 0), true, 0.0, 0.05, false)
	var close_dist: float = arena.camera.position.distance_to(Vector3(0, 0.98, 0))
	assert_float(close_dist).is_less(base_dist - 1.0)

	arena.zoom_by(5.0)
	for _i in 35:
		arena.frame_fighters(Vector3(-0.62, 0, 0), Vector3(0.62, 0, 0), true, 0.0, 0.05, false)
	var far_dist: float = arena.camera.position.distance_to(Vector3(0, 0.98, 0))
	assert_float(far_dist).is_greater(base_dist + 2.0)

	arena.reset_camera()
	assert_float(arena._target_yaw).is_equal_approx(0.0, 0.001)
	assert_float(arena._target_zoom).is_equal_approx(0.0, 0.001)


func test_pelvis_vertical_gravity_and_sakuga_tension_curve() -> void:
	# Sakuga coil -> whip-snap -> elastic recoil timing curve
	assert_float(MoveCatalog.strike_ease(0.50, false)).is_less(0.16)
	assert_float(MoveCatalog.strike_ease(0.95, false)).is_equal_approx(1.0, 0.001)
	assert_float(MoveCatalog.strike_ease(0.50, true)).is_greater(0.75)

	# Baked Mixamo_KnockedDown head hurtbox drops to the floor (vertical pelvis gravity retargeted!)
	assert_bool(CapsuleSolver.has_clip("Mixamo_KnockedDown")).is_true()
	var start_pose: Dictionary = CapsuleSolver.sample_world_capsules("Mixamo_KnockedDown", 0.02, Vector2.ZERO, Vector2.RIGHT, {})
	var end_pose: Dictionary = CapsuleSolver.sample_world_capsules("Mixamo_KnockedDown", 0.95, Vector2.ZERO, Vector2.RIGHT, {})
	var h0: Vector3 = start_pose.hurt.head[0]
	var h1: Vector3 = end_pose.hurt.head[0]
	assert_float(h0.y).is_greater(1.20)
	assert_float(h1.y).is_less(0.65)


func test_whiff_overextension_leg_buckle_and_off_balance_knockdown_transitions() -> void:
	# 1. Heavy committed whiff over-extends attacker -> Off-Balance
	var b_whiff := Beat.new(12)
	b_whiff.reset_continuous_state()
	b_whiff.units[0].pos = Vector2(-2.6, 0.0)
	b_whiff.units[1].pos = Vector2(2.6, 0.0)
	var seg_w := b_whiff.simulate_segment(Beat.ROUNDHOUSE, Beat.GUARD, true)
	assert_array(seg_w.contacts).is_empty()
	assert_str(str(b_whiff.units[0].posture)).is_equal("Off-Balance")
	assert_bool(bool(b_whiff.units[0].whiff_stagger)).is_true()

	# 2. Low kick Clean Hit buckles standing defender onto 1-Leg + Off-Balance
	var b_leg := Beat.new(12)
	b_leg.reset_continuous_state()
	b_leg.units[0].force = 8
	b_leg.units[1].hp = 6
	b_leg.units[1].pos = Vector2(0.50, 0.0)
	var seg_l := b_leg.simulate_segment("Low Calf Kick R", Beat.STEP, true)
	assert_bool(seg_l.contacts.size() >= 1).is_true()
	var leg_hit: Dictionary = seg_l.contacts[0]
	assert_bool(bool(leg_hit.get("leg_buckle", false))).is_true()
	assert_str(str(b_leg.units[1].posture)).is_equal("Off-Balance")
	assert_bool(str(b_leg.units[1].support) in ["SINGLE_LEG_L", "SINGLE_LEG_R"]).is_true()

	# 3. Clean Hit against an already Off-Balance opponent triggers Knockdown -> GROUNDED_BACK + Mixamo_KnockedDown
	var b_kd := Beat.new(12)
	b_kd.reset_continuous_state()
	b_kd.units[0].force = 8
	b_kd.units[1].hp = 6
	b_kd.units[1].posture = "Off-Balance"
	var seg_k := b_kd.simulate_segment(Beat.JAB, Beat.STEP, true)
	assert_bool(seg_k.contacts.size() >= 1).is_true()
	assert_bool(bool(seg_k.contacts[0].get("knockdown", false))).is_true()
	assert_str(str(b_kd.units[1].support)).is_equal("GROUNDED_BACK")
	assert_str(str(b_kd.units[1].anim_reaction)).is_equal("Knockdown")
