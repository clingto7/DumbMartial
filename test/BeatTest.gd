extends GdUnitTestSuite

const Simulation = preload("res://beat.gd")


func test_depth_sidestep_evades_jab_without_damage() -> void:
	for direction in ["Left", "Right"]:
		var beat = Simulation.new(42)
		beat.units[0].agility = 10
		var res := beat.simulate_beat(direction, "Straight Jab")
		assert_array(res.contacts).is_empty()
		assert_int(beat.units[0].hp).is_equal(6)
		assert_str(res.outcome_code).is_equal("WHIFF")


func test_depth_sidestep_stops_at_both_walls() -> void:
	for direction in ["Left", "Right"]:
		var beat = Simulation.new(7)
		beat.units[0].agility = 10
		var side := -1.0 if direction == "Left" else 1.0
		for unit in beat.units:
			unit.pos.y = side * 2.35
		beat.simulate(direction, "Guard")
		assert_float(beat.units[0].pos.y).is_equal_approx(side * 2.4, 0.0001)


func test_all_postures_survive_the_next_decision_window() -> void:
	var beat = Simulation.new(8)
	for posture in ["Stable", "Forward", "Off-Balance"]:
		beat.units[0].posture = posture
		beat.begin()
		assert_str(beat.units[0].posture).is_equal(posture)


func test_simultaneous_jabs_allow_both_fighters_to_land() -> void:
	var beat = Simulation.new(11)
	for unit in beat.units:
		unit.force = 12
		unit.agility = 2
	var contacts: Array = beat.simulate("Straight Jab", "Straight Jab")
	assert_array(contacts).has_size(2)
	assert_int(contacts[0].attacker).is_not_equal(contacts[1].attacker)


func test_seeded_jabs_cover_all_aftermath_tiers_with_pip_hp() -> void:
	var seen := {}
	for seed_value in 256:
		var beat = Simulation.new(seed_value)
		var res := beat.simulate_beat("Straight Jab", "Step-In")
		if res.contacts.is_empty():
			continue
		var hit: Dictionary = res.contacts[0]
		if hit.margin >= 5:
			assert_str(hit.tier).is_equal("Guard Break")
			assert_int(hit.damage).is_equal(2)
		elif hit.margin >= 1:
			assert_str(hit.tier).is_equal("Clean Hit")
			assert_int(hit.damage).is_equal(1)
		elif hit.margin >= -2:
			assert_str(hit.tier).is_equal("Graze/Exchange")
			assert_int(hit.damage).is_equal(0)
		else:
			assert_str(hit.tier).is_equal("Parried Off-Balance")
			assert_int(hit.damage).is_equal(0)
		seen[hit.tier] = true
		if seen.size() == 4:
			break
	assert_int(seen.size()).is_equal(4)


func test_guard_reduces_pip_loss_compared_to_exposed() -> void:
	var guard = Simulation.new(17)
	var exposed = Simulation.new(17)
	for beat in [guard, exposed]:
		beat.units[1].force = 12
		beat.units[0].insight = 6
	guard.simulate("Guard", "Low Sweep")
	exposed.simulate("Step-In", "Low Sweep")
	assert_int(guard.units[0].hp).is_greater_equal(exposed.units[0].hp)
