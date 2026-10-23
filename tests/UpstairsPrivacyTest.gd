extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.home_owned = true
	game._v07_enter_home()
	game.v07_home.current_floor = 1
	var life = game.life
	var failures: Array = []
	if life.gatherings.broadcast("Bugün birlikte düşünelim.","normal",1).get("ok",false): failures.append("upstairs sermon must not summon downstairs audience")
	if life.worship.leadership_available().get("ok",false): failures.append("upstairs cannot lead prayer")
	if not life.gatherings.guests().is_empty(): failures.append("no downstairs audience upstairs")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("UpstairsPrivacyTest PASS")
	quit(0 if failures.is_empty() else 1)
