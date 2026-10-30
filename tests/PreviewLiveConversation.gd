extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.coins = 200
	var launcher = load("res://tools/ToolkitPlaytest.gd")
	var id := "karakuyu.toolkit_ready_dergah_1"
	if not game.life.interiors.rooms.has(id):
		game.life.interiors.rooms[id] = []
	launcher.open_room(game,id)
	game.life.community.install("microphone")
	game.life.community.install("speaker")
	game.life.conversation_panel.open_chat()
	game.life.conversation.add_line("Sen","Merhaba. Bugün yardımlaşma ve merhamet üzerine konuşalım.")
	game.life.conversation.add_line("Önizleme","Bu satır yalnız arayüz testi içindir; gerçek bir NPC değildir.")
	game.life.conversation.data().pending = {"npc":0,"topic":game.life.conversation.topics["health"]}
	game.life.conversation_panel.refresh()
	for frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/live-conversation.png")
	game.life.conversation_panel.tabs.current_tab = 1
	for frame in range(3): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/live-equipment.png")
	game.life.conversation.end()
	game.life.conversation_panel.tabs.current_tab = 2
	for frame in range(3): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/live-summary.png")
	game.free()
	print("PreviewLiveConversation PASS")
	quit()
