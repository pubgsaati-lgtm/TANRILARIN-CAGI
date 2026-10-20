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
	game.home_owned = true
	game.home_layout_started = true
	game.home_items = [{"type":0,"x":320.0,"y":250.0,"rotation":0}]
	var property: Dictionary = game.life.state.data.properties["karakuyu.founder_home"]
	property.owners = [-1]
	property.built = true
	property.erase("pantry_migrated")
	game._v07_enter_home()
	var items: Array = game.v07_home.snapshot()
	var count := 0
	for item in items:
		if int(item.type)==8: count += 1
	check(count==1,"legacy home gains pantry")
	check(items[0].type==0 and items[0].x==320,"old furniture preserved")
	game.v07_home.configure(items,false)
	check(game.v07_home.snapshot().size()==items.size(),"migration does not duplicate")
	game._save_game()
	game._load_game()
	check(game.life.state.data.properties["karakuyu.founder_home"].get("pantry_migrated",false),"migration marker persists")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PantryMigrationTest PASS")
	quit(0 if failures.is_empty() else 1)
