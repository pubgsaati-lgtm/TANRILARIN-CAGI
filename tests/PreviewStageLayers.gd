extends SceneTree

func _initialize() -> void:
	root.size = Vector2i(800,500)
	var world := Node2D.new()
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO,Vector2(800,0),Vector2(800,500),Vector2(0,500)])
	background.color = Color("555e3b")
	world.add_child(background)
	root.add_child(world)
	var actors := Node2D.new()
	actors.y_sort_enabled = true
	world.add_child(actors)
	var stage = load("res://scripts/visual/StageVisual.gd")
	var atlas: Texture2D = load("res://scripts/CharacterVisual.gd").texture()
	for index in 3:
		var at := Vector2(150+index*250,310)
		stage.install(world,actors,at)
		var person := Sprite2D.new()
		person.texture = atlas
		person.region_enabled = true
		person.region_rect = Rect2(0,0,64,64)
		person.centered = false
		person.offset = Vector2(-32,-60)
		person.position = at + [stage.SPEAKER_OFFSET,Vector2(0,-40),Vector2(15,-88)][index]
		actors.add_child(person)
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://work/proofs")
	root.get_texture().get_image().save_png("res://work/proofs/stage-layers.png")
	print("STAGE_PREVIEW_SAVED")
	quit()
