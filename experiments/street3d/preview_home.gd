extends "res://scripts/V07Home.gd"
var mouse_path := PackedVector2Array()
var following_mouse := false
var route_floor := -1
func move_actor(direction: Vector2, delta: float) -> void:
 if following_mouse: super.move_actor(direction,delta)
func _gui_input(event: InputEvent) -> void:
 var previous_floor=current_floor
 super._gui_input(event)
 if current_floor!=previous_floor:
  mouse_path.clear()
  return
 if not editing and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  mouse_path=guest_route(actor_position,event.position,"player")
  route_floor=current_floor
  accept_event()
func _process(delta: float) -> void:
 super._process(delta)
 if not visible or editing: return
 walk_hint.text="SOL TIK · YÜRÜ    E · ETKİLEŞİM"
 if route_floor!=current_floor: mouse_path.clear()
 while not mouse_path.is_empty() and actor_position.distance_to(mouse_path[0])<4:
  mouse_path.remove_at(0)
 if mouse_path.is_empty(): return
 var previous=actor_position
 following_mouse=true
 move_actor(mouse_path[0]-actor_position,minf(delta,actor_position.distance_to(mouse_path[0])/67.5))
 following_mouse=false
 var movement=actor_position-previous
 if movement.length()>.001:
  facing=founder_animation.direction(movement,facing)
  founder_animation.travel(delta,movement,29.59*(96.0/128.0)*INTERIOR_ACTOR_SCALE/.65)
 else: mouse_path.clear()
