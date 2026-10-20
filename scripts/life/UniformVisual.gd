extends Node2D
var person
func _process(_delta: float) -> void: queue_redraw()
func _draw() -> void:
	if person == null or not person.data.has("uniform"): return
	if person.data.get("uniform_mode","daily") == "meeting" and not person.data.has("gathering_venue") and person.move_mode not in ["life_meeting","life_gathering","ritual"]: return
	var uniform: Dictionary = person.data.uniform
	var colors: Dictionary = preload("res://scripts/life/Tailoring.gd").COLORS
	var primary := Color(colors.get(uniform.get("primary",""),"8f293c"))
	var secondary := Color(colors.get(uniform.get("secondary",""),"c8a251"))
	var sway := sin(person.frame_idx*PI/2)*2 if person.walking else 0.0
	if uniform.get("headwear","none") == "cap":
		draw_rect(Rect2(-8,-49,16,7),secondary)
	elif uniform.get("headwear","none") == "hood":
		draw_arc(Vector2(0,-41),11,PI,TAU,16,primary,6)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-34),Vector2(10,-34),Vector2(14+sway,-9),Vector2(-14+sway,-9)]),primary)
	draw_rect(Rect2(-11,-24,22,3),secondary)
	if uniform.get("style") == "robe_trousers": draw_line(Vector2(0,-17),Vector2(sway,-8),secondary,2)
	if uniform.get("emblem") == "circle": draw_arc(Vector2(0,-29),3,0,TAU,12,secondary,1)
	else:
		draw_line(Vector2(-3,-29),Vector2(3,-29),secondary,1)
		draw_line(Vector2(0,-32),Vector2(0,-26),secondary,1)
