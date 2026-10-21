extends SceneTree
## Unknown identities must not leak into the Society picker after UI sync.
const GAME := preload("res://scripts/Game.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.v08_panel.sync(game.society,game.villagers)
	for npc in game.villagers:
		if game.life.requests.known(npc): continue
		for index in range(game.v08_panel.npc_choice.item_count):
			if game.v08_panel.npc_choice.get_item_id(index)==int(npc.data.id):
				push_error("UNKNOWN NPC DISCLOSED IN SOCIETY")
				game.queue_free()
				quit(1)
				return
	game.queue_free()
	await process_frame
	print("PrivacyAndSocialSmokeTest PASS")
	quit(0)
