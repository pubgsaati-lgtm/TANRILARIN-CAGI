extends SceneTree
func _initialize() -> void:
	var imported = preload("res://scripts/visual/ImportedMaterials.gd")
	imported.reload()
	var doc: Dictionary = imported.document.duplicate(true)
	doc.rooms["karakuyu.material_test"] = {"floor":{"material":"WoodFloor064","tile":96,"angle":0,"wetness":0,"parallax":0,"tint":"#ddaa88"}}
	assert(imported.valid(doc))
	var material: ShaderMaterial = imported.make_material(doc.library.WoodFloor064,doc.rooms["karakuyu.material_test"].floor,Vector2(950,444))
	assert(material.get_shader_parameter("surface_tint")==Color("#ddaa88"))
	assert(material.get_shader_parameter("tile_size")==96.0)
	doc.rooms["karakuyu.material_test"].floor.tint = "invalid"
	assert(not imported.valid(doc))
	print("RoomMaterialRuntimeTest PASS: tint validation, texture and scale parameters")
	quit()
