extends Node
## Optional host-owned integration. No autoload and no old-game dependency.
const Adapter = preload("res://VISUAL_KIT/adapters/CharacterAdapter.gd")
const Inventory = preload("res://VISUAL_KIT/adapters/InventoryAdapter.gd")
const EnvironmentBridge = preload("res://VISUAL_KIT/adapters/EnvironmentAdapter.gd")
const CharacterScene = preload("res://VISUAL_KIT/character/CharacterVisual.tscn")
var motion_bridge: Node
var inventory_bridge := Inventory.new()
var environment_bridge := EnvironmentBridge.new()
func attach_player(host: CharacterBody2D, visual_parent: Node, environment_view: Node, command: Callable) -> bool:
	var visual := CharacterScene.instantiate()
	visual_parent.add_child(visual)
	motion_bridge = Adapter.new()
	add_child(motion_bridge)
	if not motion_bridge.bind_host(host, visual, command):
		visual.queue_free()
		motion_bridge.queue_free()
		motion_bridge = null
		return false
	return environment_bridge.bind_view(environment_view)
func refresh_from_host(game: Object, running: bool, legacy_wardrobe: int) -> void:
	if motion_bridge == null: return
	motion_bridge.sync_motion(running)
	motion_bridge.present_equipment(inventory_bridge.project_wardrobe(legacy_wardrobe))
	environment_bridge.sync_host(game)
func request_from_ui(action: String, payload: Dictionary = {}) -> void:
	# Host Callable decides whether the action is allowed; refresh after acceptance.
	if motion_bridge != null: motion_bridge.request_action(action, payload)
