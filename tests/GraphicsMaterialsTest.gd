extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("run")

func verify(ok: bool, message: String) -> void:
    if not ok: failures.append(message)

func run() -> void:
    var paths := [
        "res://assets/graphics/materials/stone_albedo_ao.png",
        "res://assets/graphics/materials/stone_normal_rough.png",
        "res://assets/graphics/materials/wood_albedo_ao.png",
        "res://assets/graphics/materials/wood_normal_rough.png",
        "res://shaders/graphics/PainterlyTerrain.gdshader",
        "res://shaders/graphics/PainterlyArchitecture.gdshader"
    ]
    for location in paths:
        verify(ResourceLoader.exists(location), "Missing visual material: "+location)
    for path in ["house_0.png","house_1.png","house_2.png","house_3.png","house_4.png","founder_shrine.png","tree_0.png","tree_1.png","tree_2.png","ground_grass.png","road_cobble.png","road_earth.png","wood_planks.png","temple_3q.png","inn_3q.png","forge_3q.png","village_podium.png"]:
        var texture_path := "res://assets/graphics/painterly/" + path
        verify(ResourceLoader.exists(texture_path), "Missing new painterly PNG: "+texture_path)
        var tex: Texture2D = load(texture_path)
        verify(tex != null and tex.get_width() >= 192, "Painterly texture invalid/undersized: "+texture_path)
    var ground := load("res://scripts/World.gd").new()
    root.add_child(ground)
    await process_frame
    var surface = ground.get("painterly_ground")
    verify(surface is Sprite2D, "World terrain sprite is missing")
    if surface is Sprite2D:
        verify(surface.material is ShaderMaterial, "Ground material did not connect")
        if surface.material is ShaderMaterial:
            ground.apply_environment(20.0, 12, "Sonbahar", {"wetness":0.72, "snow_cover":0.0})
            verify(absf(float(surface.material.get_shader_parameter("wetness"))-0.72) < 0.01, "Rain does not update terrain wetness")
    var found_architecture := false
    for item in ground.town_objects:
        if item.get_child_count() < 1: continue
        var candidate = item.get_child(0)
        if candidate is Sprite2D and candidate.material is ShaderMaterial:
            found_architecture = true
            break
    verify(found_architecture, "House sprites did not receive architecture materials")
    for item in ground.town_objects:
        if item is Node2D and item.get_child_count() > 0 and item.get_child(0) is Sprite2D:
            var sample: Sprite2D = item.get_child(0)
            if sample.texture != null and sample.texture.resource_path.contains("/graphics/painterly/"):
                verify(sample.scale.x < 1.0, "HD sprite unexpectedly changed building footprint")
                break
    var shrine := load("res://scripts/CottageExterior.gd").new()
    root.add_child(shrine)
    await process_frame
    verify(shrine.material is ShaderMaterial, "Founder shrine did not receive painterly material")
    shrine.queue_free()
    ground.queue_free()
    await process_frame
    for problem in failures: push_error(problem)
    if failures.is_empty(): print("GraphicsMaterialsTest PASS")
    quit(0 if failures.is_empty() else 1)
