extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.sermon_step = 0
	game.free_sermon_input.text = "ALLAHUEKBERRRRRRRR"
	game.free_sermon_button.pressed.emit()
	var ok: bool = game.sermon_speech_count==1 and game.free_sermon_caption.text.contains("dinleyen yok")
	game.sermon_speech_count = 10
	game.free_sermon_input.text = "Merhamet"
	game.free_sermon_button.pressed.emit()
	ok = ok and game.sermon_speech_count==11 and not game.free_sermon_button.disabled
	game.free_sermon_input.text = "   "
	game.free_sermon_button.pressed.emit()
	ok = ok and game.sermon_speech_count==11 and game.free_sermon_caption.text.contains("yaz")
	game.free()
	if ok: print("SermonShortSpeechTest PASS")
	else: push_error("short speeches, unlimited session and inline feedback failed")
	quit(0 if ok else 1)
