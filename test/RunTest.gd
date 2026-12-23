extends GdUnitTestSuite

const Run = preload("res://run.gd")
const Beat = preload("res://beat.gd")

func test_pick_changes_only_the_selected_checks() -> void:
	for index in 3:
		var run := Run.new(80)
		assert_bool(run.pick(index)).is_false()
		run.beat.units[1].hp = 0
		assert_str(run.outcome()).is_equal("Upgrade")
		assert_bool(run.pick(index)).is_true()
		assert_bool(run.pick(index)).is_false()
		assert_int(run.fight).is_equal(2)
		var b = run.beat
		for u in b.units:
			assert_int(u.hp).is_equal(100)
			assert_str(u.posture).is_equal("Stable")
		assert_int(b.units[1].force).is_greater(3)
		assert_int(b.units[1].agility).is_greater(3)
		assert_str(run.telegraph(1)).is_equal(Beat.SWEEP)
		var baseline := Beat.new(81)
		baseline.units[1].force = b.units[1].force
		baseline.units[1].agility = b.units[1].agility
		var expected := baseline.simulate(Beat.SWEEP,Beat.SWEEP)
		var actual: Array = b.simulate(Beat.SWEEP,Beat.SWEEP)
		assert_int(actual[0].margin - expected[0].margin).is_equal([2,0,4][index])
		assert_int(actual[1].margin - expected[1].margin).is_equal(-2 if index == 1 else 0)
		b.units[1].hp = 0
		assert_str(run.outcome()).is_equal("Victory")

func test_defeat_and_double_ko_end_the_run() -> void:
	var run := Run.new(12)
	run.beat.units[0].hp = 0
	assert_str(run.outcome()).is_equal("Defeat")
	run.beat.units[1].hp = 0
	assert_str(run.outcome()).is_equal("Double KO")
	assert_bool(run.pick(0)).is_false()

func test_restart_discards_upgrade() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	await runner.simulate_key_pressed(KEY_R)
	game.beat.units[1].hp = 1
	game.beat.units[0].force = 20
	await runner.simulate_key_pressed(KEY_1)
	for tick in 56:
		await get_tree().physics_frame
	assert_str(game.phase).is_equal("Upgrade")
	await runner.simulate_key_pressed(KEY_2)
	assert_int(game.run.fight).is_equal(2)
	assert_int(game.beat.units[0].agility).is_equal(5)
	await runner.simulate_key_pressed(KEY_R)
	assert_int(game.run.fight).is_equal(1)
	assert_str(game.run.upgrade).is_empty()
	assert_int(game.beat.units[0].agility).is_equal(3)
	assert_int(game.beat.units[0].hp).is_equal(100)
