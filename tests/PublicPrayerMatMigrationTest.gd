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
	game.coins = 500
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life = game.life
	var room = game.v07_home
	var property: Dictionary = life.state.data.properties[life.home_id]
	var previous: Array = room.snapshot()
	property.building_kind = "mescit"
	property.public_access = true
	room.configure(previous,false)
	var mats: Array = room.furniture.filter(func(item): return life.personal_prayer.is_mat(item))
	check(not mats.is_empty() and mats.size()<=4,"public mosque receives one to four actual usable mats")
	for authored in previous:
		check(room.furniture.any(func(item): return item.type==authored.type and item.x==authored.x and item.y==authored.y),"existing furniture preserved")
	for mat in mats:
		check(FileAccess.file_exists(mat.asset) and life.interiors.valid(mat),"new prayer mat uses real validated asset")
		var spot := Vector2(mat.x,mat.y)
		check(room.walkable(spot) and not room.guest_route(room.ENTRY,spot).is_empty(),"new mat has reachable walkable spot")
		room.actor_position = spot
		check(life.personal_prayer.start().ok,"visitor can use added mat")
		life.personal_prayer.cancel()
	life.capture_home()
	check(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty(),"migration saves successfully")
	room.furniture.assign(room.furniture.filter(func(item): return not life.personal_prayer.is_mat(item)))
	life.capture_home()
	room.configure(property.layout,false)
	check(not room.furniture.any(func(item): return life.personal_prayer.is_mat(item)),"intentionally deleted mats do not respawn")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PublicPrayerMatMigrationTest PASS")
	quit(0 if failures.is_empty() else 1)
