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
	var person = game.villagers[0]
	game.life.state.data.known_people.clear()
	game.v08_panel.sync(game.society,game.villagers)
	check(game.v08_panel.npc_choice.item_count==0,"society hides strangers")
	check(game.v08_panel.person_buttons.role.disabled,"empty list cannot assign")
	check(game.life.operations.directory().is_empty(),"target directory hides strangers")
	person.position = game.player.position
	person.visible = true
	person.move_mode = "routine"
	person.data.follower = true
	game.society.ensure(person.data)
	person.data.role = "serbest"
	game.society.action("role",{"npc":0,"role":"vaiz"})
	check(person.data.role=="serbest","unknown follower cannot receive role")
	game.life.quick.person(0)
	check(not game.life.requests.known(person),"opening conversation does not introduce")
	check(game.life.requests.introduce(0).ok,"nearby introduction")
	check(game.life.requests.known(person),"introduction persisted")
	var saved: Dictionary = game.life.state.snapshot()
	check(game.life.state.restore(saved).is_empty(),"acquaintance save restores")
	check(game.life.requests.known(person),"identity survives load")
	game.v08_panel.sync(game.society,game.villagers)
	check(game.v08_panel.npc_choice.item_count==1,"only introduced person visible")
	game.society.action("role",{"npc":0,"role":"vaiz"})
	check(person.data.role=="vaiz","known nearby follower receives role")
	person.data.follower = false
	game.society.action("role",{"npc":0,"role":"katip"})
	check(person.data.role=="vaiz","independent person cannot receive role")
	person.position += Vector2(500,0)
	game.society.action("promise",{"npc":0})
	check(int(person.data.promise_due)<0,"remote promise blocked")
	game.life.quick.hide()
	game.life.calls.cancel()
	for other in game.villagers: other.visible = false
	person.visible = true
	person.position = game.player.position+Vector2(120,0)
	person.data.trust = 60
	game.life.state.data.known_people.clear()
	game.life.personality.tick()
	check(game.life.calls.queue.size()==1,"willing stranger initiates greeting")
	game.life.calls.advance(game.life.state.now())
	check(person.move_mode=="life_call","greeting requires walking")
	check(not game.life.requests.known(person),"approaching does not reveal identity")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("AcquaintanceTest PASS")
	quit(0 if failures.is_empty() else 1)
