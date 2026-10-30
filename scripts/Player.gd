extends CharacterBody2D
class_name CagiPlayer
var sermon_locked := false
var speech_remaining := 0.0
var sprite: Sprite2D
var pose_timer := 0.0
var frame_idx := 0
var facing := 0
var move_speed := 75.0
var condition_speed := 1.0
var world_size := Vector2(2496,1664)
var founder_animation = preload("res://scripts/visual/FounderAnimation.gd").new()

func _ready() -> void:
	sprite = Sprite2D.new()
	preload("res://scripts/CharacterVisual.gd").setup(sprite,preload("res://scripts/CharacterVisual.gd").PLAYER_PROFILE)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.offset = Vector2(0, -28)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	founder_animation.apply(sprite,facing)
	add_child(sprite)
	var body := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 10
	shape.height = 23
	body.shape = shape
	body.position = Vector2(0, -10)
	add_child(body)
	collision_layer = 1
	collision_mask = 2
	var camera := Camera2D.new()
	camera.zoom = Vector2(1.30, 1.30)
	camera.position_smoothing_enabled = false
	camera.position_smoothing_speed = 6.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 2496
	camera.limit_bottom = 1664
	add_child(camera)
	camera.make_current()

func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if not sermon_locked:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1.0
	velocity = dir.normalized() * minf(move_speed,preload("res://scripts/visual/CharacterGait.gd").pace("walk",dir)) * condition_speed * preload("res://scripts/visual/CharacterGait.gd").multiplier()
	var previous_position: Vector2 = position
	move_and_slide()
	position.x = clampf(position.x, 15.0, world_size.x-16)
	position.y = clampf(position.y, 15.0, world_size.y-24)
	var displacement: Vector2 = position-previous_position
	if displacement.length() > 0.001:
		facing = founder_animation.direction(displacement,facing)
		pose_timer += delta
		if pose_timer >= 0.13:
			pose_timer = 0.0
			frame_idx = (frame_idx + 1) % 4
	elif sermon_locked:
		pose_timer += delta
		if pose_timer >= 0.30:
			pose_timer = 0.0
			frame_idx = 1 if frame_idx == 0 else 0
	else:
		frame_idx = 0
	advance_animation(delta,displacement)
	founder_animation.apply(sprite,facing)

func speak(seconds: float) -> void:
	speech_remaining = maxf(0.0,seconds)

func advance_animation(delta: float, displacement: Vector2) -> void:
	speech_remaining = maxf(0.0,speech_remaining-delta)
	if speech_remaining>0 and displacement.length()<0.001:
		founder_animation.step(delta,false,true)
	else:
		founder_animation.travel(delta,displacement,29.59)
