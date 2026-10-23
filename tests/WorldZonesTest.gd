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
	var life = game.life
	check(life.get("zones")!=null,"zone service exists")
	if life.get("zones")!=null:
		var zones = life.zones
		check(zones.entries("karakuyu").size()>=7,"village has special zones")
		check(zones.center("karakuyu","meeting")==Vector2(1285,1075),"legacy meeting location preserved")
		var original: Dictionary = zones.config.duplicate(true)
		check(JSON.parse_string(JSON.stringify(zones.defaults()))==original,"safe built-in defaults match shipped zone file")
		var invalid: Dictionary = original.duplicate(true)
		invalid.regions.karakuyu.forest.width = -1
		check(not zones.install(invalid),"invalid zone rejected")
		check(zones.config==original,"last valid zones retained")
		game.player.position = zones.center("karakuyu","water")
		life.state.data.needs.player.thirst = 60
		check(zones.use("water").ok,"water use")
		check(life.state.data.needs.player.thirst<60,"water satisfies thirst")
		game.player.position = zones.center("karakuyu","forest")
		var wood: int = game.wood
		check(zones.use("forest").ok,"wood gathering")
		check(game.wood==wood+1,"resource enters player stock")
		check(not zones.use("forest").ok,"gathering cooldown prevents duplicate reward")
		game.player.position = zones.center("karakuyu","hunting")
		var meat: int = life.economy.count("food.raw_meat")
		check(zones.use("hunting").ok,"hunting produces food")
		check(life.economy.count("food.raw_meat")==meat+1,"real meat inventory")
		var last_grave: Vector2 = zones.grave_location("karakuyu",32)
		check(last_grave.x>=2600,"overflow cemetery expands into safe extension")
		var smaller: Dictionary = zones.config.duplicate(true)
		smaller.regions.karakuyu.cemetery.capacity = 16
		check(zones.install(smaller),"smaller cemetery capacity accepted")
		check(zones.grave_location("karakuyu",16).x>=2600,"configured cemetery capacity controls expansion")
		smaller.regions.karakuyu.worship.x = 1900
		check(zones.install(smaller),"separate worship site")
		life.career.data().contract = {"region":"karakuyu","venue":"square","accepted":life.state.now(),"missed":0,"paid":0}
		var meeting := {"venue":"square","region":"karakuyu","worship":"Sabah","starts_at":life.state.now()}
		game.player.position = life.worship.leader_position("square","karakuyu")
		check(life.worship.present(meeting),"worship uses its own edited location")
		check(not zones.permits_building("karakuyu",zones.center("karakuyu","cemetery")),"cemetery protected from building")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"resource stock and cooldown persist")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("WorldZonesTest PASS")
	quit(0 if failures.is_empty() else 1)
