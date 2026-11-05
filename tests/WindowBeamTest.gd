extends SceneTree
func _initialize():
	var beam = preload("res://scripts/visual/WindowBeam.gd")
	var bounds := Rect2(180,190,330,410)
	for sun in [0.0,1.0]:
		for slant in [-0.48,0.48]:
			var patches: Array = beam.patches(Vector2(390,175),bounds,sun,slant)
			assert(not patches.is_empty())
			for patch in patches:
				assert(patch.alpha>0 and patch.alpha<=0.75)
				for point in patch.polygon: assert(bounds.grow(0.01).has_point(point),"Light crossed partition")
	var patches: Array = beam.patches(Vector2(390,175),Rect2(0,190,1280,500),1.0)
	assert(patches[1].polygon[0].x>patches[0].polygon[0].x,"Light must project diagonally")
	assert(patches[1].alpha<patches[0].alpha,"Light must fade with distance")
	var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://content/living/floorplans.json"))
	for plan in catalog.plans.values():
		for floor_data in plan.floors:
			for raw in floor_data.get("rooms",[]):
				var r=raw.rect
				for point in floor_data.get("windows",[]):
					for slope in [-2.0,-0.48,0.0,0.48,2.0]:
						for patch in beam.patches(Vector2(point[0],point[1]),Rect2(r[0],r[1],r[2],r[3]),0.5,slope):
							assert(not Geometry2D.triangulate_polygon(patch.polygon).is_empty(),"Degenerate beam")
	print("PASS WindowBeamTest: diagonal, fade, day/night, both directions, room clipping")
	quit()
