extends SceneTree
class Gallery extends Control:
	var time := 0.0
	func _process(delta: float) -> void:
		time += delta
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,720),Color("25302e"))
		var art = load("res://scripts/WorkAnimation.gd")
		var font := ThemeDB.fallback_font
		draw_string(font,Vector2(40,40),"PAINTED WORK CYCLES / AXE - HOE - HAMMER / FOUR DIRECTIONS",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("f2dfb4"))
		var profiles := [{"job":"Oduncu","gender":"male"},{"job":"Çiftçi","gender":"female"},{"job":"Demirci","gender":"male"}]
		for i in range(3):
			for facing in range(4):
				var at := Vector2(200+facing*280,220+i*215)
				draw_line(at-Vector2(80,0),at+Vector2(80,0),Color("728477"))
				var tex: Texture2D = art.texture(profiles[i])
				var frame: int = art.frame_at(time,facing)
				draw_texture_rect_region(tex,Rect2(at-Vector2(96,176),Vector2(192,192)),Rect2(Vector2(frame%4,facing)*96,Vector2(96,96)))
				draw_string(font,at+Vector2(-55,28),str(profiles[i].job)+" / "+str(facing),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.WHITE)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	root.add_child(Gallery.new())
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/work-animation-gpu.png")
	print("WORK ANIMATION GPU PREVIEW PASS")
	quit()
