extends GdUnitTestSuite

const Simulation = preload("res://beat.gd")


func test_depth_sidestep_evades_jab_without_consuming_a_check() -> void:
	for direction in ["Left", "Right"]:
		var beat = Simulation.new(42)
		var initial_rng: int = beat.rng.state
		assert_array(beat.simulate(direction, "Straight Jab")).is_empty()
		assert_int(beat.units[0].hp).is_equal(100)
		assert_int(beat.rng.state).is_equal(initial_rng)


func test_depth_sidestep_stops_at_both_walls() -> void:
	for direction in ["Left", "Right"]:
		var beat = Simulation.new(7)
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
	for first in [0, 1]:
		var beat = Simulation.new(11)
		beat.units[first].hp = 1
		for unit in beat.units:
			unit.force = 20
		var contacts: Array = beat.simulate("Straight Jab", "Straight Jab")
		assert_array(contacts).has_size(2)
		assert_int(contacts[0].attacker).is_not_equal(contacts[1].attacker)
		for contact in contacts:
			var target: int = 1 - contact.attacker
			var initial_hp := 1 if target == first else 100
			assert_int(beat.units[target].hp).is_equal(maxi(0, initial_hp - contact.damage))


func test_seeded_jabs_cover_all_four_aftermath_tiers() -> void:
	var seen := {}
	for seed_value in 256:
		var beat = Simulation.new(seed_value)
		var hit: Dictionary = beat.simulate("Straight Jab", "Step-In")[0]
		var expected: Array
		if hit.margin >= 5:
			expected = ["Guard Break", 64, "Forward", "Off-Balance"]
		elif hit.margin >= 1:
			expected = ["Clean Hit", 76, "Forward", "Forward"]
		elif hit.margin >= -2:
			expected = ["Graze/Exchange", 90, "Forward", "Stable"]
		else:
			expected = ["Parried Off-Balance", 100, "Off-Balance", "Forward"]
		assert_str(hit.tier).is_equal(expected[0])
		assert_int(beat.units[1].hp).is_equal(expected[1])
		assert_str(beat.units[0].posture).is_equal(expected[2])
		assert_str(beat.units[1].posture).is_equal(expected[3])
		seen[hit.tier] = true
		if seen.size() == 4:
			break
	assert_int(seen.size()).is_equal(4)


func test_timeout_mitigates_less_than_guard_and_costs_posture() -> void:
	var guard = Simulation.new(17)
	var timeout = Simulation.new(17)
	var exposed = Simulation.new(17)
	for beat in [guard, timeout, exposed]:
		beat.units[1].force = 22
	guard.simulate("Guard", "Low Sweep")
	timeout.simulate("", "Low Sweep")
	exposed.simulate("Step-In", "Low Sweep")
	assert_str(timeout.units[0].move).is_equal("Hasty Guard")
	assert_str(timeout.units[0].posture).is_equal("Forward")
	assert_int(timeout.units[0].hp).is_less(guard.units[0].hp)
	assert_int(timeout.units[0].hp).is_greater(exposed.units[0].hp)
