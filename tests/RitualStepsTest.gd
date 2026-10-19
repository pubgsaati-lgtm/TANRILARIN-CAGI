extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if not game.omens.has_method("start_content_ritual"):
		push_error("Ritual runner missing")
		game.queue_free()
		quit(1)
		return
	var omens = game.omens
	var runner = omens.runner
	game.minute = 480
	game.player.position = omens.site("forest")
	for index in range(3):
		var npc = game.villagers[index]
		npc.data.follower = true
		npc.data.loyalty = 90
		npc.data.inside = false
		npc.visible = true
		npc.position = game.player.position
	game.mana = 100
	omens.rules.inventory = {"core.chalk":3,"core.wax":6}
	assert(not omens.start_content_ritual("core.veil",{"place":"forest","hour":9,"participants":[0],"sacrifices":[1,1]}))
	assert(game.mana == 100)
	assert(omens.start_content_ritual("core.veil",{"place":"forest","hour":9,"participants":[0],"sacrifices":[1,2]}))
	assert(not runner.perform_step("draw_symbol"))
	game.minute = 540
	runner.advance(game._absolute_minutes())
	assert(runner.perform_step("gather"))
	assert(not runner.perform_step("light_candles"))
	assert(runner.perform_step("draw_symbol"))
	assert(runner.perform_step("light_candles"))
	assert(runner.perform_step("wait"))
	assert(not runner.perform_step("sacrifice"))
	game.minute += 10
	runner.advance(game._absolute_minutes())
	assert(not runner.perform_step("sacrifice"))
	var token: Dictionary = runner.confirmation()
	var bad: Dictionary = token.duplicate(true)
	bad["index"] = 0
	assert(not runner.perform_step("sacrifice",bad))
	game.villagers[2].position += Vector2(500,0)
	assert(not runner.perform_step("sacrifice",token))
	assert(not game.villagers[1].data.dead)
	game.villagers[2].position = game.player.position
	runner.state.roll = 0
	assert(runner.perform_step("sacrifice",token))
	assert(game.villagers[1].data.dead and game.villagers[2].data.dead)
	assert(not game.villagers[0].data.dead)
	assert(runner.state.status == "succeeded")
	assert(omens.rules.unlocked.get("core.secret",false))
	assert(not runner.perform_step("sacrifice",token))
	assert(not omens.reserved(game.villagers[0]))
	omens.ritual_ready = 0
	assert(omens.start_content_ritual("core.circle",{"place":"forest","hour":10,"participants":[0],"sacrifices":[]}))
	var remaining_mana: int = game.mana
	game.minute = 600
	runner.advance(game._absolute_minutes())
	assert(runner.perform_step("gather"))
	game.player.position += Vector2(500,0)
	runner.advance(game._absolute_minutes())
	assert(runner.state.status == "failed")
	assert(game.mana == remaining_mana)
	assert(not omens.reserved(game.villagers[0]))
	game.queue_free()
	await process_frame
	print("RitualStepsTest PASS")
	quit(0)
