extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	game.life.set_process(false)
	game.life.journey.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers:
		person.set_process(false)
		person.visible = false
	var life = game.life
	game.cult_created = true
	game.minute = 12*60
	life.doctrine.rule("Gündüz yemek yasağı","fasting",true,6,18,"","food.bread")
	game.books.append({"id":988,"title":"İlk öğreti","pages":["Yemek kuralı"],"copies":1})
	check(life.doctrine.archive_book(988).ok,"archive original food rule")
	var observer = game.villagers[1]
	observer.data.read_books = {"988":true}
	check(life.dialogue.known_contradiction(observer.data).is_empty(),"unchanged rule no contradiction")
	game.player.position = Vector2(1250,1500)
	check(life.journey.begin().ok,"begin actual journey")
	observer.position = game.player.position+Vector2(25,0)
	observer.visible = true
	observer.data.inside = false
	observer.move_mode = "idle"
	life.exploration.clue("cave_map")
	life.journey.data().x = 1400
	life.journey.data().y = 400
	check(life.exploration.enter_cave().ok,"enter cave far from village")
	life.needs.initialize()
	life.state.data.needs.player.hunger = 70
	game.omens.rules.set_amount("food.bread",3)
	var history: int = life.doctrine.data().history.size()
	check(life.needs.consume("food.bread").ok,"bread consumed inside cave")
	check(life.doctrine.data().history.size()==history,"village NPC cannot witness cave meal")
	life.exploration.exit_cave()
	life.journey.data().x = 300
	life.journey.data().y = 900
	check(life.journey.arrive("karakuyu").ok,"return physically to village")
	observer.position = game.player.position+Vector2(25,0)
	life.needs.consume("food.bread")
	check(life.doctrine.data().history.size()==history+1,"same NPC can witness actual village meal")
	check(life.doctrine.rule("Gündüz yemek yasağı","fasting",true,6,18,"rule_1","food.cooked_fish").ok,"change only food filter")
	check(not life.dialogue.known_contradiction(observer.data).is_empty(),"reader questions changed food filter")
	check(life.dialogue.known_contradiction({"read_books":{}}).is_empty(),"unread book gives no secret knowledge")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("FaithBoundaryTest PASS")
	quit(0 if failures.is_empty() else 1)
