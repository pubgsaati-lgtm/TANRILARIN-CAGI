extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if game.v08_panel.get("content_view") == null:
		push_error("Content panel missing")
		game.queue_free()
		quit(1)
		return
	for index in range(2):
		game.villagers[index].data.follower = true
		game.villagers[index].data.loyalty = 80
	game._open_v08()
	var panel = game.v08_panel.content_view
	panel.participants.select(0,false)
	panel.sacrifices.select(0,false)
	panel.sacrifices.multi_selected.emit(0,true)
	assert(panel.participants.get_selected_items().is_empty())
	assert(panel.results.item_count == 7)
	panel.results.select(0)
	panel.choose(0)
	assert(not panel.use_button.disabled)
	panel.search.text = "bulunamayan_icerik"
	panel.refresh(true)
	assert(panel.results.item_count == 0)
	assert(panel.selected_id.is_empty() and panel.use_button.disabled)
	panel.search.text = ""
	panel.category.select(1)
	panel.refresh(true)
	assert(panel.results.item_count == 2)
	panel.choose(0)
	panel.recipe_name.text = "Yeni tarifim"
	panel.save_selected_recipe()
	assert(game.omens.recipes.size() == 1)
	assert(panel.results.item_count == 3)
	game.v08_panel.tabs.current_tab = game.v08_panel.tabs.get_tab_count()-1
	await process_frame
	await process_frame
	assert(panel.use_button.size.y < 80,"Action row must not expand into a vertical strip")
	assert(panel.page_label.size.y < 60,"Pagination must remain compact")
	assert(panel.page_label.size.x > 100,"Pagination text must stay readable")
	assert(panel.previous_button.size.x >= 38 and panel.next_button.size.x >= 38,"Pagination arrows remain clickable")
	game.queue_free()
	await process_frame
	print("ContentPanelTest PASS")
	quit(0)
