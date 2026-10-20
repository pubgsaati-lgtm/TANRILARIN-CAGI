extends SceneTree

func _initialize() -> void:
	var graves = load("res://scripts/life/GraveVisual.gd")
	assert(not graves.record_visible({"region":"karakuyu","buried":false},"karakuyu"))
	assert(not graves.record_visible({"region":"sile","buried":true},"karakuyu"))
	assert(graves.record_visible({"region":"karakuyu","buried":true},"karakuyu"))
	for name in ["cemetery_perimeter","gravestone","sheep"]:
		var image := Image.load_from_file("res://assets/visual/village/"+name+".png")
		assert(image != null and image.get_width()>1000)
		assert(image.get_pixel(0,0).a == 0.0,"Asset background must be true alpha")
		assert(image.get_used_rect().size.x>100)
		if name == "cemetery_perimeter":
			for x in range(3,8):
				for y in range(3,7):
					assert(image.get_pixel(int(image.get_width()*x/10.0),int(image.get_height()*y/10.0)).a == 0.0,"Cemetery interior must remain empty")
	var world = load("res://scripts/World.gd").new()
	for at: Vector2 in world.MARKET_DISPLAYS:
		assert(at.x>2000 and at.y>586 and at.y<700,"Produce belongs to merchant yard, clear of roads")
	world.free()
	print("WORLD_ASSET_PASS: alpha, transparent cemetery interior, burial/region visibility, merchant yard placement")
	quit()
