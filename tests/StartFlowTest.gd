extends SceneTree
## Headless title compatibility and safe optional key/name persistence.
const BOOT = preload("res://scripts/ui/BootState.gd")
const SAVE_STORE = preload("res://scripts/life/SaveStore.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	if BOOT.clean_name("   ") != "Kurucu" or BOOT.clean_name("  Aylin  ") != "Aylin":
		push_error("BOOT NAME SANITIZER FAILED")
		quit(1)
		return
	if not ResourceLoader.exists("res://scenes/StartScreen.tscn") or not ResourceLoader.exists("res://scenes/Main.tscn"):
		push_error("TITLE/GAME SCENE MISSING")
		quit(1)
		return
	var valid := {"version":1,"player_display_name":"Aylin","inherited_key_pending":false,"inherited_key_on_ring":true}
	if not SAVE_STORE.valid_game(valid):
		push_error("OPTIONAL TITLE SAVE FIELDS REJECTED")
		quit(1)
		return
	valid.inherited_key_pending = "no"
	if SAVE_STORE.valid_game(valid):
		push_error("INVALID KEY STATE ACCEPTED")
		quit(1)
		return
	print("StartFlowTest PASS")
	quit(0)
