extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if not game.omens.has_method("save_recipe"):
		push_error("Content save and recipes missing")
		game.queue_free()
		quit(1)
		return
	var omens = game.omens
	var recipe: String = omens.save_recipe("Benim Ayinim",omens.catalog.get_entry("core.circle"))
	assert(not recipe.is_empty())
	omens.rules.inventory = {"core.wax":7,"food.raw_meat":2}
	omens.rules.unlocked = {"core.secret":true}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(omens.snapshot()))
	omens.restore(saved)
	assert(omens.recipes[recipe].name == "Benim Ayinim")
	assert(omens.rules.amount("core.wax") == 7)
	assert(omens.rules.amount("food.raw_meat") == 2)
	assert(omens.rules.unlocked.get("core.secret",false))
	game._save_game()
	omens.rules.inventory.clear()
	game._load_game()
	assert(omens.rules.amount("core.wax") == 7)
	assert(omens.rules.amount("food.raw_meat") == 2)
	assert(omens.delete_recipe(recipe))
	assert(not omens.recipes.has(recipe))
	game.climate.rain = 0.0
	omens.restore({"prophecy":{"id":1,"kind":"rain","status":"pending","deadline":game._absolute_minutes()+500}})
	assert(omens.prophecy.status == "pending")
	game.climate.rain = 0.8
	omens.advance(game._absolute_minutes())
	assert(omens.prophecy.status == "fulfilled")
	omens.restore({"content":{"schema_version":1,"inventory":{"core.wax":-4},"runner":{"status":"performing","index":"bad"}}})
	assert(omens.rules.amount("core.wax") == 0)
	assert(not omens.runner.active())
	omens.restore({"prophecy":{"id":1,"kind":"rain","status":"pending","deadline":game._absolute_minutes()+500,"definition":[]}})
	assert(omens.prophecy.is_empty(),"Malformed prophecy definition must be rejected")
	game.queue_free()
	await process_frame
	print("ContentSaveTest PASS")
	quit(0)
