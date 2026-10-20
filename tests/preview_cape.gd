extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1600, 1000)
	var background := ColorRect.new()
	background.color = Color("#303841")
	background.size = Vector2(1600, 1000)
	root.add_child(background)
	var directions: Array[Vector2] = [Vector2.RIGHT, Vector2(1,1), Vector2.DOWN, Vector2(-1,1), Vector2.LEFT, Vector2(-1,-1), Vector2.UP, Vector2(1,-1)]
	for row in range(3):
		for column in range(8):
			var actor = load("res://VISUAL_KIT/character/CharacterVisual.tscn").instantiate()
			root.add_child(actor)
			actor.position = Vector2(90 + column * 200, 270 + row * 310)
			actor.scale = Vector2.ONE * 2.1
			actor.set_equipment({"armor":"iron_cuirass", "cape":"crimson_cloak"})
			actor.set_motion(directions[column])
			if row == 0: actor.set_motion(Vector2.ZERO)
			if row == 2: actor.play_action("attack")
			actor.set_process(false)
			actor.body.pause()
			actor.body.frame = 0 if row == 0 else 2
			actor._sync_equipment()
			var label := Label.new()
			label.text = ["idle", "walk", "attack"][row] + " " + actor.current_direction
			label.position = Vector2(45 + column * 200, 280 + row * 310)
			root.add_child(label)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://test-results")
	var output := "res://test-results/cape_pose.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	root.get_texture().get_image().save_png(output)
	print("CAPE_PREVIEW_PASS")
	quit()
