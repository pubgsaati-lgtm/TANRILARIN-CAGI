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
	help.text = "EV DENEMESİ · F1–F5: ev seç · F6: gündüz/gece · E: kapı/merdiven · WASD: yürü"
	help.position = Vector2(24,35)
	help.z_index = 100
	game.add_child(help)
	if "--capture" in OS.get_cmdline_user_args():
		await create_timer(1).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/house-day.png")
		load("res://scripts/life/FloorplanRooms.gd").switch_floor(game.v07_home,1) if current>2 else false
		game.minute = 0
		game.v07_home.queue_redraw()
		await create_timer(1).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/house-night-balcony.png")
		quit()
func choose(number: int):
	current = number
	var property: Dictionary = game.life.state.data.properties[game.life.home_id]
	property.erase("floorplan")
	property.ready_preset = "anatolian_"+str(number)
	property.building_kind = "house"
	property.owners = [-1]
	load("res://scripts/life/FloorplanRooms.gd").install(property,property.ready_preset)
	game.v07_home.configure(property.layout,false)
	game.minute = 720
	game.v07_home.queue_redraw()
func _process(_delta: float) -> bool:
	if game==null: return false
	for n in range(5):
		if Input.is_physical_key_pressed(KEY_F1+n) and current!=n+1: choose(n+1)
	var pressed: bool = Input.is_physical_key_pressed(KEY_F6)
	if pressed and not night_key:
		game.minute = 0 if game.minute>360 else 720
		game.v07_home.queue_redraw()
	night_key = pressed
	return false
