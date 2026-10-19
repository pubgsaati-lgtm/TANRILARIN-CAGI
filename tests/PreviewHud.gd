extends SceneTree

func _initialize() -> void:
	call_deferred("run")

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
	game.voice_enabled = false
	game.selected = game.villagers[0]
	game._update_all_ui()
	game.info_toast.visible = false
	await capture("hud-overview")
	game._toggle_hud_settings()
	await capture("hud-management")
	game._toggle_hud_settings()
	game._open_v07(0)
	await capture("hud-book")
	game._close_v07()
	game._open_v07(2)
	await capture("hud-spells")
	game._close_v07()
	for index in range(3):
		game.villagers[index].data.follower = true
		game.villagers[index].data.loyalty = 100
	game._open_v08()
	game.v08_panel.tabs.current_tab = 5
	var panel = game.v08_panel.content_view
	panel.category.select(1)
	panel.refresh(true)
	panel.results.select(1)
	panel.choose(1)
	await capture("hud-catalog")
	game.v08_panel.tabs.get_current_tab_control().scroll_vertical = 1000
	await capture("hud-catalog-bottom")
	game._v08_action("close",{})
	game.player_hp = 23
	game.stamina = 18
	game.omens.runner.state = {"status":"performing","definition":{"name":"Mumların Çağrısı","steps":[{"type":"light_candles"}]},"index":0,"participants":[0],"sacrifices":[],"place":"forest","due":0.0}
	game._update_all_ui()
	game._toast("Müritler tören alanında seni bekliyor.")
	await capture("hud-ritual")
	game.queue_free()
	await process_frame
	quit(0)
