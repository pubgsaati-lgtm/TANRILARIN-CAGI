extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var surfaces = load("res://scripts/visual/MaterialSurface.gd")
	var pieces: Array[Rect2] = surfaces.subtract(Rect2(0,0,100,100),Rect2(25,25,50,50))
	var area := 0.0
	for piece in pieces:
		area += piece.get_area()
		assert(not piece.intersects(Rect2(25,25,50,50)),"Door/window hole must remain empty")
	assert(area==7500,"Mask must preserve all area outside opening")
	var materials = load("res://scripts/visual/ImportedMaterials.gd")
	materials.reload()
	assert(materials.valid(materials.document))
	assert(not materials.document.library.WoodFloor064.maps.has("ao"),"AO is absent in the supplied ZIP")
	var material: ShaderMaterial = materials.make_material(materials.document.library.WoodFloor064,{"tile":160,"angle":90,"wetness":0,"parallax":0},Vector2(920,422))
	assert(material.get_shader_parameter("color_map")!=null)
	assert(material.get_shader_parameter("normal_map")!=null)
	assert(material.get_shader_parameter("roughness_map")!=null)
	var editor = load("res://scripts/life/WorldEditor.gd")
	var data := {"schema_version":1,"regions":{"karakuyu":[{"id":"test","kind":"prop","asset":"res://assets/objects/well.png","x":300,"y":700,"width":100,"height":100,"angle":0,"solid":true}],"sile":[]}}
	assert(editor.valid(data))
	var world = load("res://scripts/World.gd").new()
	root.add_child(world)
	var original: int = world.prop_footprints.size()
	assert(editor.apply_world(world,data)==1)
	assert(world.prop_footprints.size()==original+1)
	assert(world.nav_grid.is_point_solid(Vector2i(9,21)),"Map collision must affect actual NPC routes")
	assert(editor.apply_world(world,data)==1)
	assert(world.prop_footprints.size()==original+1,"Applying twice must not duplicate collision")
	data.regions.karakuyu[0].asset="res://assets/../project.godot"
	assert(not editor.valid(data))
	world.queue_free()
	print("WorldMaterialRuntimeTest PASS: masks, real maps, route collision and idempotence")
	quit(0)
