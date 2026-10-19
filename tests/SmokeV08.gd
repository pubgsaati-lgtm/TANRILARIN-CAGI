extends SceneTree
## V0.8 premium HUD smoke. Does not write user saves or edit game data.
const GAME = preload("res://scripts/Game.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	if game.hud_chrome == null or game.utility_popup == null:
		_fail("Premium HUD background or management drawer missing")
		return
	if game.hud_chrome.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("Decorative HUD should not intercept clicks on villagers")
		return
	game._update_all_ui()
	var chrome: Control = game.hud_chrome
	var view_state: Dictionary = chrome.get("state")
	if not view_state.has("hp") or not view_state.has("day") or not view_state.has("respect"):
		_fail("Main HUD is not connected to actual gameplay state")
		return
	if game.utility_popup.visible:
		_fail("Management drawer should start closed")
		return
	game._toggle_hud_settings()
	if not game.utility_popup.visible:
		_fail("Management drawer failed to open")
		return
	game._toggle_hud_settings()
	if game.utility_popup.visible:
		_fail("Management drawer failed to close")
		return
	for id in ["sermon","construction","speed"]:
		if not game.buttons.has(id):
			_fail("Existing gameplay function removed from HUD: "+id)
			return
	game._open_v07(0)
	if not game.v07_hub.visible:
		_fail("Book editor failed to open")
		return
	var book_window: Control = game.v07_hub
	var book_title: LineEdit = book_window.get("book_title") as LineEdit
	var page_left: TextEdit = book_window.get("page_left") as TextEdit
	var page_right: TextEdit = book_window.get("page_right") as TextEdit
	if book_title.size.x < 300.0:
		_fail("Book title field was squeezed horizontally")
		return
	if page_left.size.x < 400.0 or page_right.size.x < 400.0:
		_fail("Parchment pages are too narrow for writing")
		return
	if page_left.position.x+page_left.size.x > page_right.position.x:
		_fail("Book pages overlap")
		return
	if page_right.position.x+page_right.size.x > 1150.0:
		_fail("Book editor spills outside the management panel")
		return
	var footer: Label = book_window.get("report") as Label
	if footer.size.x < 600.0:
		_fail("Book footer text is not given horizontal space")
		return
	game._close_v07()
	if game.v07_hub.visible or game.player.sermon_locked:
		_fail("Management interface did not release movement")
		return
	game.selected = game.villagers[0]
	game._update_all_ui()
	var chosen: Dictionary = chrome.get("citizen")
	if int(chosen.get("id",-1)) != 0:
		_fail("Selected citizen does not update character inspector")
		return
	game.player.position = Vector2(1150,950)
	game._update_all_ui()
	var point: Vector2 = chrome.get("map_player")
	if point.distance_to(game.player.position) > 0.1:
		_fail("Minimap does not follow actual player coordinates")
		return
	var previous: float = float(chrome.get("zoom"))
	chrome.call("change_map_zoom",0.35)
	if float(chrome.get("zoom")) <= previous:
		_fail("Minimap zoom buttons are not functional")
		return
	print("V0.8 HUD SMOKE PASS: premium live HUD, click-through, functional toolbar, settings drawer, two wide parchment pages, NPC inspector, live minimap")
	quit(0)

func _fail(message: String) -> void:
	push_error("V0.8 HUD SMOKE FAIL: "+message)
	quit(1)
