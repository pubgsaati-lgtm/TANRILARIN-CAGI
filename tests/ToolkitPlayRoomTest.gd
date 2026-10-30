extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var launcher = load("res://tools/ToolkitPlaytest.gd")
	var identifier := "karakuyu.playtest_fixture"
	game.life.interiors.rooms[identifier] = []
	var ok: bool = not launcher.open_room(game,"missing")
	ok = ok and launcher.open_room(game,identifier)
	ok = ok and game.inside_home and game.v07_home.visible and game.life.home_id==identifier
	ok = ok and game.life.state.data.properties[identifier].owners==[-1]
	game.life.state.data.properties[identifier].building_kind = "dergah"
	ok = ok and game.v07_home.studio_authored() and game.v07_home.interior_walls().is_empty()
	game._v07_home_action("exit",{})
	ok = ok and not game.inside_home
	game.free()
	if ok: print("ToolkitPlayRoomTest PASS")
	else: push_error("Toolkit preview must open the selected room and allow exit")
	quit(0 if ok else 1)
