extends SceneTree
func _initialize() -> void:
	var art = load("res://scripts/CharacterVisual.gd")
	for profile in [{},{"gender":"female"},{"age":8}]:
		var texture: Texture2D = art.texture(profile)
		assert(texture.get_size()==Vector2(256,256))
		var image := texture.get_image()
		for row in range(4):
			for col in range(4):
				var cell := image.get_region(Rect2i(col*64,row*64,64,64))
				var bounds := cell.get_used_rect()
				assert(bounds.end.y==60,"All feet must share baseline")
				assert(bounds.position.x>0 and bounds.end.x<64,"No neighboring frame bleed")
		var sitting: Texture2D = art.seated_texture(profile)
		assert(sitting.get_size()==Vector2(256,64))
		for facing in range(4):
			var bounds := sitting.get_image().get_region(Rect2i(facing*64,0,64,64)).get_used_rect()
			assert(bounds.end.y==60 and bounds.position.x>0 and bounds.end.x<64)
	assert(art.direction(Vector2.LEFT)==1)
	assert(art.direction(Vector2.RIGHT)==2)
	assert(art.direction(Vector2.UP)==3)
	assert(art.direction(Vector2.DOWN)==0)
	print("CHARACTER_VISUAL_PASS: three atlases, 60 anchored walking/seated cells, four facings")
	quit()
