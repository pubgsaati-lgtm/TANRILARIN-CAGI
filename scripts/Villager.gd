extends Node2D
class_name CagiVillager
## Single visible villager. Data is owned by Game.gd and kept saveable.
signal arrived(villager: Node2D)
var data: Dictionary = {}
var destination: Vector2
var move_mode := "routine"
var walk_speed := 65.0
var walking := false
var facing := 0
var frame_timer := 0.0
var frame_idx := 0
var sprite: Sprite2D
var bubble: Label
var bubble_timer := 0.0

func setup(profile: Dictionary, skin: int) -> void:
	data = profile.duplicate(true)
	name = "NPC_%s" % str(data.get("id", 0))
	position = Vector2(float(data.get("x", 0)), float(data.get("y", 0)))
	destination = position
	walk_speed = float(data.get("walk_speed", 59))
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/characters/koylu_%d.png" % (skin % 6 + 1))
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = 0
	sprite.offset = Vector2(0, -24)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	bubble = Label.new()
	bubble.text = ""
	bubble.position = Vector2(-65, -82)
	bubble.custom_minimum_size = Vector2(130, 0)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_color_override("font_color", Color("fff0c7"))
	bubble.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	bubble.add_theme_constant_override("shadow_offset_x", 1)
	bubble.add_theme_constant_override("shadow_offset_y", 2)
	bubble.add_theme_font_size_override("font_size", 12)
	add_child(bubble)

func go_to(where: Vector2, mode_name: String) -> void:
	destination = where
	move_mode = mode_name

func say(message: String, seconds: float = 3.0) -> void:
	bubble.text = message
	bubble_timer = seconds

func _process(delta: float) -> void:
	if bubble_timer > 0.0:
		bubble_timer -= delta
		if bubble_timer <= 0.0:
			bubble.text = ""
	var dv: Vector2 = destination - position
	walking = dv.length() > 5.0
	if walking:
		var step: Vector2 = dv.normalized() * walk_speed * delta
		position += step if step.length() < dv.length() else dv
		if absf(dv.x) > absf(dv.y):
			facing = 2 if dv.x > 0.0 else 1
		else:
			facing = 0 if dv.y > 0.0 else 3
		frame_timer += delta
		if frame_timer >= 0.13:
			frame_timer = 0.0
			frame_idx = (frame_idx + 1) % 4
	else:
		if move_mode == "arriving":
			move_mode = "waiting"
			arrived.emit(self)
		frame_idx = 0
	if sprite != null:
		sprite.frame = facing * 4 + frame_idx
