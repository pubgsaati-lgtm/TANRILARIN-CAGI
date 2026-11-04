extends RefCounted
## Presentation helpers: no scene transitions, AI, save or collision ownership.
static var anchors: Dictionary = {}
static var glow: Texture2D

static func building(sprite: Sprite2D, kind: String, max_size := Vector2(162,180)) -> void:
	if anchors.is_empty():
		anchors = JSON.parse_string(FileAccess.get_file_as_string("res://assets/visual/buildings/anchors.json"))
	var data: Dictionary = anchors[kind]
	sprite.texture = load("res://assets/visual/buildings/"+kind+".png")
	sprite.centered = false
	sprite.offset = -Vector2(data.door[0],data.door[1])
	var factor: float = minf(max_size.x/float(data.size[0]),max_size.y/float(data.size[1]))
	sprite.scale = Vector2.ONE*factor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

static func light_texture() -> Texture2D:
	if glow == null:
		var gradient := Gradient.new()
		gradient.set_color(0,Color.WHITE)
		gradient.set_color(1,Color(1,1,1,0))
		gradient.add_point(0.25,Color(1,1,1,0.65))
		gradient.add_point(0.6,Color(1,1,1,0.16))
		var texture := GradientTexture2D.new()
		texture.width = 256
		texture.height = 256
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5,0.5)
		texture.fill_to = Vector2(0.5,1.0)
		glow = texture
	return glow

static func configure_lamp(light: PointLight2D, radius_scale: float = 1.5) -> void:
	light.texture = light_texture()
	light.texture_scale = radius_scale
	light.color = Color("#ffd19a")
	light.shadow_enabled = true
	light.shadow_item_cull_mask = 3
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 2.0
	light.shadow_color = Color(0.04,0.04,0.07,0.65)
	light.height = 35.0

static func occluder(parent: Node2D, footprint: Rect2, shadow_mask: int = 1) -> void:
	var shape := OccluderPolygon2D.new()
	shape.polygon = PackedVector2Array([footprint.position,Vector2(footprint.end.x,footprint.position.y),footprint.end,Vector2(footprint.position.x,footprint.end.y)])
	var shadow := LightOccluder2D.new()
	shadow.name = "VisualShadow"
	shadow.occluder = shape
	shadow.occluder_light_mask = shadow_mask
	parent.add_child(shadow)
