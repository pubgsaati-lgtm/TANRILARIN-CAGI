extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 100
	var life = game.life
	var property: Dictionary = life.state.data.properties["karakuyu.home_4"]
	life.state.data.properties["karakuyu.spare"].owners = [4]
	game.player.position = Vector2(property.x,property.y)
	check(life.properties.purchase("karakuyu.home_4",false).ok,"empty house purchase")
	check(life.enter("karakuyu.home_4").ok,"enter empty house")
	check(game.v07_home.furniture.is_empty(),"empty purchase does not spawn free furniture")
	life.capture_home()
	check(life.housing.furnish("karakuyu.home_4").ok,"can upgrade after entering empty house")
	check(not life.housing.furnish("karakuyu.home_4").ok,"cannot repeatedly claim furniture")
	game.omens.rules.set_amount("food.raw_meat",2)
	game.fire_lit = true
	game.wood = 0
	check(not life.needs.cook("recipe.cooked_meat","karakuyu.home_4").ok,"cooking needs fuel")
	check(life.economy.count("food.raw_meat")==2,"failed cooking does not consume ingredients")
	game.wood = 2
	game.v07_home.configure([],false)
	check(not life.needs.cook("recipe.cooked_meat","karakuyu.home_4").ok,"fire flag alone cannot replace actual stove")
	check(game.wood==2,"missing stove does not consume fuel")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("HomeChoiceTest PASS")
	quit(0 if failures.is_empty() else 1)
