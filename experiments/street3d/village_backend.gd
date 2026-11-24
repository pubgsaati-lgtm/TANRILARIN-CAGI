extends "res://scripts/Game.gd"
# Full game state and services; only exterior presentation/input belongs to 3D.
var bridge
func _refresh_environment() -> void:
 if weather_overlay!=null: weather_overlay.hide()
func _unhandled_input(_event: InputEvent) -> void: pass
func _unhandled_key_input(event: InputEvent) -> void:
 if event is InputEventKey and event.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_Z,KEY_N,KEY_E,KEY_T,KEY_R,KEY_K,KEY_P]: return
 super._unhandled_key_input(event)
func _save_game() -> void:
 if bridge!=null: player.position=bridge.to_map(bridge.actor.position)
 super._save_game()
func _load_game() -> void:
 var path=active_save_path
 if path==SAVE_PATH and not SAVE_SLOTS.present(SAVE_PATH): path=LEGACY_SAVE_PATH
 var record: Dictionary=SAVE_STORE.read(path)
 var valid=SAVE_STORE.valid_game(record)
 if valid:
  var state_check=preload("res://scripts/life/LifeState.gd").new()
  valid=record.get("life",{}) is Dictionary and state_check.restore(record.get("life",{})).is_empty()
 super._load_game()
 if valid and bridge!=null:
  bridge.set_process(false)
  bridge.call_deferred("rebuild_presentation")
