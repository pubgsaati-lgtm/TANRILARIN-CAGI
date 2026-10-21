extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	for actor in game.villagers: actor.set_process(false)
	var life = game.life
	var person = game.villagers[0]
	person.visible = true
	person.move_mode = "routine"
	person.data.inside = false
	person.position = game.player.position+Vector2(300,0)
	life.state.data.known_people[str(person.data.uid)] = true
	life.panel.open_page("people",{"npc":0})
	var offers := 0
	for child in life.panel.body.get_children():
		if child is Button: offers += 1
	check(offers==0,"remote profile has no personal action buttons")
	person.position = game.player.position
	life.panel.render()
	var conversation: Button
	for child in life.panel.body.get_children():
		if child is Button: conversation = child
	check(conversation!=null,"nearby profile offers an actual conversation")
	if conversation!=null: conversation.pressed.emit()
	check(life.quick.visible and not life.panel.visible,"nearby profile routes to face-to-face dialog")
	var outcome: Dictionary = life.personality.converse(0,"listen")
	life.quick.show_outcome(outcome)
	check(life.quick.feedback.text==str(outcome.dialogue),"speech label contains only actual NPC response")
	check(life.quick.effects_label!=null and life.quick.effects_label.visible,"numeric consequences have a separate visible label")
	life.quick.desk()
	await process_frame
	await process_frame
	check(life.quick.size.y<300,"short desk menu shrinks to its content")
	check(life.quick.content.get_child(2) is Button,"first desk action retains input-compatible position")
	life.quick.person(0)
	await process_frame
	await process_frame
	check(life.quick.get_global_rect().end.y<=get_root().get_visible_rect().size.y,"long conversation stays inside viewport")
	life.quick.hide()
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SocialUiRegressionTest PASS")
	quit(0 if failures.is_empty() else 1)
