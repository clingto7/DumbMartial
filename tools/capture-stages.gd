extends SceneTree
## Capture Title Screen, Pause Menu, 5 dojo stage themes, strike & crisp comparison PNGs.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	var game := packed.instantiate()
	root.add_child(game)

	for _i in 12:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-title.png")
	print("SAVED:/tmp/dumbmartial-title.png")

	# Enter gameplay and capture all 5 stages (with their unique stylized Bosses)
	game.hud.hide_title()
	game.restart()
	for s in 5:
		game.run.gauntlet = true
		game.run.fight = s + 1
		game.run.start_fight()
		game.start_fight()
		for _f in 20:
			await process_frame
		var out_path := "/tmp/dumbmartial-stage-%d.png" % s
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("SAVED:", out_path)

	# Capture Pause menu over live Fight 5 Grand Champion
	game.toggle_pause()
	for _f in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-pause.png")
	print("SAVED:/tmp/dumbmartial-pause.png")
	game.toggle_pause()

	# Capture mid-strike & crisp toggle on Fight 1
	game.run.fight = 1
	game.run.start_fight()
	game.start_fight()
	for _f in 6:
		await process_frame
	game.choose(0)
	for _p in 19:
		await physics_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-strike.png")
	print("SAVED:/tmp/dumbmartial-strike.png")

	game.toggle_pixel_mode()
	for _f in 2:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/dumbmartial-crisp.png")
	print("SAVED:/tmp/dumbmartial-crisp.png")

	quit()
