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
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.minute = 18*60+5
	life.state.data.meetings.clear()
	var property: Dictionary = life.state.data.properties[life.home_id]
	property.building_kind = "mescit"
	property.public_access = true
	var room = game.v07_home
	room.furniture.clear()
	room.furniture.append({"type":7,"studio_id":"test_mat","asset":"res://assets/seccade.png","x":640.0,"y":450.0,"width":80.0,"height":80.0,"collision":{"width":80,"height":80},"angle":0.0,"z":0,"solid":false})
	room.actor_position = Vector2(800,450)
	room.guest_frame.clear()
	room.guest_positions.clear()
	var prayer = life.personal_prayer
	var person = game.villagers[0]
	person.set_physics_process(false)
	person.data.life_statuses = {}
	person.data.age = 30
	person.data.gender = "male"
	person.data.believes_in_creator = true
	person.data.daily_purchase = int(life.state.now()/1440)
	person.data.erase("gathering_venue")
	person.data.inside = false
	person.move_mode = "routine"
	var before: Vector2 = person.position
	check(prayer.request_npc(person),"free believer can reserve public mat")
	check(person.position==before,"request never teleports NPC")
	check(prayer.npc_guests().is_empty(),"traveller is not projected inside before arrival")
	check(life.gatherings.reserved(int(person.data.id)),"normal daily routes respect individual visit")
	var mats: Array[Dictionary] = room.furniture.duplicate(true)
	room.furniture.clear()
	prayer.tick_npc()
	check(prayer.npc_visit.is_empty(),"removed mat cancels pending visit")
	room.furniture = mats
	prayer.dismiss_npc()
	check(prayer.request_npc(person),"restored mat permits a fresh visit")
	if not prayer.npc_visit.is_empty():
		person.position = life.gatherings.worship_door(prayer.npc_visit)
		prayer.tick_npc()
		check(prayer.npc_visit.get("stage")=="inside","physical door arrival admits NPC")
		check(not person.visible,"exterior body hidden only after admission")
		room._process(0.05)
		var feet: Vector2 = room.guest_positions.get(str(person.data.id),Vector2.ZERO)
		check(feet.distance_to(room.ENTRY)<=6,"interior guest starts at real door and walks")
		prayer.advance_npc(life.state.now(),life.state.now()+30)
		check(not prayer.data().rewarded.has(str(person.data.uid)),"travel time does not complete prayer")
		for index in range(160): room._process(0.05)
		feet = room.guest_positions.get(str(person.data.id),Vector2.ZERO)
		check(feet.distance_to(Vector2(640,450))<8,"NPC follows interior route to mat")
		prayer.advance_npc(life.state.now()+30,life.state.now()+60)
		check(not prayer.data().rewarded.has(str(person.data.uid)),"thirty minutes no longer completes prayer")
		prayer.advance_npc(life.state.now()+60,life.state.now()+90)
		check(prayer.data().rewarded.has(str(person.data.uid)),"arrived NPC completes sixty minute prayer")
		check(prayer.npc_visit.get("stage")=="exit","completed NPC walks out")
		for index in range(160): room._process(0.05)
		prayer.tick_npc()
		check(prayer.npc_visit.is_empty(),"NPC leaves after reaching interior door")
		check(person.visible,"exterior body restored at same door")
		check(not prayer.request_npc(person),"NPC completed daily visit does not reserve again")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PersonalPrayerNpcTest PASS")
	quit(0 if failures.is_empty() else 1)
