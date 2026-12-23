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
		assert_int(b.units[0].hp).is_equal(6)
		assert_int(b.units[1].hp).is_equal(4)
		for u in b.units:
			assert_str(u.posture).is_equal("Stable")
		assert_str(run.telegraph(1)).is_equal(Beat.SWEEP)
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
	await runner.simulate_key_pressed(KEY_2)
	assert_int(game.run.fight).is_equal(2)
	assert_int(game.beat.units[0].agility).is_equal(4)
	await runner.simulate_key_pressed(KEY_R)
	assert_int(game.run.fight).is_equal(1)
	assert_str(game.run.upgrade).is_empty()
	assert_int(game.beat.units[0].agility).is_equal(3)
	assert_int(game.beat.units[0].hp).is_equal(6)
