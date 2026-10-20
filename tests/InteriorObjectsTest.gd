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
	var spec := {"id":"test_shelf","asset":"res://assets/packs/lodge-demo/kilim.png","x":640.0,"y":320.0,"width":130,"height":90,"angle":90,"z":2,"flip_x":true,"flip_y":false,"solid":true,"collision":{"width":100,"height":30},"behavior":"bookshelf"}
	check(life.interiors.valid(spec),"valid placement definition")
	life.interiors.rooms[life.home_id] = [spec]
	room.configure([],false)
	await process_frame
	check(room.furniture.size()==1 and int(room.furniture[0].type)==6,"PNG assigned actual shelf behavior")
	check(life.interiors.rect(room.furniture[0]).size.is_equal_approx(Vector2(30,100)),"rotated collision")
	room.actor_position = Vector2(640,380)
	game.books.append({"id":989,"title":"Raf testi","pages":["Bir fiziksel nüsha."],"copies":1})
	var minted: Dictionary = life.library.mint(989)
	check(life.library.deposit(minted.id,"test_shelf").ok,"studio shelf accepts physical copy")
	room.editing = true
	room.selected = 0
	room._remove_selected()
	check(room.furniture.size()==1,"populated shelf cannot be deleted")
	room.editing = false
	life.interiors.rooms[life.home_id][0].behavior = "decor"
	life.interiors.apply(room)
	check(int(room.furniture[0].type)==6,"populated shelf cannot change behavior")
	check(life.library.take(minted.id).ok,"protected shelf stays accessible")
	life.interiors.rooms[life.home_id][0].z = 3
	life.interiors.apply(room)
	check(int(room.furniture[0].type)==7,"empty shelf may change behavior")
	life.capture_home()
	check(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty(),"studio layout save validates")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("InteriorObjectsTest PASS")
	quit(0 if failures.is_empty() else 1)
