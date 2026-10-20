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
    ground.queue_free()
    await process_frame
    for problem in failures: push_error(problem)
    if failures.is_empty(): print("GraphicsMaterialsTest PASS")
    quit(0 if failures.is_empty() else 1)
