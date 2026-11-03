extends SceneTree
var failures: Array = []
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.set_physics_process(false)
	game.voice_enabled=false
	for person in game.villagers: person.set_process(false)
	var life = game.life
	var worker = life.offscreen_village
	var profile: Dictionary = game.villagers[0].data
	profile.age=30
	profile.money=40
	profile.personal_stock={}
	profile.daily_purchase=-1
	var before: int = profile.money
	check(worker.shopping(profile,"karakuyu",12),"absent shopper obtains real bread")
	check(profile.money<before and profile.personal_stock.get("food.bread",0)==1,"bread costs real money")
	var after: int = profile.money
	check(not worker.shopping(profile,"karakuyu",12) and profile.money==after,"same daily receipt blocks duplicate purchase")
	var first: Dictionary = {"uid":"a","household_id":"family","residence":"home","follower":true}
	var second: Dictionary = {"uid":"b","household_id":"family","residence":"home","follower":false,"hostility":60}
	worker.family_evening([first,second],12)
	check(first.bonds.b.affinity==-2 and second.bonds.a.affinity==-2,"actual household disagreement evolves both ways")
	worker.family_evening([first,second],12)
	check(first.bonds.b.affinity==-2,"no repeated same-day bond changes")
	second.residence="elsewhere"
	worker.family_evening([first,second],13)
	check(first.bonds.b.affinity==-2,"separate homes do not invent an encounter")
	var calendar = life.village_calendar
	check(calendar.current(14).active and not calendar.current(12).active,"recurring calendar dates")
	check(calendar.current(1).name!=calendar.current(91).name,"different seasonal gatherings")
	check(not calendar.share().ok,"no remote instant feast")
	game.day=14
	game.minute=19*60
	game.player.position=life.visits.door_point(life.visits.doors["karakuyu.inn"])
	check(life.visits.enter("karakuyu.inn").ok,"enter actual inn")
	life.visits.room.actor_position=Vector2(640,480)
	for id in [8,1,2]:
		var person=game.villagers[id]
		person.position=life.chapter.INN_DOOR
		person.data.inside=false
		person.data.dead=false
		person.visible=true
		person.move_mode="routine"
		person.data.life_hunger=50
	game.omens.rules.set_amount("food.bread",0)
	check(not calendar.share().ok,"feast needs real provisions")
	game.omens.rules.set_amount("food.bread",10)
	var count: int = life.chapter.room_people().size()
	check(calendar.share().ok,"actual guests share seasonal meal")
	check(life.economy.count("food.bread")==10-count,"one real bread per guest")
	var bread: int = life.economy.count("food.bread")
	check(not calendar.share().ok and life.economy.count("food.bread")==bread,"no repeat feast farming")
	var saved = life.state.snapshot()
	check(life.state.restore(saved).is_empty(),"shopping and calendar receipt save roundtrip")
	check(not calendar.share().ok,"reload cannot repeat feast")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("WorldAutonomyTest PASS")
	quit(0 if failures.is_empty() else 1)
