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
	game.player.set_physics_process(false)
	for person in game.villagers:
		person.set_process(false)
		person.visible = false
	var life = game.life
	game.cult_created = true
	life.doctrine.rule("Şiddet yok","violence",true)
	life.doctrine.rule("Hırsızlık yok","theft",true)
	game.player.position = Vector2(1250,900)
	var target = game.villagers[1]
	target.position = Vector2(1290,900)
	target.visible = true
	target.data.inside = false
	target.data.hp = 100
	target.move_mode = "idle"
	game._v07_hurt_npc(target,0,null)
	check(life.doctrine.data().seen.is_empty(),"zero damage produces no doctrine violation")
	game._v07_hurt_npc(target,5,null)
	check(life.doctrine.data().seen.size()==1,"actual hit reports violation")
	game._v07_hurt_npc(target,5,null)
	check(life.doctrine.data().seen.size()==1,"repeated hits not repeated punishment")
	game.conflict.disengage(target)
	target.data.attack_target = -1
	game.coins = 500
	game.wood = 100
	game.stone = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var shelf: Dictionary = {}
	for item in game.v07_home.furniture:
		if int(item.type)==6: shelf = item; break
	check(not shelf.is_empty(),"test room has actual shelf")
	var shelf_id: String = life.library.shelf_id(shelf)
	game.v07_home.actor_position = Vector2(shelf.x,shelf.y)+Vector2(0,55)
	game.books.append({"id":987,"title":"Kayıt","pages":["Bir sayfa"],"copies":1})
	var minted: Dictionary = life.library.mint(987)
	check(minted.ok,"physical copy minted")
	if minted.ok:
		check(life.library.deposit(minted.id,shelf_id).ok,"actual copy on shelf")
		life.state.data.properties[life.home_id].owners = [int(target.data.id)]
		target.data.gathering_venue = life.home_id
		# Indoor presence is authoritative; a stale exterior node/coordinate alone
		# must not become an omniscient witness. The guest is really in this room.
		game.v07_home.guest_frame = [{"id":int(target.data.id),"name":str(target.data.name),"x":game.v07_home.actor_position.x+25,"y":game.v07_home.actor_position.y}]
		game.v07_home.guest_positions[str(int(target.data.id))] = game.v07_home.actor_position+Vector2(25,0)
		check(not life.library.take(minted.id,false).ok,"unauthorized borrowing rejected")
		check(life.doctrine.data().seen.size()==1,"failed take emits no violation")
		check(life.library.take(minted.id,true).ok,"actual theft succeeds")
		check(life.doctrine.data().seen.size()==2,"actual stolen copy emits witnessed theft")
		check(not life.library.take(minted.id,true).ok and life.doctrine.data().seen.size()==2,"no duplicate theft event")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("DoctrineHooksTest PASS")
	quit(0 if failures.is_empty() else 1)
