extends GdUnitTestSuite

const Beat = preload("res://beat.gd")

func test_early_ko_prevents_late_sweep() -> void:
	var b := Beat.new(91)
	b.units[0].force = 20
	b.units[1].hp = 1
	var hits := b.simulate(Beat.JAB, Beat.SWEEP)
	assert_int(hits.size()).is_equal(1)
	assert_int(b.units[1].hp).is_zero()

func test_same_tick_double_ko_independent_of_callback_order() -> void:
	for order in [[0,1],[1,0]]:
		var b := Beat.new(42)
		for u in b.units:
			u.force = 20
			u.hp = 1
		b.commit(Beat.JAB, Beat.JAB)
		for tick in 18:
			b.advance()
		b.resolve_tick(order)
		b.resolve_tick(order)
		assert_int(b.contacts.size()).is_equal(2)
		for u in b.units:
			assert_int(u.hp).is_zero()

func test_recovery_and_posture_affect_next_check() -> void:
	for state in Beat.DEFENSE:
		var b := Beat.new(42)
		b.units[1].posture = state
		var baseline := Beat.new(42).simulate(Beat.JAB, Beat.GUARD)
		var hit := b.simulate(Beat.JAB, Beat.GUARD)
		assert_int(hit[0].margin).is_equal(baseline[0].margin - Beat.DEFENSE[state])

func test_corner_prevents_sidestep() -> void:
	var b := Beat.new(11)
	for u in b.units:
		u.pos.y = Beat.LIMIT.y
	assert_int(b.simulate("Right", Beat.JAB).size()).is_equal(1)
