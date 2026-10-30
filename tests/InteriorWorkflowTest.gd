extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func labels(node: Node) -> String:
	var value := str(node.text) if node is Label or node is Button else ""
	for child in node.get_children(): value += "\n"+labels(child)
	return value
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var home = game.v07_home
	var found := false
	for index in range(home.furniture.size()):
		if home.seats.claim_player(index):
			home.seated = true
			found = true
			break
	check(found,"home has a usable seat")
	check(game.life.activities.at_desk(),"seated player can write")
	game.climate.rain = 0.8
	home.atmosphere._process(0.1)
	var cutoff: float = home.atmosphere.filter.cutoff_hz
	var volume: float = home.atmosphere.player.volume_db
	game._open_v07(0)
	home.atmosphere._process(0.1)
	check(game.v07_hub.visible and not home.visible,"book opens over interior")
	check(is_equal_approx(cutoff,home.atmosphere.filter.cutoff_hz) and is_equal_approx(volume,home.atmosphere.player.volume_db),"book preserves indoor rain")
	game._close_v07()
	check(home.seated,"book close preserves seat")
	var event := InputEventKey.new()
	event.keycode = KEY_V
	event.pressed = true
	game._unhandled_key_input(event)
	check(game.life.conversation_panel.visible,"V opens indoor sermon panel")
	game.life.conversation_panel.hide()
	game.life.conversation.end()
	game.life.close()
	var planned: Dictionary = game.life.gatherings.schedule("21:00",1,"sohbet",game.life.home_id,false)
	check(planned.ok,"meeting can be planned")
	game.life.open("gatherings")
	check(not labels(game.life.panel.body).contains("native_legacy") and labels(game.life.panel.body).contains("Haber ulaştı:"),"calendar shows readable player plans")
	game.life.close()
	game.life.open("inventory")
	check(not labels(game.life.panel.body).contains("Depoya koy"),"bag has no deposit controls")
	game.life.close()
	game._v07_action("finish_book",{"title":"Seated test","pages":["Merhamet birlik ve umut insanları bir araya getirir. ".repeat(6)]})
	check(game.life.activities.active(),"seated writing starts")
	game._save_game()
	game._load_game()
	check(home.seated and game.life.activities.at_desk(),"load restores seated writing")
	game._advance_time(60)
	check(game.books.size()==1,"seated writing completes once")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("InteriorWorkflowTest PASS")
	quit(0 if failures.is_empty() else 1)
