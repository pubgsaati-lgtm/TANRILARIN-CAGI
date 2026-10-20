extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if not game.omens.has_method("record_event"):
		push_error("Catalog prophecy integration missing")
		game.queue_free()
		quit(1)
		return
	var omens = game.omens
	for pair in [["core.brawl","brawl"],["core.join","follower_join"],["core.shrine","shrine_built"],["core.leave","follower_leave"]]:
		omens.restore({})
		game.fame = 20
		omens.record_event(pair[1],{},game._absolute_minutes(),false)
		assert(game.fame == 20)
		omens.proclaim(pair[0],1)
		assert(omens.prophecy.status == "pending")
		omens.record_event(pair[1],{},omens.prophecy.deadline,false)
		assert(game.fame == 25)
		omens.record_event(pair[1],{},omens.prophecy.deadline,false)
		assert(game.fame == 25)
		omens.restore({})
		omens.proclaim(pair[0],1)
		omens.record_event(pair[1],{},omens.prophecy.deadline+1,false)
		assert(omens.prophecy.status == "pending")
		omens.advance(omens.prophecy.deadline+1)
		assert(omens.prophecy.status == "explanation")
		omens.explain("admit")
		assert(omens.prophecy.status == "resolved")
	omens.restore({})
	game.fame = 20
	omens.proclaim("core.brawl",1)
	omens.record_event("brawl",{},game._absolute_minutes(),true)
	assert(game.fame == 22)
	omens.restore({})
	game.coins = 10
	omens.proclaim("core.wealth",1)
	game.coins = 29
	omens.advance(game._absolute_minutes())
	assert(omens.prophecy.status == "pending")
	game.coins = 30
	omens.advance(game._absolute_minutes())
	assert(omens.prophecy.status == "fulfilled")
	omens.restore({})
	game.villagers[0].data.attack_target = 1
	omens.proclaim("core.brawl",1)
	assert(omens.prophecy.is_empty(),"An ongoing fight cannot be foretold")
	game.conflict.stop(game.villagers[0])
	omens.restore({})
	game.meeting_built = true
	game.shrine_built = false
	game.wood = 100
	game.stone = 100
	omens.proclaim("core.shrine",1)
	game._build_shrine()
	assert(omens.prophecy.status == "fulfilled","Building hook must resolve prophecy")
	omens.restore({})
	game.villagers[0].data.follower = false
	game.villagers[0].data.interest = 80
	game.villagers[0].data.trust = 80
	game.villagers[0].data.doubt = 0
	game.visitor = game.villagers[0]
	omens.proclaim("core.join",1)
	game._choose_visitor(0)
	assert(omens.prophecy.status == "fulfilled","Join hook must resolve prophecy")
	omens.restore({})
	omens.proclaim("core.leave",1)
	game.villagers[0].position = game.player.position
	game.villagers[0].visible = true
	game.villagers[0].move_mode = "routine"
	game.life.state.data.known_people[str(game.villagers[0].data.uid)] = true
	game.society.action("expel",{"npc":0})
	assert(omens.prophecy.status == "fulfilled","Expulsion hook must resolve prophecy")
	game.queue_free()
	await process_frame
	print("ContentProphecyTest PASS")
	quit(0)
