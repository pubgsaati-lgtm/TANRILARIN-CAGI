extends SceneTree
## V0.9 checkup: deterministic, in-memory gameplay regressions.
## Does not call _save_game() or touch any player save file.
const GAME := preload("res://scripts/Game.gd")
var problems: Array[String] = []

func check(value: bool, why: String) -> void:
	if not value:
		problems.append(why)
		push_error("V09 CHECKUP: " + why)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false

	check(game.society != null and game.conflict != null and game.v08_panel != null,
		"Astra society/conflict/J panel were not initialized.")
	check(game.hud_chrome != null and game.v07_hub != null,
		"Gothic HUD and book editor were not initialized.")

	var employee = game.villagers[0]
	employee.data["work_units"] = 0
	employee.data["inside"] = true
	employee.move_mode = "inside"
	game._hourly_simulation(10)
	check(int(employee.data["work_units"]) == 0,
		"A citizen inside a house received working-hour credit.")
	employee.data["inside"] = false
	employee.move_mode = "attack"
	game._hourly_simulation(11)
	check(int(employee.data["work_units"]) == 0,
		"A citizen in combat received working-hour credit.")
	employee.move_mode = "work"
	game._hourly_simulation(12)
	check(int(employee.data["work_units"]) == 1,
		"A citizen working did not receive hourly credit.")
	# A multi-day jump must simulate scheduled off-screen work without
	# pretending an ongoing fight is paid labor.
	employee.data["work_units"] = 0
	employee.move_mode = "inside"
	employee.data["inside"] = true
	game._hourly_simulation(13,true)
	check(int(employee.data["work_units"]) == 1,
		"Long time skip failed to simulate an ordinary scheduled work shift.")
	employee.move_mode = "attack"
	employee.data["attack_target"] = 1
	game._hourly_simulation(14,true)
	check(int(employee.data["work_units"]) == 1,
		"Long time skip paid an actively fighting citizen.")
	employee.data["attack_target"] = -1

	var visitor = game.villagers[1]
	visitor.data["inside"] = false
	visitor.visible = true
	visitor.position = game.player.position
	visitor.move_mode = "waiting"
	game.visitor = visitor
	game.dialog_mode = ""
	game.v07_hub.visible = true
	game._process(0.25)
	check(game.dialog_mode == "",
		"An unsolicited visitor dialogue opened underneath the book menu.")
	game.v07_hub.visible = false
	game._process(0.25)
	check(game.dialog_mode == "visitor",
		"A waiting visitor did not open dialogue after closing the menu.")

	# Dialogue must pause the initial 7-second sermon gathering countdown.
	game.sermon_step = -2
	game.gathering_time = 5.0
	game._process(0.5)
	check(absf(game.gathering_time-5.0) <= 0.001,
		"Sermon clock progressed while a modal dialogue was open.")
	game.dialog_mode = ""
	game.visitor = null
	game._process(0.5)
	check(game.gathering_time < 5.0,
		"Sermon clock stayed frozen after the modal was closed.")

	game.sermon_step = -1
	game._toast("Test bildirimi",0.1)
	game.v07_hub.visible = true
	game._process(0.2)
	check(not game.info_toast.visible,
		"HUD notification failed to expire while a management menu was open.")

	check(game.v07_hub != null and game.v08_panel != null and game.utility_popup != null,
		"A main UI module vanished after the regression steps.")

	# Early objectives must not force a duplicate building or require another
	# follower after the player already accomplished those tasks.
	game.story_step = 2
	game.meeting_built = true
	game._advance_story("vaaz")
	check(game.story_step == 4,
		"Prebuilt meeting place caused a permanent quest softlock.")
	game.villagers[2].data["follower"] = true
	game._sync_story_progress()
	check(game.story_step == 5,
		"Already-recruited first follower did not complete the quest.")

	print("V09 CHECKUP: %d failed assertions" % problems.size())
	game.queue_free()
	await process_frame
	quit(0 if problems.is_empty() else 1)
