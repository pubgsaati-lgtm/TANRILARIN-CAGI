extends SceneTree

func _initialize() -> void:
	var art = load("res://scripts/CharacterVisual.gd")
	var profiles := [
		{}, {"gender":"female"}, {"age":8},
		{"uid":"village:elder","age":67,"gender":"male"},
		{"uid":"village:farmer","age":34,"gender":"female","job":"Çiftçi"},
		{"uid":"village:smith","age":29,"gender":"male","job":"Demirci"},
	]
	var identities: Dictionary = {}
	var silhouettes: Dictionary = {}
	var rendered: Dictionary = {}
	var preview := Image.create(1536,320,false,Image.FORMAT_RGBA8)
	preview.fill(Color("252c28"))
	var preview_column := 0
	for profile in profiles:
		var snapshot: Dictionary = profile.duplicate(true)
		var identity: String = art.kind(profile)
		identities[identity] = true
		var texture: Texture2D = art.texture(profile)
		assert(texture.get_size()==Vector2(256,256))
		assert(texture==art.texture(profile.duplicate(true)),"Cached stable identities survive a profile copy")
		var image := texture.get_image()
		rendered[hash(image.get_data())] = true
		var silhouette := PackedByteArray()
		for y in range(64):
			for x in range(64): silhouette.append(1 if image.get_pixel(x,y).a>0.5 else 0)
		silhouettes[hash(silhouette)] = true
		for row in range(4):
			for col in range(4):
				var bounds := image.get_region(Rect2i(col*64,row*64,64,64)).get_used_rect()
				assert(bounds.end.y==60,"Walking feet must meet shared floor anchor")
				assert(bounds.position.x>0 and bounds.end.x<64,"No frame bleeding")
		var seated: Texture2D = art.seated_texture(profile)
		assert(seated.get_size()==Vector2(256,64))
		preview.blend_rect(image,Rect2i(0,0,256,256),Vector2i(preview_column*256,0))
		preview.blend_rect(seated.get_image(),Rect2i(0,0,256,64),Vector2i(preview_column*256,256))
		preview_column += 1
		for facing in range(4):
			var bounds := seated.get_image().get_region(Rect2i(facing*64,0,64,64)).get_used_rect()
			assert(bounds.end.y==60 and bounds.position.x>0 and bounds.end.x<64)
		assert(profile==snapshot,"Visual selection must not alter saved NPC identity or mechanics")
	assert(identities.size()==6 and rendered.size()==6 and silhouettes.size()==6,"Six actual identities and silhouettes, not palette swaps")
	assert(art.kind({"age":9,"job":"Demirci"})=="child")
	assert(art.kind({"age":70,"gender":"male","job":"Demirci"})=="elder")
	assert(art.kind({},1)=="woman","Legacy skin gender fallback remains")
	assert(art.kind({"gender":"female","job":"Demirci"},0) in ["woman","farmer"])
	var stable := {"uid":"region:42","gender":"female","age":28,"job":"Tüccar"}
	var before: String = art.kind(stable)
	stable["x"] = 900
	stable["money"] = 22
	stable["id"] = 999
	assert(art.kind(stable)==before,"UID selection cannot depend on transient state or local list index")
	DirAccess.make_dir_recursive_absolute("res://.test-runs")
	assert(preview.save_png("res://.test-runs/diversity-atlases.png")==OK)
	print("CHARACTER_DIVERSITY_PASS: six unique identities/silhouettes, 120 anchored poses, UID/age/job/legacy selection")
	quit()
