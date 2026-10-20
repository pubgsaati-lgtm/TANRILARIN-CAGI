extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var path := "res://scripts/life/WorldBlueprint.gd"
	check(FileAccess.file_exists(path),"blueprint module exists")
	if FileAccess.file_exists(path):
		var blueprint = load(path).new()
		check(blueprint.load_config("res://content/living/world.json"),"world config valid")
		var previous: Dictionary = blueprint.config.duplicate(true)
		var bad: Dictionary = previous.duplicate(true)
		bad.regions.sile.prayer_offset = 1000
		check(not blueprint.install(bad),"bad clock offset rejected")
		check(blueprint.config==previous,"failed import atomic")
		bad = previous.duplicate(true)
		bad.regions.sile.npcs = [{"id":0,"name":"Yeni","job":"Balıkçı","x":-10,"y":300}]
		check(not blueprint.install(bad),"out of bounds NPC rejected")
		var profile := {"id":0,"name":"Eski","job":"Çiftçi"}
		var changed: Dictionary = previous.duplicate(true)
		changed.regions.sile.npcs = [{"id":0,"name":"Yeni","job":"Balıkçı","x":600,"y":800}]
		check(blueprint.install(changed),"valid NPC design")
		blueprint.apply_profile("sile",profile)
		check(profile.name=="Yeni" and profile.home_x==600,"blueprint affects new NPC")
		var game = load("res://scripts/Game.gd").new()
		root.add_child(game)
		await process_frame
		game.set_process(false)
		var door: Vector2 = game.world.home_door(0)
		game.life.regions.capture_current()
		game.life.regions.load_region("karakuyu")
		check(game.world.home_door(0)==door,"saved home doorway does not drift on reload")
		game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("WorldBlueprintTest PASS")
	quit(0 if failures.is_empty() else 1)
