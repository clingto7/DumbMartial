extends SceneTree
## Capture all 5 dojo stage themes plus strike/crisp comparison PNGs into /tmp.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	var game := packed.instantiate()
	root.add_child(game)

	for _i in 8:
		await process_frame

	for s in 5:
		game.run.gauntlet = true
		game.run.fight = s + 1
		game.run.start_fight()
		game.start_fight()
		for _f in 20:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var out_path := "/tmp/dumbmartial-stage-%d.png" % s
		img.save_png(out_path)
		print("SAVED:", out_path)

	# Return to stage 0 (Fight 1) for strike & crisp comparison shots
	game.run.fight = 1
	game.run.start_fight()
	game.start_fight()
	for _f in 6:
		await process_frame
	game.choose(0)
	for _p in 19:
		await physics_frame
	await process_frame
	var strike_img := root.get_viewport().get_texture().get_image()
	strike_img.save_png("/tmp/dumbmartial-strike.png")
	print("SAVED: /tmp/dumbmartial-strike.png")

	game.toggle_pixel_mode()
	for _f in 2:
		await process_frame
	var crisp_img := root.get_viewport().get_texture().get_image()
	crisp_img.save_png("/tmp/dumbmartial-crisp.png")
	print("SAVED: /tmp/dumbmartial-crisp.png")

	quit()
