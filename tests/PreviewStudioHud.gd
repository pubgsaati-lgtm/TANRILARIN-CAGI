extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+filename+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.info_toast.hide()
	game.life.open("properties")
	await capture("polished-properties")
	game.life.close()
	game._open_v08()
	var content = game.v08_panel.content_view
	game.v08_panel.tabs.current_tab = game.v08_panel.tabs.get_tab_count()-1
	content.selected_id = "core.shrine"
	content.show_detail()
	await capture("polished-prophecy")
	game._v08_action("close",{})
	game.coins = 500
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var parser := JSON.new()
	parser.parse(FileAccess.get_file_as_string("res://.test-runs/studio-template.json"))
	game.life.interiors.rooms[game.life.home_id] = parser.data
	game.v07_home.configure([],false)
	game.v07_home.fire_lit = true
	await capture("studio-room-lit")
	game.v07_home.fire_lit = false
	await capture("studio-room-unlit")
	game.free()
	quit()
