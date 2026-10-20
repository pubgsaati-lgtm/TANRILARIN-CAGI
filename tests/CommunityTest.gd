extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, caption: String) -> void:
	if not value: failures.append(caption)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.life.get("community") != null,"community service exists")
	if game.life.get("community") != null:
		var life = game.life
		var community = life.community
		community.initialize()
		check(game.villagers.any(func(person): return person.data.employment == "unemployed"),"not everyone has a job")
		game.coins = 500
		game.home_owned = true
		game._v07_install_home()
		game.player.position = game.home_pos+Vector2(0,30)
		game._v07_enter_home()
		check(community.install("microphone").ok,"install microphone")
		check(community.install("speaker").ok,"install door speaker")
		check(community.install("workshop").ok,"install workshop")
		check(community.design("robe","bordeaux","gold","star").ok == game.cult_created,"design requires cult")
		game.cult_created = true
		check(community.design("robe_trousers","bordeaux","gold","star").ok,"save uniform recipe")
		game.omens.rules.set_amount("goods.cloth",10)
		game.omens.rules.set_amount("goods.dye",10)
		check(community.produce(2).ok,"uniform production starts")
		check(not community.produce(2).ok,"single production queue")
		community.advance(life.state.now()+120)
		check(community.data().uniform_stock == 2,"uniform completed")
		var member = game.villagers[0]
		member.data.follower = true
		member.data.loyalty = 90
		check(community.distribute(0).ok,"uniform distribution")
		check(member.data.has("uniform"),"uniform persists on NPC")
		check(community.schedule("23:00",1,"sohbet",life.home_id,false).ok,"explicit clock meeting")
		check(not community.schedule("25:99",1,"sohbet",life.home_id,false).ok,"reject invalid clock")
		check(community.broadcast("Şifa isteyen gelsin", "speaker",50).ok,"indoor broadcast")
		check(game.life.voice.get("player") != null,"filtered audio player exists")
		var saved: Dictionary = life.state.snapshot()
		check(life.state.restore(saved).is_empty(),"community save roundtrip")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("CommunityTest PASS")
	quit(0 if failures.is_empty() else 1)
