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
	var panel = game.life.panel
	check(panel.has_method("refresh_navigation"),"grouped navigation required")
	if panel.has_method("refresh_navigation"):
		game.life.open("inventory")
		check(panel.categories.get_child_count()==5,"five main categories")
		game.omens.rules.set_amount("food.bread",3)
		panel.render()
		check(panel.body.find_child("ItemGrid",true,false)!=null,"inventory grid")
		var grid = panel.body.find_child("ItemGrid",true,false)
		check(grid.get_child_count()>0,"owned items shown")
		for item in grid.get_children(): check(int(item.get_meta("count",0))>0,"zero quantities hidden")
		for group in panel.GROUPS:
			for entry in panel.GROUPS[group]:
				panel.open_page(entry[0])
				await process_frame
				check(panel.get_global_rect().end.x<=1280,"page fits viewport: "+entry[0])
				check(panel.categories.get_child_count()==5,"navigation stays stable")
				if entry[0] in ["settlement","meetings"]:
					check(panel.quantity_row.visible,"quantity input retained: "+entry[0])
				if entry[0]=="properties": check(not panel.quantity_row.visible,"property quantity hidden")
		game.life.close()
		game._open_v07(0)
		game.life.sync_presentation()
		check(not game.life.status.visible,"needs hidden behind book")
		check(not game.life.inventory_button.visible,"inventory shortcut hidden behind book")
		for entry in game.life.power_bars.values(): check(not entry.bar.visible,"power meters hidden behind book")
		game._close_v07()
		game.life.sync_presentation()
		check(game.life.status.visible,"needs restored after modal")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("CleanUiTest PASS")
	quit(0 if failures.is_empty() else 1)
