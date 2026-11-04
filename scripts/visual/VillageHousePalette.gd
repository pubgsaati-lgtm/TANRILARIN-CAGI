extends RefCounted
## Non-destructive palette correction; original PNGs and alpha are preserved.
static var shared: ShaderMaterial
static func apply(sprite: Sprite2D) -> void:
	if sprite.texture==null or not sprite.texture.resource_path.begins_with("res://assets/packs/anatolian-houses/"): return
	if shared==null:
		shared=ShaderMaterial.new()
		shared.shader=preload("res://shaders/visual/village_house_palette.gdshader")
	sprite.material=shared
