extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func roundtrip(game) -> void:
	game._save_game()
	game._load_game()

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.minute = 480
	var omens = game.omens
	game.player.position = omens.site("forest")
	for index in range(3):
		var npc = game.villagers[index]
		npc.data.follower = true
		npc.data.loyalty = 100
		npc.data.inside = false
		npc.visible = true
		npc.position = game.player.position
	game.mana = 100
	game.coins = 20
	omens.rules.inventory = {"core.chalk":4,"core.wax":8}
	var definition: Dictionary = omens.catalog.get_entry("core.veil")
	definition.steps = [{"type":"gather"},{"type":"draw_symbol","costs":[{"resource":"core.chalk","amount":1}]},{"type":"light_candles","costs":[{"resource":"core.wax","amount":2}]},{"type":"sacrifice"},{"type":"wait","minutes":2}]
	definition.effects = [{"type":"resource","resource":"coins","amount":7}]
	var recipe: String = omens.save_recipe("Kalıcı ayin",definition)
	assert(omens.start_content_ritual(recipe,{"place":"forest","hour":9,"participants":[0],"sacrifices":[1,2]}))
	roundtrip(game)
	assert(game.mana == 95)
	game.minute = 540
	omens.runner.advance(game._absolute_minutes())
	assert(omens.runner.perform_step("gather"))
	roundtrip(game)
	assert(omens.reserved(game.villagers[0]))
	assert(omens.runner.perform_step("draw_symbol"))
	roundtrip(game)
	assert(omens.rules.amount("core.chalk") == 3)
	assert(omens.runner.perform_step("light_candles"))
	roundtrip(game)
	assert(omens.rules.amount("core.wax") == 6)
	var token: Dictionary = omens.runner.confirmation()
	assert(omens.runner.perform_step("sacrifice",token))
	assert(omens.runner.active())
	roundtrip(game)
	assert(omens.runner.active())
	assert(game.villagers[1].data.dead and game.villagers[2].data.dead)
	assert(not omens.runner.perform_step("sacrifice",token))
	assert(omens.runner.perform_step("wait"))
	assert(omens.delete_recipe(recipe))
	omens.runner.state.roll = 0
	roundtrip(game)
	game.minute += 2
	omens.runner.advance(game._absolute_minutes())
	assert(omens.runner.state.status == "succeeded")
	assert(game.coins == 27)
	roundtrip(game)
	omens.runner.advance(game._absolute_minutes())
	assert(game.coins == 27)
	var saved: Dictionary = omens.snapshot()
	saved.content.runner.status = "performing"
	saved.content.runner.index = 0
	saved.content.runner.sacrificed = true
	omens.restore(saved)
	assert(not omens.runner.active(),"Contradictory step/receipt must be rejected")
	game.queue_free()
	await process_frame
	print("RitualPersistenceTest PASS")
	quit(0)
