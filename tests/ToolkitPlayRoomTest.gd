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
	var item: Dictionary = {"id":"stair_json","asset":"res://assets/packs/multiroom/stairs.png","behavior":"stair","target_floor":1,"x":500,"y":300,"width":100,"height":100,"angle":0,"z":0,"flip_x":false,"flip_y":false,"solid":false,"collision":{"width":20,"height":20}}
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(item))
	var ok: bool = game.life.interiors.valid(parsed)
	parsed.target_floor=1.5
	ok = ok and not game.life.interiors.valid(parsed)
	ok = ok and not launcher.open_room(game,"missing")
	ok = ok and launcher.open_room(game,identifier)
	ok = ok and game.inside_home and game.v07_home.visible and game.life.home_id==identifier
	ok = ok and game.life.state.data.properties[identifier].owners==[-1]
	game.life.state.data.properties[identifier].building_kind = "dergah"
	ok = ok and game.v07_home.studio_authored() and game.v07_home.interior_walls().is_empty()
	var controls=preload("res://tools/LodgeTestControls.gd").new()
	controls.game=game
	game.add_child(controls)
	controls.settings={"weather":"auto"}
	controls.set_panel_weather("snow")
	controls._process(0.01)
	ok = ok and game.climate.snowfall==1.0 and game.climate.rain==0.0
	controls.set_panel_weather("clear")
	controls._process(0.01)
	ok = ok and game.climate.snowfall==0.0 and game.climate.fog==0.0
	controls.set_panel_hour(12)
	ok = ok and is_equal_approx(float(game.minute),720.0)
	game._v07_home_action("exit",{})
	ok = ok and not game.inside_home
	game.free()
	if ok: print("ToolkitPlayRoomTest PASS")
	else: push_error("Toolkit preview must open the selected room and allow exit")
	quit(0 if ok else 1)
