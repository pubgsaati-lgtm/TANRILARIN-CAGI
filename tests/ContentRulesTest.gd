extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not ResourceLoader.exists("res://scripts/content/ContentRules.gd"):
		push_error("Content rules missing")
		quit(1)
		return
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var catalog = load("res://scripts/content/ContentCatalog.gd").new()
	assert(catalog.load_directory("res://content"))
	var rules = load("res://scripts/content/ContentRules.gd").new()
	rules.setup(game,catalog)
	game.coins = 5
	game.wood = 0
	assert(not rules.pay([{"resource":"coins","amount":2},{"resource":"wood","amount":1}]))
	assert(game.coins == 5)
	assert(not rules.pay([{"resource":"coins","amount":3},{"resource":"coins","amount":3}]))
	assert(not rules.pay([{"resource":"coins","amount":-1}]))
	assert(not rules.pay([{"resource":"coins","amount":1.5}]))
	assert(rules.pay([{"resource":"coins","amount":2}]))
	assert(game.coins == 3)
	assert(not rules.validate_conditions([{"type":"place","value":"shrine"}],{"place":"forest"}).ok)
	assert(not rules.validate_conditions([{"type":"participants","min":2}],{"participants":[0]}).ok)
	assert(not rules.apply_effects([{"type":"resource","resource":"coins","amount":5},{"type":"invalid"}],{}))
	assert(game.coins == 3)
	assert(rules.apply_effects([{"type":"resource","resource":"core.wax","amount":4}],{}))
	assert(rules.amount("core.wax") == 4)
	assert(rules.pay([{"resource":"core.wax","amount":2}]))
	assert(rules.amount("core.wax") == 2)
	assert(game.omens.catalog.load_pack({"schema_version":1,"pack_id":"guard","entries":[{"id":"guard.spell","category":"spell","name":"Alan testi","description":"","costs":[{"resource":"coins","amount":1}],"conditions":[{"type":"place","value":"forest"}],"effects":[]}]},"test"))
	game.player.position = Vector2(100,100)
	assert(not game.omens.use_content("guard.spell",{"place":"forest","participants":[]}),"UI place must not spoof actual location")
	assert(game.coins == 3)
	game.villagers[0].data.follower = true
	game.villagers[0].data.trust = 20
	assert(rules.apply_effects([{"type":"memory","text":"Birinci işaret","amount":2},{"type":"memory","text":"İkinci işaret","amount":3}],{"id":"multi-memory"}))
	assert(game.villagers[0].data.trust == 25,"Each memory effect in a list must apply")
	assert(not rules.validate_conditions([{"type":"hour","min":20,"max":5}],{}).ok)
	assert(not rules.validate_conditions([{"type":"season","value":"Kış" if game._season() != "Kış" else "Yaz"}],{}).ok)
	game.climate.rain = 0.8
	assert(not rules.validate_conditions([{"type":"weather","axis":"rain","min":0,"max":0.2}],{}).ok)
	game.queue_free()
	await process_frame
	print("ContentRulesTest PASS")
	quit(0)
