extends SceneTree
## Capture DumbMartial v3 screenshots: Freeze-Frame + Ghost/Odds, Animated 2d6 Dice Roll, and Clash Choreography.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	var game := packed.instantiate()
	root.add_child(game)

	for _i in 6:
		await process_frame
	game.run_seed = 42
	game.restart()
	for _i in 12:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-v3-freeze.png")
	print("SAVED:/tmp/dumbmartial-v3-freeze.png")

	# Commit Straight Jab -> capture animated 2d6 Dice Roll mid-verdict
	game.choose(0)
	game.hud.step_fx(0.60)
	for _i in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-v3-dice.png")
	print("SAVED:/tmp/dumbmartial-v3-dice.png")

	# Fast-forward dice -> capture result-bound Clash Choreography with camera cut & sparks
	game.hud.hide_dice_roll()
	game._begin_choreography()
	for _p in 19:
		await physics_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-v3-clash.png")
	print("SAVED:/tmp/dumbmartial-v3-clash.png")

	quit()
