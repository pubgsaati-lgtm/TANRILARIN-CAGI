extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func texts(node: Node) -> String:
	var found := ""
	if node is Label or node is Button: found += node.text+"\n"
	for child in node.get_children(): found += texts(child)
	return found
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.open("properties")
	var panel = game.life.panel
	var labels := texts(panel)
	check(not labels.contains("Sahipler ["),"property IDs hidden")
	check(not labels.contains("(550,752)"),"coordinates hidden")
	check(not panel.quantity_row.visible,"irrelevant quantity hidden")
	var content = load("res://scripts/content/ContentPanel.gd").new()
	root.add_child(content)
	content.sync(game.omens)
	content.selected_id = "core.shrine"
	content.show_detail()
	check(not content.detail.text.contains("core.shrine"),"technical prophecy ID hidden")
	check(content.use_button.text.contains("İLAN"),"contextual prophecy action")
	check(not content.step_button.visible,"inactive ritual control hidden")
	content.free()
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PlayerFacingUiTest PASS")
	quit(0 if failures.is_empty() else 1)
