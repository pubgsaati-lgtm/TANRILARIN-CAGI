extends SceneTree
func _initialize() -> void: call_deferred("run")
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
func run() -> void:
	var player = load("res://scripts/Player.gd").new()
	root.add_child(player)
	player.position = Vector2(200,200)
	key(KEY_W,true)
	key(KEY_D,true)
	for index in range(12): await physics_frame
	key(KEY_W,false)
	key(KEY_D,false)
	await physics_frame
	var delta: Vector2 = player.position-Vector2(200,200)
	var ok: bool = delta.x>5 and delta.y< -5 and absf(absf(delta.x)-absf(delta.y))<0.5 and player.facing==6
	ok = ok and player.move_speed==100 and player.sprite.vframes==8
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.position = player.position+Vector2(40,0)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(20,300)
	shape.shape = rectangle
	wall.add_child(shape)
	root.add_child(wall)
	key(KEY_D,true)
	for index in range(50): await physics_frame
	ok = ok and player.founder_animation.clip=="idle"
	key(KEY_D,false)
	wall.free()
	player.free()
	if ok: print("FounderMovementIntegrationTest PASS")
	else: push_error("Diagonal input, normalized speed or blocked-wall idle failed")
	quit(0 if ok else 1)
