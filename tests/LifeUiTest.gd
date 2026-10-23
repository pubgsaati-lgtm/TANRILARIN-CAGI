extends SceneTree

var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func buttons(parent: Node, caption: String) -> Array[Button]:
	var found: Array[Button] = []
	if parent is Button and parent.text == caption: found.append(parent)
	for child in parent.get_children(): found.append_array(buttons(child,caption))
	return found

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var visits = game.life.visits
	var door: Dictionary = visits.shop_door("karakuyu.butcher")
	var owner = visits.resident(door)
	game.minute = 600
	owner.data.inside = false
	owner.visible = true
	owner.move_mode = "work"
	owner.position = visits.door_point(door)
	game.player.position = owner.position
	game._hud_interact()
	check(visits.active_id=="karakuyu.butcher","E enters staffed shop")
	visits.room.actor_position = Vector2(640,445)
	visits.use_keeper()
	check(game.life.quick.visible,"E opens quick shop")
	var details := buttons(game.life.quick,"Toplu alışveriş / satış")
	check(details.size()==1,"quick shop links to detailed shop")
	if not details.is_empty(): details[0].pressed.emit()
	check(game.life.panel.visible and game.life.panel.page == "shops","E opens shop")
	game.life.panel.amount.value = 2
	var actions := buttons(game.life.panel,"Al")
	check(not actions.is_empty(),"buy UI present")
	if not actions.is_empty(): actions[0].pressed.emit()
	await process_frame
	check(game.life.economy.count("food.raw_meat") == 2,"real button buys correct item")
	check(game.coins == 12,"UI cost")
	var position: Vector2 = game.player.position
	game._hud_action("attack")
	check(game.player.position == position and game.life.panel.visible,"modal remains")
	game.life.close()
	visits.close()
	var event := InputEventKey.new()
	event.keycode = KEY_I
	event.pressed = true
	game._unhandled_key_input(event)
	check(game.life.panel.visible and game.life.panel.page == "inventory","I inventory shortcut")
	var conversation_caption: String = "Yanına geldin · "+str(game.villagers[0].data.name)+" ile konuş"
	game.player.position = game.villagers[0].position
	game.villagers[0].data.inside = false
	game.villagers[0].visible = true
	game.villagers[0].move_mode = "routine"
	game.life.panel.open_page("people",{"npc":0})
	check(buttons(game.life.panel,conversation_caption).is_empty(),"unknown person details hidden")
	game.life.state.data.known_people[str(game.villagers[0].data.uid)] = true
	game.life.panel.open_page("people",{"npc":0})
	var conversation := buttons(game.life.panel,conversation_caption)
	check(conversation.size() == 1,"targeted conversation")
	if not conversation.is_empty(): conversation[0].pressed.emit()
	check(game.life.quick.visible and game.life.quick.focus_actor==game.villagers[0],"targeted conversation opens correct person")
	game.life.quick.hide()
	game.life.panel.open_page("targets")
	check(buttons(game.life.panel,"Hedef seç").size() == 1,"only introduced targets in UI")
	buttons(game.life.panel,"Hedef seç")[0].pressed.emit()
	check(game.life.panel.selected_target == {"region":"karakuyu","npc":0},"target button selects stable identity")
	check(not buttons(game.life.panel,"Uzaktan ayin").is_empty(),"remote method buttons render")
	game.life.panel.open_page("operations")
	game.life.close()
	game.voice_enabled = false
	game.sermon_step = 0
	game.audience.append(game.villagers[0])
	game.life.requests.add_status(game.villagers[0].data,"illness",30,-1)
	game.free_sermon_input.text = "Şifa isteyen gelsin"
	game._choose_free_sermon()
	check(game.sermon_speech_count==1 and not game.life.calls.queue.is_empty(),"three word special sermon executes")
	game._end_sermon_by_player()
	check(game.sermon_step == -1,"player explicitly finishes sermon")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("LifeUiTest PASS")
	quit(0 if failures.is_empty() else 1)
