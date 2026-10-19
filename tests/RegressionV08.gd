extends SceneTree

const GAME = preload("res://scripts/Game.gd")
const ANALYZER = preload("res://scripts/SermonAnalyzer.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _run() -> void:
	var unrelated: Dictionary = ANALYZER.analyze("Açıklama yapmak için buraya geldim arkadaşlar.")
	check(not unrelated["tags"].has("yardim"), "Açıklama must not count as hunger/help")
	var threat: Dictionary = ANALYZER.analyze("Karanlık gelince hepiniz yok olacaksınız dostlar.")
	check(int(threat["tags"].get("korku",0)) >= 2, "Multiword yok ol must match")
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game._v07_action("cult_name", {"name":"İlk Topluluk"})
	var first_fame: int = game.fame
	game._v07_action("cult_name", {"name":"Yeni İsim"})
	check(game.fame == first_fame, "Renaming must not farm fame")
	var skeptic = game.villagers[0]
	skeptic.data["trait"] = "şüpheci"
	skeptic.data["interest"] = 70
	skeptic.data["anger"] = 0
	game.audience.assign([skeptic])
	game.sermon_step = 0
	game.free_sermon_input.text = "Lanet ceza azap gazap tehdit hepinizi bekliyor."
	game._choose_free_sermon()
	check(int(skeptic.data["interest"]) < 70, "Negative sermon must reduce interest")
	for npc in game.villagers:
		npc.position = Vector2(200,200)
		npc.data["inside"] = false
		npc.visible = true
		npc.data["attack_target"] = -1
	var innocent = game.villagers[1]
	var attacker = game.villagers[2]
	innocent.position = game.player.position + Vector2(4,0)
	attacker.position = game.player.position + Vector2(25,0)
	attacker.data["attack_target"] = -2
	game._v07_player_attack()
	check(int(innocent.data["hp"]) == 100, "Defense must not hit closer bystander")
	check(int(attacker.data["hp"]) < 100, "Defense must target aggressor")
	game.queue_free()
	await process_frame
	print("V08 REGRESSION: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
