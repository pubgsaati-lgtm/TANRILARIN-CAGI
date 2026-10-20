extends Node
## Presentation only. Never invokes movement, inventory, save or AI methods.
signal action_requested(action: String, payload: Dictionary)
var _host: CharacterBody2D
var _visual: Node
var _command := Callable()
func bind_host(host: CharacterBody2D, visual: Node, command: Callable = Callable()) -> bool:
	if host == null or visual == null: return false
	for method in ["set_motion", "play_action", "set_equipment"]:
		if not visual.has_method(method): return false
	_host = host
	_visual = visual
	_command = command
	return true
func sync_motion(running: bool = false) -> void:
	if is_instance_valid(_host): present_motion(_host.velocity, running)
func present_motion(velocity: Vector2, running: bool = false) -> void:
	# Node2D villagers must supply observed displacement; no AI inference.
	if is_instance_valid(_visual): _visual.call("set_motion", velocity, running)
func present_action(action: String) -> void:
	if is_instance_valid(_visual): _visual.call("play_action", action)
func present_equipment(equipment: Dictionary) -> void:
	if is_instance_valid(_visual): _visual.call("set_equipment", equipment.duplicate(true))
func request_action(action: String, payload: Dictionary = {}) -> void:
	action_requested.emit(action, payload.duplicate(true))
	if _command.is_valid(): _command.call(action, payload.duplicate(true))
