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
	game.life.set_process(false)
	game.life.journey.set_process(false)
	var life = game.life
	var ex = life.exploration
	var room = preload("res://scripts/life/CaveInterior.gd")
	check(not ex.enter_cave().ok,"entry requires journey")
	game.player.position = Vector2(1250,1500)
	life.journey.begin()
	check(not ex.enter_cave().ok,"remote entry rejected")
	life.journey.data().x = ex.SITES.cave.x
	life.journey.data().y = ex.SITES.cave.y
	check(not ex.enter_cave().ok,"entry requires real clue")
	ex.clue("cave_map")
	life.journey.interact()
	check(ex.cave().inside,"E enters cave")
	check(not ex.choose("cave",4).ok,"seal cannot be used at entry")
	check(not life.journey.arrive("karakuyu").ok,"no village teleport from cave")
	for index in range(16): life.journey.step(Vector2.UP,0.1)
	check(ex.near("cave"),"walkable path from entrance reaches seal")
	check(not ex.exit_cave().ok,"remote exit blocked")
	var before := Vector2(ex.cave().x,ex.cave().y)
	game._save_game()
	ex.cave().inside = false
	game._load_game()
	check(ex.cave().inside and before==Vector2(ex.cave().x,ex.cave().y),"disk load restores interior and coordinates")
	check(ex.choose("cave",4).ok,"seal encounter works inside")
	check(not ex.choose("cave",4).ok,"reward cannot repeat")
	var hit := room.move(Vector2(520,350),Vector2(-500,0))
	check(hit.x>462 and room.walkable(hit),"pool stops movement without tunnelling")
	check(not room.walkable(Vector2(1000,350)),"rock pillar is solid")
	check(room.move(room.ENTRY,Vector2(0,300)).y<661,"outer walls stop movement")
	for index in range(35): life.journey.step(Vector2.DOWN,0.1)
	life.journey.interact()
	check(not ex.cave().inside,"E exits after walking back despite struck slowdown")
	check(Vector2(life.journey.data().x,life.journey.data().y)==ex.SITES.cave,"outside position retained")
	check(ex.enter_cave().ok,"completed cave can be revisited")
	var schema = preload("res://scripts/life/ExplorationSchema.gd")
	var old: Dictionary = ex.data().duplicate(true)
	old.erase("cave")
	check(schema.valid(old),"old exploration saves remain valid")
	var bad: Dictionary = ex.data().duplicate(true)
	bad.cave.x = NAN
	check(not schema.valid(bad),"nonfinite cave position rejected")
	bad.cave.x = 1000
	bad.cave.y = 350
	check(not schema.valid(bad),"save in rock rejected")
	check(life.state.restore(life.state.snapshot()).is_empty(),"whole state roundtrip")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("CaveInteriorTest PASS")
	quit(0 if failures.is_empty() else 1)
