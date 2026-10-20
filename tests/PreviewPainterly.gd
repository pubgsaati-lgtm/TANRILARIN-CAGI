extends SceneTree
## Visual preview is opt-in and does not save player progress.
## Run with the graphical Godot binary, NOT --headless, after importing.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition: failures.append(label)

func capture(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var output := ProjectSettings.globalize_path("res://.test-runs/painterly-"+label+".png")
	var result := root.get_texture().get_image().save_png(output)
	if result != OK: failures.append("PNG capture failed: "+label)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.test-runs"))
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.player.set_physics_process(false)
	check(game.world.has_node("PainterlyLandscape"),"Missing landscape pass")
	game.coins = 2000
	game._v07_install_home()
	game.player.position = game.home_pos+Vector2(0,35)
	if game.world.player_cottage != null:
		check(game.world.player_cottage.has_method("_draw"),"Exterior scene missing")
	await capture("village-before")
	game.life.state.data.receipts["district_karakuyu"] = true
	game.life.districts.apply()
	await process_frame
	check(game.world.world_size.x >= 3328.0,"District did not expand")
	await capture("village-east")
	game._v07_enter_home()
	check(game.v07_home.visible,"Interior did not open")
	var root_path := "res://scripts/graphics/PainterlyInteriorPass.gd"
	check(ResourceLoader.exists(root_path),"Painterly interior pass missing")
	for kind in ["house","village_house","mescit","dergah","tekke"]:
		game.life.state.data.properties[game.life.home_id].building_kind = kind
		game.v07_home.configure(game.life.housing.basic_layout(),false)
		game.v07_home.set_fire_lit(true)
		check(game.v07_home.walkable(game.v07_home.ENTRY)==false or game.v07_home.ENTRY.distance_to(Vector2(640,565))<1.0,"Door state changed")
		await capture("interior-"+kind)
	game.queue_free()
	await process_frame
	for error in failures: push_error("VISUAL PREVIEW: "+error)
	if failures.is_empty(): print("PREVIEW PAINTERLY PASS: 2 landscape + 5 interiors rendered to .test-runs")
	quit(0 if failures.is_empty() else 1)
