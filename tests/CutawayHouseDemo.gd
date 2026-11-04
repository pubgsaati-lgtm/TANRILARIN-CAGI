extends SceneTree
var game
var current := 1
var night_key := false
func _initialize(): call_deferred("run")
func run():
	game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.home_owned = true
	game._v07_enter_home()
	choose(1)
	var help := Label.new()
	help.text = "AHŞAP EV · F6: gündüz/gece · E: kapı / eşya · WASD: yürü"
	help.position = Vector2(24,35)
	help.z_index = 100
	game.add_child(help)
	if "--capture" in OS.get_cmdline_user_args():
		await create_timer(1).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/cutaway-day.png")
		var owner: Dictionary = game.life.state.data.properties[game.life.home_id]
		for door in owner.floor_doors["0"]: owner.floor_doors["0"][door] = true
		game.v07_home.queue_redraw()
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/cutaway-open.png")
		game.minute = 0
		game.v07_home.queue_redraw()
		await create_timer(1).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/cutaway-night.png")
		quit()
func choose(number: int):
	current = number
	var property: Dictionary = game.life.state.data.properties[game.life.home_id]
	property.erase("floorplan")
	property.ready_preset = "cutaway_demo"
	property.building_kind = "house"
	property.owners = [-1]
	load("res://scripts/life/FloorplanRooms.gd").install(property,property.ready_preset)
	game.v07_home.configure(property.layout,false)
	game.minute = 720
	game.v07_home.queue_redraw()
func _process(_delta: float) -> bool:
	if game==null: return false
	var pressed: bool = Input.is_physical_key_pressed(KEY_F6)
	if pressed and not night_key:
		game.minute = 0 if game.minute>360 else 720
		game.v07_home.queue_redraw()
	night_key = pressed
	return false
