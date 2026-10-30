extends Node2D
func _init() -> void:
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/visual/interior_night.gdshader")
	material = shade
func _draw() -> void:
	draw_rect(Rect2(155,75,970,540),Color.WHITE)
