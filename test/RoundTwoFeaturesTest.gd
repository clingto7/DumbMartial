extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const CustomMoves = preload("res://custom_moves.gd")
const Run = preload("res://run.gd")


func test_wall_splat_adds_damage_and_bounces_off_wall() -> void:
	var b := Beat.new(12)
	b.units[0].force = 12
	b.units[0].pos = Vector2(3.1, 0.0)
	b.units[1].pos = Vector2(4.4, 0.0)
	b.units[1].hp = 6
	var res := b.simulate_beat(Beat.JAB, Beat.STEP)
	assert_bool(res.contacts.size() >= 1).is_true()
	assert_bool(bool(res.contacts[0].get("wall_splat", false))).is_true()
	assert_str(b.units[1].posture).is_equal("Off-Balance")
	assert_float(b.units[1].pos.x).is_less(4.4)


func test_stance_gated_hand_adapts_to_posture_and_distance() -> void:
	var run := Run.new(5)
	run.beat.units[0].pos = Vector2(-0.5, 0.0)
	run.beat.units[1].pos = Vector2(0.5, 0.0)
	run.apply_stance_gated_hand()
	assert_str(run.hand[0]).is_equal(Beat.ELBOW)

	run.beat.units[0].pos = Vector2(-2.2, 0.0)
	run.beat.units[1].pos = Vector2(2.2, 0.0)
	run.apply_stance_gated_hand()
	assert_str(run.hand[5]).is_equal(Beat.RUSH)

	run.beat.units[0].posture = "Off-Balance"
	run.apply_stance_gated_hand()
	assert_str(run.hand[2]).is_equal(Beat.ROLL)


func test_insight_telegraph_fog_and_custom_move_loader() -> void:
	var moves := CustomMoves.load_all()
	assert_bool(moves.size() >= 1).is_true()
	assert_str(str(moves[0].id)).is_equal("dragon_uppercut")

	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	game.beat.units[0].insight = 1
	game.beat.units[1].insight = 5
	game.opening()
	assert_str(game.hud._telegraph_label.text).contains("?")
