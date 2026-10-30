extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if not FileAccess.file_exists("res://scripts/visual/FounderAnimation.gd"):
		push_error("Founder animation controller is missing")
		quit(1)
		return
	var controller = load("res://scripts/visual/FounderAnimation.gd")
	var actor = controller.new()
	var ok: bool = true
	for key in ["idle","walk","sit_down","chair_idle","floor_idle","stand_up","chair_talk","argue","carry_walk","pickup","backward"]:
		var info: Dictionary = controller.clip_info(key)
		var tex: Texture2D = controller.texture(key)
		ok = ok and not info.is_empty() and tex!=null
		if tex!=null:
			ok = ok and tex.get_width()==128*int(info.frames) and tex.get_height()==1024
			var image: Image = tex.get_image()
			for row in range(8):
				for column in range(int(info.frames)):
					var cell: Image = image.get_region(Rect2i(column*128,row*128,128,128))
					var bounds := cell.get_used_rect()
					ok = ok and bounds.has_area() and bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<128 and bounds.end.y<128
	actor.step(0.1,true)
	ok = ok and actor.clip=="walk"
	actor.sit(false)
	ok = ok and actor.clip=="chair_idle" and not actor.locked()
	actor.step(0.1,true)
	ok = ok and actor.clip=="chair_idle"
	actor.step(20,false)
	ok = ok and actor.clip=="chair_idle" and actor.sitting
	actor.stand()
	ok = ok and actor.clip=="idle" and not actor.locked()
	actor.step(20,true)
	ok = ok and not actor.sitting and not actor.locked()
	actor.sit(true)
	ok = ok and actor.clip=="floor_idle"
	actor.reset()
	ok = ok and actor.clip=="idle" and not actor.sitting
	var player = load("res://scripts/Player.gd").new()
	root.add_child(player)
	ok = ok and player.sprite.texture==controller.texture("idle") and player.sprite.hframes==int(controller.clip_info("idle").frames)
	player.free()
	if ok: print("MixamoFounderTest PASS")
	else: push_error("Founder clips, transitions or outdoor integration failed")
	quit(0 if ok else 1)
