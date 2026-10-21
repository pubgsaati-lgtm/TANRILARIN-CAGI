extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(label: String) -> Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://.test-runs/"+label+".png")
	return image
func run() -> void:
	root.size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute("res://.test-runs")
	var room = load("res://scripts/visual/MaterialTestRoom.gd").new()
	root.add_child(room)
	await process_frame
	room.moving = false
	room.lamp.position = Vector2(400,330)
	var dry: Image = await capture("material-room-dry")
	room.wet = true
	room.update_material()
	var wet: Image = await capture("material-room-wet")
	assert(dry.get_pixel(480,510)!=wet.get_pixel(480,510),"Wet mask must change visible floor pixels")
	assert(dry.get_pixel(800,220)==wet.get_pixel(800,220),"Window mask must survive surface replacement")
	assert(dry.get_pixel(540,400)==wet.get_pixel(540,400),"Furniture must remain above replaced floor")
	room.lamp.position = Vector2(950,450)
	var moved: Image = await capture("material-room-light-moved")
	assert(wet.get_pixel(900,520)!=moved.get_pixel(900,520),"Actual moving PointLight2D must affect material")
	room.free()
	print("PreviewMaterialRoom PASS: visible floor response, moving light, preserved window and furniture")
	quit(0)
