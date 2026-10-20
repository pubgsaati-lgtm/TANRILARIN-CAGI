extends RefCounted
## Assigns real PNG albedo/AO and normal/roughness packs to the existing world.
## No changes to navigation, collision, NPCs or save logic.
const TERRAIN = preload("res://shaders/graphics/PainterlyTerrain.gdshader")
const ARCHITECTURE = preload("res://shaders/graphics/PainterlyArchitecture.gdshader")
const STONE_COLOR = preload("res://assets/graphics/painterly/road_cobble.png")
const GRASS_COLOR = preload("res://assets/graphics/painterly/ground_grass.png")
const STONE_NORMAL = preload("res://assets/graphics/materials/stone_normal_rough.png")
const WOOD_COLOR = preload("res://assets/graphics/painterly/wood_planks.png")
const WOOD_NORMAL = preload("res://assets/graphics/materials/wood_normal_rough.png")

static func connect_ground(ground: Sprite2D) -> void:
    if ground == null or ground.texture == null: return
    var shader_material := ShaderMaterial.new()
    shader_material.shader = TERRAIN
    shader_material.set_shader_parameter("stone_albedo_ao", STONE_COLOR)
    shader_material.set_shader_parameter("grass_albedo", GRASS_COLOR)
    shader_material.set_shader_parameter("stone_normal_rough", STONE_NORMAL)
    shader_material.set_shader_parameter("source_size", ground.texture.get_size())
    shader_material.set_shader_parameter("texture_strength", 0.91)
    shader_material.set_shader_parameter("ao_strength", 0.48)
    ground.material = shader_material
    ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func set_weather(ground: Sprite2D, rain: float, snow: float) -> void:
    if ground == null or not ground.material is ShaderMaterial: return
    var shader_material: ShaderMaterial = ground.material
    shader_material.set_shader_parameter("wetness", clampf(rain, 0.0, 1.0))
    shader_material.set_shader_parameter("snow_cover", clampf(snow, 0.0, 1.0))

static func floor_texture() -> Texture2D:
    return WOOD_COLOR

static func stone_texture() -> Texture2D:
    return STONE_COLOR

static func house_material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = ARCHITECTURE
    mat.set_shader_parameter("stone_albedo_ao", STONE_COLOR)
    mat.set_shader_parameter("stone_normal_rough", STONE_NORMAL)
    mat.set_shader_parameter("wood_albedo_ao", WOOD_COLOR)
    mat.set_shader_parameter("wood_normal_rough", WOOD_NORMAL)
    mat.set_shader_parameter("art_amount", 0.10)
    return mat
