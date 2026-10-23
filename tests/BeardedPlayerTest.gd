extends SceneTree
func _initialize() -> void:
	var art = load("res://scripts/CharacterVisual.gd")
	var profile: Dictionary = art.PLAYER_PROFILE
	assert(art.kind(profile)=="young_bearded_player")
	assert(art.kind({"age":18,"gender":"male"})=="adult","NPCs keep their original appearance")
	assert(art.texture(profile)!=art.texture({}),"Player must have a dedicated atlas")
	for seated in [false,true]:
		var tex: Texture2D = art.seated_texture(profile) if seated else art.texture(profile)
		assert(tex.get_size()==Vector2(256,64 if seated else 256))
		var img := tex.get_image()
		for row in range(1 if seated else 4):
			for col in range(4):
				var cell := img.get_region(Rect2i(col*64,row*64,64,64))
				var bounds := cell.get_used_rect()
				assert(bounds.end.y==60,"Shared foot baseline")
				assert(bounds.position.x>0 and bounds.end.x<64,"No clipped or neighboring sprite")
				assert(bounds.size.y==42 if seated else bounds.size.y==52,"Consistent pose height")
				assert(cell.get_pixel(0,0).a==0.0,"Genuine alpha background")
	assert(art.texture(profile).get_image().get_data()!=art.texture({}).get_image().get_data())
	print("BEARDED_PLAYER_PASS: distinct player, NPC preserved, 20 bounded transparent anchored cells")
	quit()
