extends Node2D
var kind := ""
func _draw() -> void:
	match kind:
		"fish":
			# The water zone owns the pond and dock; never stack a second lake here.
			pass
		"stone":
			draw_texture_rect(preload("res://assets/visual/props/quarry.png"),Rect2(-65,-55,130,71),false)
		"field":
			# VillageDecor owns the continuous field beneath this work marker.
			pass
		"forest":
			draw_texture_rect(preload("res://assets/visual/props/lumber.png"),Rect2(-65,-50,130,67),false)
