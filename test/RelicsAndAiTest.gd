extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const EnemyAi = preload("res://enemy_ai.gd")
const Relics = preload("res://relics.gd")
const Run = preload("res://run.gd")


func test_drunken_stance_and_corner_crusher_modify_checks() -> void:
	var plain := Beat.new(10)
	plain.units[0].pos = Vector2(3.1, 0.0)
	plain.units[0].posture = "Off-Balance"
	plain.units[1].pos = Vector2(4.4, 0.0)
	var plain_hit: Dictionary = plain.simulate(Beat.JAB, Beat.STEP)[0]

	var reliced := Beat.new(10)
	reliced.units[0].pos = Vector2(3.1, 0.0)
	reliced.units[0].posture = "Off-Balance"
	reliced.units[0].relics = ["drunken_stance", "corner_crusher"]
	reliced.units[1].pos = Vector2(4.4, 0.0)
	var relic_hit: Dictionary = reliced.simulate(Beat.JAB, Beat.STEP)[0]

	# Drunken Stance flips -3 -> +3 (+6 delta) and Corner Crusher adds +2 Force (+8 total margin).
	assert_int(relic_hit.margin - plain_hit.margin).is_equal(8)
	if plain_hit.damage > 0 and relic_hit.damage > 0:
		assert_int(relic_hit.damage).is_greater(plain_hit.damage)


func test_flow_state_and_shadow_duck_reward_evasion() -> void:
	var b := Beat.new(25)
	b.units[0].relics = ["flow_state", "shadow_duck"]
	# Beat 1: Low Slide ducks Heavy Cross cleanly, activating both Shadow Duck (+4 same beat) & Flow State (next beat).
	var hits1 := b.simulate(Beat.SLIDE, Beat.CROSS)
	assert_array(hits1).has_size(1)
	assert_str(hits1[0].move).is_equal(Beat.SLIDE)
	assert_bool(b.units[0].ducked_high).is_true()
	assert_bool(b.units[0].evaded_next).is_true()
	b.begin()
	assert_bool(b.units[0].evaded_last).is_true()


func test_iron_root_and_glass_fang_alter_guard_and_break() -> void:
	var root_b := Beat.new(17)
	root_b.units[1].relics = ["iron_root"]
	root_b.units[0].force = 0
	root_b.units[1].agility = 12
	var root_hits := root_b.simulate(Beat.JAB, Beat.GUARD)
	assert_str(root_hits[0].tier).is_equal("Parried Off-Balance")
	assert_int(root_hits[0].counter_damage).is_equal(12)
	assert_int(root_b.units[0].hp).is_equal(88)
	assert_str(root_b.units[1].posture).is_equal("Stable")

	var fang_b := Beat.new(12)
	fang_b.units[0].relics = ["glass_fang"]
	fang_b.units[0].hp = 70
	fang_b.units[0].force = 15
	var fang_hits := fang_b.simulate(Beat.JAB, Beat.STEP)
	assert_str(fang_hits[0].tier).is_equal("Guard Break")
	assert_int(fang_hits[0].damage).is_equal(50)
	assert_int(fang_b.units[0].hp).is_equal(78)


func test_loaded_bones_rerolls_ones_without_touching_plain_rng() -> void:
	var b := Beat.new(1)
	var found := false
	for s in 128:
		var r1 := RandomNumberGenerator.new()
		r1.seed = s
		var plain := Relics.roll_2d6(r1, false)
		if 1 in plain[1]:
			var r2 := RandomNumberGenerator.new()
			r2.seed = s
			var loaded := Relics.roll_2d6(r2, true)
			assert_int(r2.state).is_not_equal(r1.state)
			assert_int(loaded[0]).is_greater_equal(plain[0])
			found = true
			break
	assert_bool(found).is_true()


func test_reactive_ai_and_three_lane_relic_draft() -> void:
	var run := Run.new(44, true)
	run.gauntlet = true
	run.fight = 3
	run.start_fight()
	assert_str(run.enemy_name()).is_equal("IRON MASTER")
	run.beat.units[0].move = "Left"
	assert_str(run.telegraph(1)).is_equal(Beat.HOOK)

	run.beat.units[1].hp = 0
	assert_str(run.outcome()).is_equal("Upgrade")
	assert_array(run.relic_offers).has_size(2)
	var picked_relic_id: String = run.relic_offers[0].id
	assert_bool(run.pick(6)).is_true()
	assert_bool(picked_relic_id in run.player_relics).is_true()
	assert_int(run.fight).is_equal(4)
	assert_str(run.enemy_name()).is_equal("SHADOW DANCER")

	# Pick special prune (index 8) after Fight 4 -> Fight 5 Grand Champion
	var deck_before := run.deck.size()
	run.beat.units[1].hp = 0
	assert_str(run.outcome()).is_equal("Upgrade")
	assert_bool(run.pick(8)).is_true()
	assert_int(run.deck.size()).is_equal(deck_before - 1)
	assert_int(run.fight).is_equal(5)
	assert_str(run.enemy_name()).is_equal("GRAND CHAMPION")
