extends Node2D

var property: Dictionary

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if property.is_empty(): return
	if not property.built:
		draw_rect(Rect2(-75,-50,150,55),Color("76634b"))
		for offset in [-70,70]: draw_rect(Rect2(offset,-65,5,70),Color("c5a46a"))
		if property.has("due") or property.has("construction"):
			var stage := int(property.get("build_stage",0))
			if stage >= 1:
				for offset in range(-60,61,20): draw_rect(Rect2(offset,-75,6,75),Color("997a54"))
			if stage >= 2: draw_rect(Rect2(-65,-60,130,55),Color("9b8b6b"))
			if stage >= 3: draw_colored_polygon(PackedVector2Array([Vector2(-80,-60),Vector2(0,-105),Vector2(80,-60)]),Color("744735"))
	if int(property.damage) > 0:
		draw_rect(Rect2(-48,-65,96,60),Color(0.1,0.07,0.05,0.65))
		draw_line(Vector2(-55,-50),Vector2(50,-5),Color("30241c"),6)
	if property.has("burn_until"):
		for index in range(7):
			var horizontal := -48.0+index*16
			var height := 45.0+18*sin(Time.get_ticks_msec()/140.0+index)
			draw_colored_polygon(PackedVector2Array([Vector2(horizontal-10,-10),Vector2(horizontal,-height),Vector2(horizontal+12,-10)]),Color("e75b24"))
			draw_colored_polygon(PackedVector2Array([Vector2(horizontal-5,-10),Vector2(horizontal,-height*0.65),Vector2(horizontal+6,-10)]),Color("ffd268"))
