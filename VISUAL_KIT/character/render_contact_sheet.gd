extends SceneTree

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1100, 330)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.16, 0.19, 0.21)
	backdrop.size = Vector2(1100,330)
	root.add_child(backdrop)
	var names: Array[String] = ["idle", "walk", "walk", "interact", "death", "villager", "child"]
	for i: int in range(names.size()):
		var actor: Node2D = load("res://VISUAL_KIT/character/CharacterVisual.tscn").instantiate()
		actor.position = Vector2(85 + i * 150, 220)
		if names[i] in ["villager", "child"]: actor.set_actor_style(names[i])
		root.add_child(actor)
		if i < 5: actor.set_equipment({"armor":"iron_cuirass", "weapon":"silver_sword", "cape":"crimson_cloak"})
		if names[i] == "walk": actor.set_motion(Vector2.DOWN)
		elif names[i] in ["interact", "death"]: actor.play_action(names[i])
		elif i > 4: actor.set_motion(Vector2.DOWN)
		actor.set_process(false)
		var body: AnimatedSprite2D = actor.get_node("Body")
		body.pause()
		if names[i] == "walk": body.frame = 0 if i == 1 else 4
		if names[i] == "death": body.frame = 5
		if names[i] == "interact": actor._process(0.4)
		actor._sync_equipment()
		var label: Label = Label.new()
		label.text = names[i] + (" / step " + str(body.frame) if names[i] == "walk" else "")
		label.position = Vector2(40 + i * 150, 255)
		root.add_child(label)
	var foot_line: Line2D = Line2D.new()
	foot_line.points = PackedVector2Array([Vector2(0,220),Vector2(1100,220)])
	foot_line.default_color = Color(1,0.7,0.3,0.4)
	foot_line.width = 1
	root.add_child(foot_line)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var result: Error = root.get_texture().get_image().save_png("res://VISUAL_KIT/character/character_contact_sheet.png")
	print("CONTACT_SHEET ", result)
	quit(0)
