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
	# Every additional speech stays in the same session, and no script
	# can farm more than twelve points of trust from one NPC per session.
	var npc = game.villagers[0]
	npc.data.inside = false
	npc.visible = true
	npc.data.dead = false
	npc.move_mode = "listening"
	npc.position = game.player.position+Vector2(50,10)
	game.audience.append(npc)
	var original_trust: int = int(npc.data.get("trust",0))
	for index in range(5):
		game.free_sermon_input.text = "Birlikte çalışalım ve yardım edelim; merhamet gösterelim. "+str(index)
		game._choose_free_sermon()
	if int(npc.data.get("trust",0))>original_trust+12:
		push_error("SESSION TRUST CAP BYPASSED")
		quit(1)
		return
	if game.sermon_step < 2:
		push_error("MULTI-TURN SERMON DID NOT CONTINUE")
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
