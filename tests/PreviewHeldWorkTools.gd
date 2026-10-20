extends SceneTree
class Gallery extends Control:
	func _draw() -> void:
		draw_rect(Rect2(0,0,960,640),Color("25302e"))
		var jobs := ["Oduncu","Çiftçi","Demirci","Madenci","Balıkçı","Avcı"]
		for row in range(6):
			for facing in range(4):
				var at := Vector2(110+facing*235,100+row*100)
				var profile := {"age":70,"gender":"male","job":jobs[row]}
				var tool: Dictionary = preload("res://scripts/life/ActionVisual.gd").work_tool(jobs[row],0.4,facing)
				if facing==3: preload("res://scripts/HeldWorkTool.gd").paint(self,at,tool)
				preload("res://scripts/CharacterVisual.gd").paint(self,at,profile,2,facing,0)
				if facing!=3: preload("res://scripts/HeldWorkTool.gd").paint(self,at,tool)
				draw_string(ThemeDB.fallback_font,at+Vector2(-45,20),jobs[row],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)

func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(960,640)
	root.add_child(Gallery.new())
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/held-work-tools-gpu.png")
	print("HELD_WORK_TOOLS_GPU_PREVIEW_PASS")
	quit()
