extends PanelContainer
var drag_origin: Vector2
var dragging: bool = false
func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
  if event.position.y < 46:
   dragging = event.pressed
   drag_origin = get_global_mouse_position() - global_position
   accept_event()
 if event is InputEventMouseMotion and dragging:
  global_position = get_global_mouse_position() - drag_origin
  var viewport_size: Vector2 = get_viewport_rect().size
  global_position = global_position.clamp(Vector2.ZERO, (viewport_size-size).max(Vector2.ZERO))
  accept_event()
