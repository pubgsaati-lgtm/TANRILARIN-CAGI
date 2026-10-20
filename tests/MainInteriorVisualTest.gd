extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path := "res://scripts/visual/MainInteriorMaterials.gd"
	if not FileAccess.file_exists(path):
		push_error("Main interior materials missing")
		quit(1)
		return
	var materials = load(path)
	for material in ["wood", "wall", "carpet"]:
		var texture: Texture2D = materials.texture(material)
		assert(texture != null and texture.get_width() > 0)
	var buildings = load("res://scripts/life/BuildingInteriors.gd")
	assert(buildings.walls("house").is_empty())
	assert(buildings.walls("village_house") == [Rect2(430,190,14,170),Rect2(430,460,14,65)])
	assert(buildings.walls("tekke").size() == 8)
	var effects = load("res://scripts/life/InteriorEffects.gd")
	var fireplace := {"effect":{"kind":"fire","enabled":true},"behavior":"fireplace"}
	assert(effects.active(fireplace,true))
	assert(not effects.active(fireplace,false))
	print("MainInteriorVisualTest PASS: materials, unchanged partitions and fire toggle")
	quit(0)
