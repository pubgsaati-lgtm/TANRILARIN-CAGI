extends SceneTree
## Godot 4.7.1 --headless --path . --script res://tests/SmokeV05.gd
const SACRED = preload("res://scripts/SacredLanguage.gd")
const STORY = preload("res://scripts/StoryArc.gd")
const WEATHER = preload("res://scripts/WeatherFX.gd")
const GAME = preload("res://scripts/Game.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var words: Array[Dictionary] = SACRED.scan("Allah sizi doğru yola davet ediyor.")
	var found: Array[String] = []
	for item in words:
		found.append(str(item["key"]))
	for key in ["allah","doğru yol","davet"]:
		if not found.has(key):
			_fail("Missing scriptural lexical term: "+key)
			return
	var subword: Array[Dictionary] = SACRED.scan("inşallah")
	for item in subword:
		if str(item["key"]) == "allah":
			_fail("Lexicon must not match Allah as a substring")
			return
	var tradition: Dictionary = {"belief_stance":"geleneksel","trait":"yardımsever","word_memory":{}}
	var skeptic: Dictionary = {"belief_stance":"kuşkucu","trait":"şüpheci","word_memory":{}}
	var a: Dictionary = SACRED.evaluate(words,tradition)
	var b: Dictionary = SACRED.evaluate(words,skeptic)
	if int(a["trust"]) <= int(b["trust"]) or int(b["doubt"]) <= int(a["doubt"]):
		_fail("Individual reactions are not differentiated")
		return
	var c: Dictionary = SACRED.evaluate(words,tradition)
	var d: Dictionary = SACRED.evaluate(words,tradition)
	if int(d["trust"]) >= int(a["trust"]):
		_fail("Repeated phrase must not farm unlimited trust")
		return
	if str(STORY.current(0)["id"]) != "tanis":
		_fail("Story arc not initialized")
		return
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	if game.villagers.size() != 10 or game.weather_overlay == null:
		_fail("Missing player/NPC/weather startup")
		return
	var objective: Dictionary = game.life.first_chapter.objective()
	if game.story_label.text != objective.title or game.story_info.text != objective.detail or game.story_label.text.is_empty():
		_fail("Story HUD not present")
		return
	game._advance_time(180.0)
	if game.weather_overlay == null:
		_fail("Weather overlay unexpectedly missing")
		return
	if game.world.home_door(0).distance_to(game.world.home_door(1)) < 5:
		_fail("Duplicate home")
		return
	print("V0.5 SMOKE PASS: keywords, semantic NPCs, memory, quest HUD, homes, weather")
	quit(0)

func _fail(reason: String) -> void:
	push_error("V0.5 SMOKE FAIL: " + reason)
	quit(1)
