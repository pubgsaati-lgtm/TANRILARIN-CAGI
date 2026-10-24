extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.minute = 18*60
	game.climate.rain = 0
	game.climate.snowfall = 0
	game.climate.wind = 0
	var npc = game.villagers[0]
	npc.data.inside = false
	npc.visible = true
	npc.data.dead = false
	game.player.position = Vector2(1280,800)
	npc.position = Vector2(1280,960)
	npc.go_to(Vector2(1280,880),"listening")
	game.sermon_step = 0
	game.pending_audience.append(npc)
	npc.data.sermon_delay = 0
	game._update_routines()
	if npc.move_mode!="listening":
		push_error("Routine stole a pending sermon listener")
		quit(1)
		return
	for i in range(600):
		npc.simulation_paused = false
		npc._process(0.05)
		game._v07_arrivals(0.05)
		if game.audience.has(npc): break
	if not game.audience.has(npc):
		push_error("Listener failed to arrive by walking")
		quit(1)
		return
	game.queue_free()
	await process_frame
	print("SermonArrivalRoutineTest PASS")
	quit(0)
