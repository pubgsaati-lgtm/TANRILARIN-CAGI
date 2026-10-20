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
	check(game.life.get("social_life")!=null,"social service exists")
	if game.life.get("social_life")!=null:
		var first = game.villagers[0]
		var second = game.villagers[1]
		first.position = Vector2(1300,1000)
		second.position = first.position+Vector2(20,0)
		for person in [first,second]:
			person.visible = true
			person.data.inside = false
			person.data.dead = false
			person.move_mode = "market"
		check(game.life.social_life.encounter(first,second,1),"nearby social encounter")
		var bond: int = game.life.social_life.affinity(first.data,second.data)
		check(bond!=0,"social relation changes")
		check(not game.life.social_life.encounter(first,second,1),"daily pair deduplication")
		check(game.life.social_life.affinity(second.data,first.data)==bond,"mutual relation")
		second.position = Vector2.ZERO
		check(not game.life.social_life.encounter(first,second,2),"no distant friendship farming")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SocialLifeTest PASS")
	quit(0 if failures.is_empty() else 1)
