extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const CapsuleSolver = preload("res://capsule_solver.gd")
const MoveCatalog = preload("res://move_catalog.gd")


func test_3d_bone_capsule_bob_and_weave_geometrically_evades_high_jab() -> void:
	assert_bool(CapsuleSolver.has_clip("Punch_Jab")).is_true()
	var b := Beat.new(15)
	b.reset_continuous_state()
	b.units[1].force = 12
	var seg := b.simulate_segment("Bob & Weave", Beat.JAB)
	assert_array(seg.contacts).is_empty()
	assert_int(int(b.units[0].hp)).is_equal(6)
	assert_str(str(b.units[0].support)).is_equal("CROUCHED")


func test_anatomical_guard_shield_and_parry_intercept_high_strike() -> void:
	# Guard High Shell blocks jab via forearm shield capsule
	var b_guard := Beat.new(12)
	b_guard.reset_continuous_state()
	b_guard.units[1].force = 8
	var seg_g := b_guard.simulate_segment(Beat.GUARD, Beat.JAB)
	assert_bool(seg_g.contacts.size() >= 1).is_true()
	assert_bool(bool(seg_g.contacts[0].get("blocked", false))).is_true()
	assert_str(str(seg_g.contacts[0].get("zone", ""))).is_equal("guard")

	# Inside Parry L deflects incoming strike via active parry shield capsule
	var b_parry := Beat.new(12)
	b_parry.reset_continuous_state()
	b_parry.units[1].force = 8
	var seg_p := b_parry.simulate_segment("Inside Parry L", Beat.JAB)
	assert_bool(seg_p.contacts.size() >= 1).is_true()
	assert_bool(bool(seg_p.contacts[0].get("parried", false))).is_true()
	assert_str(str(seg_p.contacts[0].tier)).is_equal("Parried Off-Balance")


func test_4d_posture_single_leg_knockdown_ground_gating_and_kip_up() -> void:
	# Sweeping an opponent mid-kick (SINGLE_LEG_L during Roundhouse Kick) triggers sweep_knockdown -> GROUNDED_BACK!
	var b := Beat.new(12)
	b.reset_continuous_state()
	b.units[0].force = 12
	b.units[1].hp = 6
	b.units[1].pos = Vector2(0.45, 0.0)
	var seg := b.simulate_segment(Beat.SWEEP, Beat.ROUNDHOUSE)
	assert_bool(seg.contacts.size() >= 1).is_true()
	var sweep_hit: Dictionary = {}
	for c in seg.contacts:
		if int(c.attacker) == 0:
			sweep_hit = c
			break
	assert_bool(not sweep_hit.is_empty()).is_true()
	assert_bool(bool(sweep_hit.get("knockdown", false))).is_true()
	assert_str(str(b.units[1].support)).is_equal("GROUNDED_BACK")

	# Grounded fighters ONLY get the 5 legal ground moves
	var ground_moves := MoveCatalog.moves_for_category("PUNCH", "GROUNDED_BACK")
	assert_int(ground_moves.size()).is_equal(5)
	assert_bool("Kip-Up" in ground_moves).is_true()
	assert_bool(Beat.JAB in ground_moves).is_false()

	# Executing Kip-Up restores TWO_FEET support cleanly
	b.units[0].support = "GROUNDED_BACK"
	b.units[0].state = "READY"
	b.units[1].state = "READY"
	b.simulate_segment("Kip-Up", Beat.GUARD)
	assert_str(str(b.units[0].support)).is_equal("TWO_FEET")
