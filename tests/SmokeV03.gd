extends SceneTree
## Run: godot --headless --path . --script res://tests/SmokeV03.gd

const ANALYZER = preload("res://scripts/SermonAnalyzer.gd")
const EVENTS = preload("res://scripts/FantasyEvents.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var good: Dictionary = ANALYZER.analyze("Köyde aç kalanlara yardım etmeli ve umut vermeliyiz.")
	var bad: Dictionary = ANALYZER.analyze("Kimse bağış yapmasın ve hiç kimseyi zorlamayın.")
	if int(good["words"]) < 5 or not good["tags"].has("yardim"):
		push_error("V0.3 sermon positive tagging failed")
		quit(1)
		return
	if int(bad["tags"].get("bagis",0)) > 0:
		push_error("V0.3 sermon negation failed")
		quit(1)
		return
	var normal_event: Dictionary = EVENTS.event_for(20,false)
	var winter_event: Dictionary = EVENTS.event_for(90,true)
	if normal_event.is_empty() or winter_event.is_empty():
		push_error("V0.3 event pool empty")
		quit(1)
		return
	if int(normal_event.get("choices",[]).size()) != 3:
		push_error("V0.3 event choices invalid")
		quit(1)
		return
	if not FileAccess.file_exists("res://scripts/Game.gd"):
		push_error("Missing game scene controller")
		quit(1)
		return
	print("V0.3 SMOKE PASS: sermon tags, negation, events, game link")
	quit(0)
