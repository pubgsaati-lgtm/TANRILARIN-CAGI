extends Node2D

var property: Dictionary

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if property.is_empty(): return
	if not property.built:
		var stage: int = clampi(int(property.get("build_stage",0)),0,4)
		var texture: Texture2D = preload("res://assets/visual/props/foundation.png")
		var height := 103.0
		if (property.has("due") or property.has("construction")) and stage >= 1:
			texture = preload("res://assets/visual/props/frame.png")
			height = 150.0
		draw_texture_rect(texture,Rect2(-75,5-height,150,height),false)
		if property.has("construction"):
			# A visible, reversible state indicator; build data lives in the save.
			draw_rect(Rect2(-66,11,132,7),Color("201e1b"))
			draw_rect(Rect2(-64,13,32*stage,3),Color("d9b16c"))
			draw_string(ThemeDB.fallback_font,Vector2(-63,-5),"EV İNŞAATI %d/4" % stage,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("ffe6a4"))
			if stage >= 2:
				draw_line(Vector2(-56,-84),Vector2(-56,-20),Color("8a633e"),3)
				draw_line(Vector2(56,-84),Vector2(56,-20),Color("8a633e"),3)
			if stage >= 3:
				draw_line(Vector2(-56,-84),Vector2(0,-120),Color("a17d56"),4)
				draw_line(Vector2(0,-120),Vector2(56,-84),Color("a17d56"),4)
	if int(property.damage) > 0:
		draw_rect(Rect2(-48,-65,96,60),Color(0.1,0.07,0.05,0.65))
		draw_line(Vector2(-55,-50),Vector2(50,-5),Color("30241c"),6)
	if property.has("burn_until"):
		for index in range(7):
			var horizontal := -48.0+index*16
			var height := 45.0+18*sin(Time.get_ticks_msec()/140.0+index)
			draw_colored_polygon(PackedVector2Array([Vector2(horizontal-10,-10),Vector2(horizontal,-height),Vector2(horizontal+12,-10)]),Color("e75b24"))
			draw_colored_polygon(PackedVector2Array([Vector2(horizontal-5,-10),Vector2(horizontal,-height*0.65),Vector2(horizontal+6,-10)]),Color("ffd268"))
