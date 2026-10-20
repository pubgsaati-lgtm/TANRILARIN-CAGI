extends RefCounted
## Flat materials only: no isometric artwork, room geometry or collision changes.
static var _textures: Dictionary = {}

static func texture(material: String) -> Texture2D:
	if not _textures.has(material):
		var image := load("res://assets/visual/materials/" + material + ".png") as Texture2D
		if image == null: return null
		_textures[material] = image
	return _textures[material]

static func surface(canvas: CanvasItem, area: Rect2, material: String, tile_size: Vector2, tint := Color.WHITE) -> void:
	var image := texture(material)
	if image == null or not area.has_area(): return
	var source_size := Vector2(image.get_width(), image.get_height())
	for row in range(ceili(area.size.y / tile_size.y)):
		for column in range(ceili(area.size.x / tile_size.x)):
			var tile := Rect2(area.position + Vector2(column,row) * tile_size, tile_size).intersection(area)
			canvas.draw_texture_rect_region(image, tile, Rect2(Vector2.ZERO, tile.size / tile_size * source_size), tint)

static func warmth(canvas: CanvasItem, center: Vector2, radius: float, strength: float = 1.0) -> void:
	# Nested low-alpha rings create a feathered pool without hard light boundaries.
	for ring in range(16,0,-1):
		var fraction := float(ring) / 16.0
		canvas.draw_circle(center, radius * fraction, Color(1.0,0.70,0.35,0.009 * strength * (1.0-fraction*0.65)))
