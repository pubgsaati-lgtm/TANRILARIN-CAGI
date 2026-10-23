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
	for person in game.villagers: person.set_process(false)
	game.minute = 600
	var visits = game.life.visits
	var room = visits.room
	for entry in [[3,"tailor","cabinet"],[6,"carpenter","cushion"],[5,"herbalist","mortar"]]:
		var id: String = "karakuyu.business_"+str(entry[0])
		var owner = game.villagers[int(entry[0])]
		owner.data.life_statuses.clear()
		owner.data.inside = false
		owner.move_mode = "work"
		owner.position = visits.door_point(visits.doors[id])
		game.player.position = owner.position
		check(visits.enter(id).ok,"actual "+str(entry[1])+" entrance")
		check(room.ready_style==str(entry[1]),"shop uses own preset")
		for y in range(370,556,5): check(room.walkable(Vector2(640,y)),"unobstructed entrance-to-keeper path in "+str(entry[1]))
		if entry[1]=="carpenter": check(not room.walkable(Vector2(290,430)),"carpenter desk blocks its actual position")
		room.actor_position = Vector2(640,390)
		check(visits.trade_access(id),"keeper reachable through actual furniture")
		room.queue_redraw()
		await process_frame
		await process_frame
		check(game.life.visuals.entries.has("studio:res://assets/packs/room-kit/"+str(entry[2])+".png"),"shop renderer paints its preset furniture "+str(entry[1]))
		visits.close()
		check(not game.inside_home,"shop exit restores outdoor control")
	var legacy: Dictionary = visits.doors["karakuyu.butcher"]
	room.open(legacy)
	check(not room.walkable(Vector2(640,390)),"legacy butcher retains counter collision")
	room.hide()
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("ReadyShopRoomTest PASS")
	quit(0 if failures.is_empty() else 1)
