extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=true
	game.life.voice.set_process(false)
	game.life.voice.stop()
	game._speak_sermon("Ses yolu denemesi.")
	if game.life.voice.pending.size()!=1:
		push_error("Legacy sermon bypasses effect voice queue"); game.free(); quit(1); return
	assert(game.life.voice.pending[0].mode=="normal")
	game.life.voice.configure("megaphone",50)
	var bus := AudioServer.get_bus_index("SermonBroadcast")
	assert(AudioServer.get_bus_effect(bus,2).drive>=0.5,"audible megaphone distortion")
	game.life.voice.configure("speaker",50)
	assert(AudioServer.get_bus_effect(bus,3).wet>=0.3,"audible room reverb")
	game.free()
	print("SermonAudioRouteTest PASS")
	quit()
