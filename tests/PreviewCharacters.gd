extends SceneTree
class Gallery extends Control:
	var time := 0.0
	func _process(delta: float) -> void:
		time += delta
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,720),Color("25302e"))
		var art = load("res://scripts/CharacterVisual.gd")
		var font := ThemeDB.fallback_font
		draw_string(font,Vector2(45,45),"GENERATED CHARACTER ATLAS / FOUR DIRECTIONS / FEET & SEATED POSES",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("f2dfb4"))
		var profiles: Array[Dictionary] = [{},{"gender":"female"},{"age":8}]
		for index in range(3):
			var base := Vector2(150,200+index*190)
			for facing in range(4):
				var at := base+Vector2(facing*165,0)
				draw_line(at+Vector2(-42,0),at+Vector2(42,0),Color("728477"),1)
				draw_set_transform(at,0,Vector2(2,2))
				art.paint(self,Vector2.ZERO,profiles[index],0,facing,int(time/0.13)%4)
				draw_set_transform(Vector2.ZERO)
				var label: String = ["DOWN","LEFT","RIGHT","UP"][facing]
				draw_string(font,at+Vector2(-25,26),label,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
			for facing in [1,2]:
				var at := base+Vector2(650+facing*140,0)
				draw_style_box(seat_style(),Rect2(at+Vector2(-22,-10),Vector2(44,16)))
				draw_set_transform(at,0,Vector2(2,2))
				art.paint(self,Vector2.ZERO,profiles[index],0,facing,0,1)
				draw_set_transform(Vector2.ZERO)
				draw_string(font,at+Vector2(-30,26),"SEATED",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	func seat_style() -> StyleBoxFlat:
		var result := StyleBoxFlat.new()
		result.bg_color = Color("8b6147")
		return result
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var gallery := Gallery.new()
	root.add_child(gallery)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/characters-gpu.png")
	print("CHARACTER GPU PREVIEW PASS")
	quit()
