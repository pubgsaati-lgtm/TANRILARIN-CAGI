extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var success: bool = game.v07_home.has_method("building_kind")
	if success:
		game._v07_install_home()
		game._v07_enter_home()
		for kind in ["house","village_house","mescit","dergah","tekke"]:
			game.life.state.data.properties[game.life.home_id].building_kind = kind
			game.v07_home.configure([],false)
			success = success and game.v07_home.walkable(Vector2(640,565)) and game.v07_home.walkable(Vector2(640,420))
			success = success and not game.v07_home.guest_route(Vector2(640,565),Vector2(640,300)).is_empty()
	game.free()
	if success: print("InteriorVariantsTest PASS")
	else: push_error("Five distinct playable interior plans required")
	quit(0 if success else 1)
