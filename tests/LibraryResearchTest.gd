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
	var life = game.life
	game.coins = 500
	game.wood = 100
	game.stone = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var room = game.v07_home
	var shelf: Dictionary
	for item in room.furniture:
		if int(item.type)==6: shelf = item; break
	var shelf_id: String = life.library.shelf_id(shelf)
	room.actor_position = Vector2(shelf.x,shelf.y)+Vector2(0,55)
	game.books.append({"id":987,"title":"Şifa Denemesi","pages":["İlahi şifa üzerine ilk sayfa.","İkinci sayfa: dayanışma ve emek."],"copies":2})
	var minted: Dictionary = life.library.mint(987)
	check(minted.ok,"printed copy becomes physical book")
	check(int(game.books[-1].copies)==1,"mint consumes exactly one printed copy")
	check(life.library.deposit(minted.id,shelf_id).ok,"deposit on nearby shelf")
	check(life.library.shelf_count(life.home_id,shelf_id)==1,"shelf holds one instance")
	check(not life.library.deposit(minted.id,shelf_id).ok,"cannot duplicate deposit")
	check(life.library.take(minted.id).ok,"take actual copy")
	check(not life.library.take(minted.id).ok,"cannot take twice")
	check(life.library.read_page(minted.id,1).ok,"read physical page")
	life.open("reader",{"copy":minted.id})
	await process_frame
	life.close()
	var property: Dictionary = life.state.data.properties[life.home_id]
	check(life.library.deposit(minted.id,shelf_id).ok,"return own book")
	property.owners = [0]
	check(not life.library.take(minted.id).ok,"borrowing requires permission")
	property.library_lending = true
	check(life.library.take(minted.id).ok,"explicit lending permission")
	check(life.library.data().copies[minted.id].borrowed,"loan tracked")
	check(life.library.deposit(minted.id,shelf_id).ok,"return borrowed copy to origin")
	check(life.library.take(minted.id,true).ok,"explicit theft")
	check(life.library.data().copies[minted.id].stolen,"theft provenance retained")
	property.owners = [-1]
	property.burn_until = life.state.now()+60
	var danger_time: float = life.state.now()
	check(life.library.spend(30)==0 and life.state.now()==danger_time,"danger stops time passing")
	property.erase("burn_until")
	check(life.library.data().pages[minted.id]==1,"bookmark saved")
	check(life.arcane.definitions.size()==100,"100 effect and target-rule combinations")
	check(life.arcane.data().hints.size()==1,"book reveals one clue only")
	check(life.arcane.data().learned.is_empty(),"reading does not grant mastery")
	check(life.hidden_rooms.build(shelf_id).ok,"paid room addition")
	var parent: String = life.home_id
	check(life.hidden_rooms.traverse(shelf_id).ok,"bookshelf secret passage")
	check(life.home_id==parent+".ritual","separate room identity")
	check(not life.properties.at_property(life.home_id),"secret room not a public outdoor entrance")
	room.configure([{"type":3,"x":640.0,"y":320.0,"rotation":0}],false)
	room.actor_position = Vector2(640,380)
	game.omens.rules.set_amount("core.wax",20)
	var identifier: String = life.arcane.data().hints[0]
	check(life.arcane.study(identifier,300).ok,"five hours of study progresses")
	check(identifier not in life.arcane.data().learned,"five hours is not automatic mastery")
	game.life.state.data.needs.player.hunger = 0
	game.life.state.data.needs.player.thirst = 0
	check(life.arcane.study(identifier,60).ok,"finish remaining research")
	check(identifier in life.arcane.data().learned,"mastery after requirements")
	life.open("research")
	await process_frame
	life.close()
	life.capture_home()
	var snapshot: Dictionary = life.state.snapshot()
	var restored = load("res://scripts/life/LifeState.gd").new()
	check(restored.restore(snapshot).is_empty(),"library room and research save validates")
	snapshot.living.library.copies[minted.id].pages = 45
	check(not restored.restore(snapshot).is_empty(),"malformed library rejected")
	check(life.hidden_rooms.traverse().ok and life.home_id==parent,"return to parent room")
	room.actor_position = Vector2(1050,550)
	check(not life.hidden_rooms.traverse(shelf_id).ok,"remote passage denied")
	game.inside_home = false
	game.v07_home.hide()
	var target = game.villagers[0]
	target.visible = true
	target.move_mode = "idle"
	target.position = game.player.position+Vector2(20,0)
	target.data.follower = true
	target.data.hostility = 100
	life.state.data.known_people[str(target.data.uid)] = true
	for spell in life.arcane.definitions:
		target.data.hostility = 100
		life.arcane.data().learned.append(spell)
		game.mana = 100
		game.omens.rules.set_amount("core.wax",100)
		check(life.arcane.cast(spell,int(target.data.id)).ok,"cast defined spell "+spell)
		var remaining: int = game.mana
		check(not life.arcane.cast(spell,int(target.data.id)).ok and game.mana==remaining,"cooldown prevents duplicate cost "+spell)
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LibraryResearchTest PASS")
	quit(0 if failures.is_empty() else 1)
