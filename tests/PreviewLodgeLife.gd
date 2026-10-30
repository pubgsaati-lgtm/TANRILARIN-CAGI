extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size=Vector2i(1440,900)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	assert(load("res://tools/ConversationPlaytest.gd").prepare(game))
	game.life.state.data.properties[game.life.home_id].building_kind="dergah"
	var panel=game.life.conversation_panel
	game.villagers[0].data.life_hunger=70
	game.life.lodge.offer_private()
	panel.tabs.current_tab=3
	panel.refresh()
	for frame in range(12): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/lodge-life.png")
	assert(game.life.lodge.accept_private(0).ok)
	panel.open_chat()
	for frame in range(12): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/lodge-private.png")
	game.free()
	print("PreviewLodgeLife PASS")
	quit()
