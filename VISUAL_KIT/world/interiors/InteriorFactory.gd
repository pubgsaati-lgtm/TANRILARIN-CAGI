extends RefCounted
const Preset = preload("res://VISUAL_KIT/world/interiors/InteriorPreset.gd")
const TERRAIN := "res://VISUAL_KIT/assets/terrain/"
const PROPS := "res://VISUAL_KIT/assets/props/"
var _textures := {}
func create_room(kind: String, seed: int = 1) -> Node2D:
	if not kind in Preset.KINDS: kind = "lodge"
	var room := Node2D.new()
	room.name = "Interior_" + kind
	room.set_meta("room_kind", kind)
	room.set_meta("spawn", Vector2(0,150))
	room.set_meta("exit", Vector2(0,270))
	room.set_meta("bounds", Rect2(-500,-240,1000,520))
	room.set_meta("seed", seed)
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -10
	room.add_child(ground)
	var floor_material := "wood" if kind in ["inn", "cottage"] else "stone"
	room.set_meta("floor_material", floor_material)
	var floor := _polygon("Floor", PackedVector2Array([Vector2(-550,0),Vector2(0,-275),Vector2(550,0),Vector2(0,275)]), floor_material, PackedVector2Array([Vector2(0,2048),Vector2(0,0),Vector2(2048,0),Vector2(2048,2048)]))
	ground.add_child(floor)
	var rug := _polygon("Carpet", PackedVector2Array([Vector2(-265,20),Vector2(0,-112.5),Vector2(265,20),Vector2(0,152.5)]), "carpet", PackedVector2Array([Vector2(0,512),Vector2(0,0),Vector2(512,0),Vector2(512,512)]))
	ground.add_child(rug)
	var walls := Node2D.new()
	walls.name = "Walls"
	walls.z_index = -5
	room.add_child(walls)
	_wall(walls, "BackLeft", Vector2(-550,0), Vector2(0,-275), 220)
	_wall(walls, "BackRight", Vector2(0,-275), Vector2(550,0), 220)
	# Front returns are low, cut away entirely around the central entrance.
	_wall(walls, "FrontLeft", Vector2(-550,0), Vector2(-85,232.5), 42)
	_wall(walls, "FrontRight", Vector2(85,232.5), Vector2(550,0), 42)
	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	room.add_child(actors)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var layout := Preset.furniture(kind)
	for index in range(layout.size()):
		var entry: Array = layout[index]
		_prop(actors, str(entry[0]), entry[1], float(entry[2]), index, rng)
	# Architectural pillars stand at the rear corners and produce real shadows.
	for point in [Vector2(-485,-5),Vector2(485,-5)]:
		var pillar := Node2D.new()
		pillar.name = "PillarWest" if point.x < 0.0 else "PillarEast"
		pillar.position = point
		actors.add_child(pillar)
		pillar.add_child(_polygon("Beam", PackedVector2Array([Vector2(-10,0),Vector2(10,0),Vector2(10,-205),Vector2(-10,-205)]), "wood"))
		_collision(pillar, 12.0)
		_occluder(pillar, Vector2(18,18))
	var light := _light(1.05, 1550.0)
	light.name = "RoomLight"
	light.position = Vector2(0,-85)
	room.add_child(light)
	return room
func _texture(path: String) -> Texture2D:
	if _textures.has(path): return _textures[path]
	var texture: Texture2D
	# Direct PNG fallback makes the portable kit usable before editor import.
	if ResourceLoader.exists(path): texture = load(path) as Texture2D
	if texture == null and FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image != null: texture = ImageTexture.create_from_image(image)
	if texture != null: _textures[path] = texture
	return texture
func _polygon(label: String, points: PackedVector2Array, material_name: String, coordinates: PackedVector2Array = PackedVector2Array()) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.name = label
	polygon.polygon = points
	polygon.texture = _texture(TERRAIN + material_name + ".png")
	polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if coordinates.is_empty():
		for point in points: coordinates.append(point * 1.5)
	polygon.uv = coordinates
	var shader_path := "res://VISUAL_KIT/shaders/surface.gdshader"
	if ResourceLoader.exists(shader_path):
		var shader := load(shader_path) as Shader
		if shader != null:
			var material := ShaderMaterial.new()
			material.shader = shader
			for map_name in ["normal", "ao", "roughness"]:
				var map_texture := _texture(TERRAIN + material_name + "_" + map_name + ".png")
				if map_texture != null: material.set_shader_parameter(map_name + "_map", map_texture)
			material.set_shader_parameter("wetness", 0.0)
			material.set_shader_parameter("snow_amount", 0.0)
			material.set_shader_parameter("ao_strength", 0.45)
			material.set_shader_parameter("normal_strength", 0.65)
			material.set_shader_parameter("roughness", 0.85)
			polygon.material = material
	return polygon
func _wall(parent: Node2D, label: String, a: Vector2, b: Vector2, height: float) -> void:
	var up := Vector2(0,-height)
	var length := a.distance_to(b)
	var wall := _polygon(label, PackedVector2Array([a,b,b+up,a+up]), "wall", PackedVector2Array([Vector2(0,height*2.0),Vector2(length*2.0,height*2.0),Vector2(length*2.0,0),Vector2(0,0)]))
	parent.add_child(wall)
	var trim := _polygon("TimberCap", PackedVector2Array([a+up,b+up,b+up+Vector2(0,12),a+up+Vector2(0,12)]), "wood")
	wall.add_child(trim)
	var base := _polygon("StoneSkirt", PackedVector2Array([a,b,b+Vector2(0,-15),a+Vector2(0,-15)]), "stone")
	wall.add_child(base)
	var collision := StaticBody2D.new()
	collision.name = "Boundary"
	var shape := CollisionShape2D.new()
	var segment := SegmentShape2D.new()
	segment.a = a
	segment.b = b
	shape.shape = segment
	collision.add_child(shape)
	wall.add_child(collision)
func _prop(parent: Node2D, kind: String, point: Vector2, size: float, index: int, rng: RandomNumberGenerator) -> void:
	var prop := Node2D.new()
	prop.name = kind.capitalize() + str(index)
	prop.position = point
	prop.set_meta("prop_kind", kind)
	parent.add_child(prop)
	var sprite := Sprite2D.new()
	sprite.name = "Art"
	sprite.texture = _texture(PROPS + kind + ".png")
	var target_height := 75.0
	match kind:
		"bookcase": target_height = 152.0
		"banner": target_height = 170.0
		"fireplace": target_height = 126.0
		"bed": target_height = 115.0
		"plant": target_height = 100.0
		"cushion": target_height = 42.0
		"tea_table": target_height = 67.0
		"crates": target_height = 85.0
	if sprite.texture != null:
		sprite.offset.y = -sprite.texture.get_height() * 0.5 + 8.0
		var ratio := target_height * size / float(sprite.texture.get_height())
		sprite.scale = Vector2(ratio,ratio)
	sprite.modulate = Color(1.0, rng.randf_range(0.93,1.0), rng.randf_range(0.85,0.94))
	prop.add_child(sprite)
	if kind != "banner":
		var radius := 20.0 * size
		if kind in ["candle", "lantern", "plant"]: radius = 10.0 * size
		if kind == "bed": radius = 35.0 * size
		_collision(prop, radius)
		if kind != "cushion": _occluder(prop,Vector2(radius*1.4,radius*0.75))
	if kind in ["candle", "lantern", "fireplace"]:
		var flame := _light(0.55 if kind != "fireplace" else 0.85, 420.0 if kind != "fireplace" else 610.0)
		flame.position.y = -target_height * size * 0.7
		prop.add_child(flame)
func _collision(parent: Node2D, radius: float) -> void:
	var body := StaticBody2D.new()
	body.name = "Body"
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	body.add_child(shape)
	parent.add_child(body)
func _occluder(parent: Node2D, footprint: Vector2) -> void:
	var occluder := LightOccluder2D.new()
	occluder.name = "Occluder"
	var shape := OccluderPolygon2D.new()
	shape.polygon = PackedVector2Array([Vector2(-footprint.x,0),Vector2(0,-footprint.y),Vector2(footprint.x,0),Vector2(0,footprint.y)])
	occluder.occluder = shape
	parent.add_child(occluder)
func _light(energy: float, diameter: float) -> PointLight2D:
	var light := PointLight2D.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.4),Color(1,1,1,0)])
	gradient.offsets = PackedFloat32Array([0,0.4,1])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1,0.5)
	light.texture = texture
	light.texture_scale = diameter / 256.0
	light.color = Color("ffb65b")
	light.energy = energy
	light.set_meta("base_energy", energy)
	light.shadow_enabled = true
	light.shadow_filter = PointLight2D.SHADOW_FILTER_PCF5
	light.shadow_color = Color(0.08,0.035,0.02,0.62)
	light.add_to_group("visual_lights")
	return light
