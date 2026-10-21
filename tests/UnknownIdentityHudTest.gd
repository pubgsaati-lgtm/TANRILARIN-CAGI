extends SceneTree
const GAME := preload("res://scripts/Game.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var person=game.villagers[0]
	var uid: String=str(person.data.uid)
	game.life.state.data.known_people[uid]=false
	var name_text: String=str(person.data.name)
	game._toast(name_text+" yakında.")
	if game.info_toast.text.contains(name_text):
		push_error("UNKNOWN NPC NAME LEAKED IN TOAST")
		quit(1);return
	game._event(name_text+" handa göründü.")
	game._update_all_ui()
	if str(game.hud_chrome.state.get("last_event","")).contains(name_text):
		push_error("UNKNOWN NPC NAME LEAKED IN HUD")
		quit(1);return
	game.queue_free()
	await process_frame
	print("UnknownIdentityHudTest PASS")
	quit(0)
