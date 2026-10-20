extends SceneTree
func _initialize() -> void:
	var art = load("res://scripts/WorkAnimation.gd")
	var profiles := [{"job":"Oduncu","gender":"male"},{"job":"Çiftçi","gender":"female"},{"job":"Demirci","gender":"male"}]
	for profile in profiles:
		assert(art.available(profile))
		var tex: Texture2D = art.texture(profile)
		assert(tex.get_size()==Vector2(384,384))
		var image := tex.get_image()
		for row in range(4):
			var hashes: Dictionary = {}
			for col in range(4):
				var pose := image.get_region(Rect2i(col*96,row*96,96,96))
				var bounds := pose.get_used_rect()
				assert(bounds.size.x>10 and bounds.size.y>30)
				assert(bounds.position.x>0 and bounds.end.x<96 and bounds.position.y>0 and bounds.end.y<96,"No clipping or neighboring frame bleed")
				hashes[hash(pose.get_data())] = true
			assert(hashes.size()>=3,"Distinct work poses, not repeated idle frames")
		var sprite := Sprite2D.new()
		assert(art.apply(sprite,profile,0,0.4,2))
		assert(sprite.frame==10 and sprite.offset==Vector2(0,-40))
		sprite.free()
	assert(not art.available({"job":"Balıkçı"}))
	assert(not art.available({"job":"Oduncu","age":70}))
	assert(not art.available({"job":"Çiftçi","gender":"male"}))
	assert(art.texture({"job":"Balıkçı"})==null)
	assert(art.frame_at(0.8,3)==12)
	print("WORK_ANIMATION_PASS: 48 painted directional poses; exact identity coverage; safe fallback")
	quit()
