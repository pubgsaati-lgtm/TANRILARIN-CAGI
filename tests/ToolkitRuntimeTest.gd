extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func save_fixture(data: Dictionary) -> String:
	var path := "user://toolkit-test.json"
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	return path
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var power: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/powers.json"))
	power.rules.fire.cinni = 9
	check(life.powers.load_rules(save_fixture(power)),"edited power loads")
	check(life.powers.reward("fire","toolkit-house"),"edited action executes")
	check(life.powers.value("cinni")==9,"edited magnitude used")
	var lessons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/lessons.json"))
	lessons.lessons.astronomy = {"name":"Gökyüzü","minutes":45,"required":5,"gain":3}
	check(life.lessons.load_catalog(save_fixture(lessons)),"new lesson loads")
	life.lessons.data().knowledge.astronomy = 5
	var outcome: Dictionary = life.lessons.schedule("astronomy","10:00",1,"square")
	check(outcome.ok,"new lesson can be scheduled")
	if outcome.ok: check(life.state.data.meetings[outcome.id].duration==45,"edited duration used")
	var worship: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/worship.json"))
	worship.wage = 7
	check(life.worship.load_config(save_fixture(worship)),"edited worship loads")
	# Test a freshly enabled calendar; existing appointments retain their snapshot.
	life.state.data.meetings.clear()
	life.worship.data().venues.clear()
	life.worship.data().planned.clear()
	check(life.worship.enable("square").ok,"edited calendar executes")
	for meeting in life.state.data.meetings.values():
		if meeting.has("worship"): check(meeting.worship_wage==7,"edited wage snapshotted")
	worship.wage = -1
	check(not life.worship.load_config(save_fixture(worship)),"bad import rejected")
	check(life.worship.config.wage==7,"last valid configuration retained")
	var zones: Dictionary = life.zones.config.duplicate(true)
	zones.regions.karakuyu.meeting.x = 1100
	check(life.zones.load_config(save_fixture(zones)),"edited zone JSON loads")
	check(life.zones.center("karakuyu","meeting").x==1200,"actual meeting location changed")
	var events := {"schema_version":1,"rules":{"thanks":{"event":"aid","minimum_trust":0,"minimum_age":18,"follower_only":false,"cooldown":0,"effects":{"fear":-5},"message":"Yardım alınca rahatladım."}}}
	check(life.events.load_config(save_fixture(events)),"edited event JSON loads")
	var person = game.villagers[0]
	person.data.money = 0
	person.data.age = 26
	person.data.fear = 20
	person.position = game.player.position
	person.visible = true
	person.move_mode = "routine"
	game.coins = 50
	check(life.requests.aid(0,"coins",1).ok,"real aid action succeeds")
	check(person.data.fear==15,"event triggered by real gameplay action")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("ToolkitRuntimeTest PASS")
	quit(0 if failures.is_empty() else 1)
