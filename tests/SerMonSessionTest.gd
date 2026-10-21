extends SceneTree
## Multi-turn sermons wait for the player's finish action; old dialogue systems remain.
const GAME := preload("res://scripts/Game.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.sermon_step = 0
	game.sermon_count = 1
	game.free_sermon_input.text = "Birlikte çalışalım; köyümüze yardım edelim."
	game._show_sermon_choices()
	if not game.sermon_finish_button.visible:
		push_error("MANUAL SERMON END BUTTON IS HIDDEN")
		quit(1)
		return
	game._choose_free_sermon()
	if game.sermon_step != 1 or game.sermon_speech_count != 1:
		push_error("SERMON FINISHED AUTOMATICALLY AFTER FIRST SPEECH")
		quit(1)
		return
	game._end_sermon_by_player()
	if game.sermon_step != -1 or game.sermon_finish_button.visible:
		push_error("MANUAL SERMON END DID NOT RELEASE SESSION")
		quit(1)
		return
	game.queue_free()
	await process_frame
	print("SerMonSessionTest PASS")
	quit(0)
