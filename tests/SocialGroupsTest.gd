extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	life.community.enable()
	life.social_groups.initialize()
	var success: bool = game.villagers[0].data.social_links.get("karakuyu:1","")=="family"
	for identifier in [0,1]:
		var person: Dictionary = game.villagers[identifier].data
		person.follower = true
		person.loyalty = 10
		person.doubt = 90
	life.social_groups.advance(life.state.now()+1440)
	success = success and life.community.data().groups.size()==1 and not game.villagers[0].data.follower
	success = success and life.social_groups.destination(game.villagers[0].data)!=Vector2.ZERO
	var snapshot: Dictionary = life.state.snapshot()
	life.social_groups.advance(life.state.now()+1440)
	success = success and snapshot==life.state.snapshot()
	game.free()
	if success: print("SocialGroupsTest PASS")
	else: push_error("Social links, split, movement or idempotency failed")
	quit(0 if success else 1)
