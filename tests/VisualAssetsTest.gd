extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var script = load("res://scripts/life/VisualAssets.gd")
	if script==null:
		push_error("Visual asset service missing")
		quit(1)
		return
	var visuals = script.new()
	assert(not visuals.valid_reference({"path":"res://../secret.png"}))
	assert(not visuals.valid_reference({"path":"user://secret.png"}))
	assert(visuals.valid_reference({"path":"res://assets/objects/tree_0.png"}))
	assert(visuals.texture_for("room.house")!=null)
	assert(visuals.texture_for("furniture.0")!=null)
	visuals.entries["test.embedded"] = {"icon":{"png":Marshalls.raw_to_base64(FileAccess.get_file_as_bytes("res://assets/objects/tree_0.png"))}}
	assert(visuals.texture_for("test.embedded","icon")!=null)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.life.visuals.entries["food.bread"] = {"world":{"path":"res://assets/objects/tree_0.png"}}
	game.omens.rules.set_amount("food.bread",1)
	game.v07_home.actor_position = Vector2(500,550)
	assert(game.life.visual_props.place("food.bread").ok)
	assert(game.life.economy.count("food.bread")==0)
	assert(game.life.state.restore(game.life.state.snapshot()).is_empty())
	game.v07_home.actor_position = Vector2(555,550)
	assert(game.life.visual_props.pickup())
	assert(not game.life.visual_props.pickup())
	assert(game.life.economy.count("food.bread")==1)
	game.free()
	print("VisualAssetsTest PASS")
	quit()
