extends GdUnitTestSuite

const Beat = preload("res://beat.gd")
const Run = preload("res://run.gd")


func test_drafting_expanded_move_updates_loadout_and_fight2_checks() -> void:
	var run := Run.new(55)
	assert_array(run.draft_offers).has_size(3)
	run.beat.units[1].hp = 0
	assert_str(run.outcome()).is_equal("Upgrade")
	var drafted_move: String = run.draft_offers[0].move
	assert_bool(run.pick(3)).is_true()
	assert_int(run.fight).is_equal(2)
	assert_bool(drafted_move in run.hand).is_true()
	assert_bool(drafted_move in run.deck).is_true()


func test_deck_mode_cycles_draw_and_discard_piles_across_beats() -> void:
	var run := Run.new(77, true)
	assert_bool(run.deck_mode).is_true()
	assert_int(run.deck.size()).is_equal(8)
	assert_int(run.hand.size()).is_equal(6)
	assert_str(run.hand[4]).is_equal("Left")
	assert_str(run.hand[5]).is_equal("Right")
	assert_int(run.draw_pile.size()).is_equal(4)
	assert_int(run.discard_pile.size()).is_equal(4)

	run.deal_hand()
	assert_int(run.draw_pile.size()).is_equal(0)
	assert_int(run.discard_pile.size()).is_equal(8)

	# Third deal reshuffles discard pile seamlessly without losing cards.
	run.deal_hand()
	assert_int(run.draw_pile.size()).is_equal(4)
	assert_int(run.discard_pile.size()).is_equal(4)


func test_fight2_victory_continues_into_fight3_boss_gauntlet() -> void:
	var runner := scene_runner("res://main.tscn")
	var game := runner.scene()
	game.run_seed = 5
	await runner.simulate_key_pressed(KEY_R)
	assert_bool(game.run.deck_mode).is_false()

	# Toggle Deck Mode via D key
	await runner.simulate_key_pressed(KEY_D)
	assert_bool(game.run.deck_mode).is_true()

	# Toggle back to fixed loadout, force Fight 1 -> Upgrade (Draft) -> Fight 2 -> Victory -> Fight 3 Gauntlet
	await runner.simulate_key_pressed(KEY_D)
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
	await runner.simulate_key_pressed(KEY_4)
	assert_int(game.run.fight).is_equal(2)

	game.beat.units[1].hp = 1
	game.beat.units[0].force = 15
	await runner.simulate_key_pressed(KEY_1)
	game.hud.hide_dice_roll()
	game._begin_choreography()
	for _tick in 65:
		if game.phase == "Victory":
			break
		await get_tree().physics_frame
	assert_str(game.phase).is_equal("Victory")
	await runner.simulate_key_pressed(KEY_N)
	assert_int(game.run.fight).is_equal(3)
	assert_str(game.run.enemy_name()).is_equal("IRON MASTER")
	assert_int(game.beat.units[1].force).is_greater_equal(5)
