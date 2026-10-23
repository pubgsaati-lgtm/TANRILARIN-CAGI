extends SceneTree

const GAME = preload("res://scripts/Game.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	var hud = game.hud_chrome
	if not hud.has_node("FounderCard"):
		push_error("Compact HUD founder card missing")
		quit(1)
		return
	check(hud.mouse_filter == Control.MOUSE_FILTER_IGNORE,"HUD blocks world clicks")
	check(hud.get_node("FounderCard").size.y <= 140,"Founder card covers map")
	check(hud.health.size.y <= 8,"Health bar retained default minimum height: %s minimum %s background %s fill %s" % [hud.health.size,hud.health.get_minimum_size(),hud.health.get_theme_stylebox("background").get_minimum_size(),hud.health.get_theme_stylebox("fill").get_minimum_size()])
	check(game.v07_hub.page_left.size.y <= 202,"Book page overlaps navigation")
	check(game.buttons.construction.size.x <= 175,"Construction button overlaps task buttons")
	check(not game.follower_list.is_visible_in_tree(),"Roster must live in drawer")
	game.player_hp = 23
	game.stamina = 18
	game.mana = 47
	game.coins = 1234567
	game.selected = game.villagers[0]
	game.life.state.data.known_people[str(game.selected.data.uid)] = true
	game._update_all_ui()
	check(hud.health.value == 23,"Health is not live")
	check(hud.fatigue.value == 82,"Fatigue must invert stamina only visually")
	check(hud.state.mana == 47 and game.stamina == 18,"HUD changed gameplay")
	check(hud.citizen_card.visible,"Selected citizen is hidden")
	check(not hud.warning.text.is_empty(),"Low health warning missing")
	check(hud.objective_title.text == game.story_label.text.trim_prefix("ANA GÖREV • "),"Quest fallback missing")
	# Ritual objectives take precedence after the playable introduction is done.
	game.life.first_chapter.data().done = game.life.first_chapter.STEPS.map(func(step): return step[0])
	game.inherited_key_pending = false
	game.omens.runner.state = {"status":"performing","definition":{"name":"Mumların Çağrısı","steps":[{"type":"light_candles"}]},"index":0,"participants":[0],"sacrifices":[],"place":"forest","due":0.0}
	game._update_all_ui()
	check(hud.objective_title.text == "Mumların Çağrısı","Active ritual does not override quest")
	check(hud.objective_detail.text.contains("Mumları yak"),"Next ritual step missing")
	game.omens.runner.state.wait_until = game._absolute_minutes()+12
	game._update_all_ui()
	check(hud.objective_detail.text.contains("12 dakika"),"Wait countdown missing")
	hud.action_requested.emit("catalog")
	check(game.v08_panel.visible and game.v08_panel.tabs.current_tab == 5,"Catalog shortcut failed")
	game._v08_action("close",{})
	game.omens.runner.state.clear()
	game._update_all_ui()
	check(hud.objective_title.text == game.story_label.text.trim_prefix("ANA GÖREV • "),"Finished ritual did not restore quest")
	game.omens.ritual = {"status":"scheduled","due":game._absolute_minutes()+60,"place":"forest"}
	hud.action_requested.emit("objective")
	check(game.life.quick.visible and game.life.quick.content.get_child(0).text.contains("İlk bölüm"),"Objective shortcut must open the chapter journal")
	game.life.quick.hide()
	hud.action_requested.emit("catalog")
	check(game.v08_panel.tabs.current_tab == 5,"Catalog shortcut should ignore legacy objective")
	game._v08_action("close",{})
	game.omens.ritual.clear()
	game._event("HUD günlük kontrolü")
	hud.action_requested.emit("society")
	game.v08_panel.tabs.current_tab = 3
	check(game.v08_panel.journal.text.contains("HUD günlük kontrolü"),"Expired notifications missing from journal")
	game._v08_action("close",{})
	hud.action_requested.emit("zoom_in")
	check(hud.zoom > 1,"Minimap zoom inaccessible")
	hud.action_requested.emit("settings")
	check(game.follower_list.is_visible_in_tree(),"Roster inaccessible")
	game._toggle_hud_settings()
	game._toast("Bir haber",0.1)
	game._process(0.2)
	check(not game.info_toast.visible,"Notification did not expire")
	await process_frame
	for key in hud.actions:
		var button: Button = hud.actions[key]
		check(button.get_global_rect().end.x <= 1280,"Action overflows viewport")
		if key not in ["zoom_in","zoom_out"]: check(button.icon != null,"Action icon missing")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("HUD LAYOUT PASS: live stats, compact cards, ritual objective, navigation, notifications")
	quit(0 if failures.is_empty() else 1)
