extends SceneTree
## Checks Astra game + gothic HUD + book + Society panel, without touching real saves.
const GAME := preload("res://scripts/Game.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	if game.society == null or game.conflict == null or game.v08_panel == null:
		_fail("Astra society/conflict is not connected")
		return
	if game.hud_chrome == null or game.v07_hub == null or game.utility_popup == null:
		_fail("Gothic HUD or book editor is missing")
		return
	if game.hud_chrome.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("HUD chrome must not block map clicks")
		return
	game._update_all_ui()
	var hud_state: Dictionary = game.hud_chrome.get("state")
	if not hud_state.has("day") or not hud_state.has("hp") or not hud_state.has("respect"):
		_fail("HUD data is not linked to Astra game")
		return
	game._toggle_hud_settings()
	if not game.utility_popup.visible:
		_fail("Settings drawer does not open")
		return
	game._toggle_hud_settings()
	game._open_v07(0)
	if not game.v07_hub.visible:
		_fail("Book screen does not open")
		return
	var left: TextEdit=game.v07_hub.get("page_left") as TextEdit
	var right: TextEdit=game.v07_hub.get("page_right") as TextEdit
	var title: LineEdit=game.v07_hub.get("book_title") as LineEdit
	if title.size.x < 320 or left.size.x < 420 or right.size.x < 420:
		_fail("Book layout has compressed text fields")
		return
	if left.position.x + left.size.x >= right.position.x:
		_fail("Parchment page text areas overlap")
		return
	game._close_v07()
	game._open_v08()
	if not game.v08_panel.visible:
		_fail("J society panel is not opening")
		return
	game._v08_action("close",{})
	# Founding now follows accepting an eligible imam appointment.
	game.life.lessons.data().knowledge.faith = 30
	game.life.lessons.data().taught = 3
	game.respect = 50
	var official_id: int = game.life.career.official()
	var official = game.life.requests.npc(official_id)
	official.position = game.player.position
	official.visible = true
	official.data.inside = false
	official.move_mode = "routine"
	game.life.state.data.known_people[str(official.data.uid)] = true
	var appointment: Dictionary = game.life.career.accept(official_id)
	assert(appointment.ok, str(appointment.reason))
	game._v07_action("cult_name",{"name":"Karakuyu Birliği"})
	game._v08_action("doctrine",{"values":["bilgi","baris","paylasim"]})
	if game.society.doctrine.size()!=3:
		_fail("Astra doctrine mechanics lost after HUD integration")
		return
	print("V09 HUD SMOKE PASS: Astra Society + ConflictDirector, gothic HUD, books, settings, doctrine, J panel")
	game.queue_free()
	await process_frame
	quit(0)
func _fail(reason: String) -> void:
	push_error("V09 HUD SMOKE FAIL: "+reason)
	quit(1)
