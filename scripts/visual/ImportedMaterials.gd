extends RefCounted
## Imported canvas materials. Missing AO is white; missing normals are flat.
const SURFACE = preload("res://scripts/visual/MaterialSurface.gd")
const SHADER = preload("res://shaders/visual/interior_surface.gdshader")
static var document: Dictionary = {}
static var textures: Dictionary = {}
static var loaded := false
static var generation := 0

static func reload() -> void:
	document = {}
	textures.clear()
	loaded = true
	generation += 1
	var path := "res://content/living/materials.json"
	if not FileAccess.file_exists(path): return
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))==OK and valid(parser.data): document = parser.data

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema_version")!=1 or not value.get("library") is Dictionary or not value.get("rooms") is Dictionary: return false
	if value.library.size()>32 or value.rooms.size()>100: return false
	for identifier in value.library:
		var entry = value.library[identifier]
		if not entry is Dictionary or not entry.get("maps") is Dictionary or not entry.maps.has("color"): return false
		for key in entry.maps:
			if key not in ["color","normal","roughness","ao","displacement"] or not valid_reference(entry.maps[key]): return false
	for room in value.rooms:
		if not value.rooms[room] is Dictionary: return false
		for slot in value.rooms[room]:
			var entry = value.rooms[room][slot]
			if slot not in ["floor","wall"] or not entry is Dictionary or not value.library.has(entry.get("material")): return false
			if entry.has("tint") and (not entry.tint is String or not Color.html_is_valid(entry.tint)): return false
			for key in ["tile","angle","wetness","parallax"]:
				if not (entry.get(key) is float or entry.get(key) is int) or not is_finite(entry[key]): return false
			if entry.tile<16 or entry.tile>1024 or absf(entry.angle)>180 or entry.wetness<0 or entry.wetness>1 or entry.parallax<0 or entry.parallax>0.04: return false
	return true

static func valid_reference(value: Variant) -> bool:
	if not value is Dictionary: return false
	if value.has("png"): return value.png is String and value.png.length()<=16000000 and value.png.begins_with("iVBORw0KGgo")
	var path = value.get("path","")
	return path is String and path.begins_with("res://assets/") and path.ends_with(".png") and not ".." in path and not "\\" in path

static func texture(reference: Dictionary) -> Texture2D:
	var key := str(reference.hash())
	if textures.has(key): return textures[key]
	var data: PackedByteArray
	if reference.has("png"): data = Marshalls.base64_to_raw(reference.png)
	elif FileAccess.file_exists(reference.get("path","")): data = FileAccess.get_file_as_bytes(reference.path)
	if data.size()<24 or data.size()>12000000: return null
	var width := (int(data[16])<<24)+(int(data[17])<<16)+(int(data[18])<<8)+int(data[19])
	var height := (int(data[20])<<24)+(int(data[21])<<16)+(int(data[22])<<8)+int(data[23])
	if width<1 or width>4096 or height<1 or height>4096: return null
	var image := Image.new()
	if image.load_png_from_buffer(data)!=OK: return null
	var result := ImageTexture.create_from_image(image)
	textures[key] = result
	return result

static func make_material(entry: Dictionary, settings: Dictionary, size: Vector2) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = SHADER
	for map in entry.get("maps",{}):
		result.set_shader_parameter("height_map" if map=="displacement" else map+"_map",texture(entry.maps[map]))
	result.set_shader_parameter("surface_size",size)
	result.set_shader_parameter("tile_size",float(settings.get("tile",160)))
	result.set_shader_parameter("surface_tint",Color(settings.get("tint","#ffffff")))
	result.set_shader_parameter("rotation_angle",deg_to_rad(float(settings.get("angle",0))))
	result.set_shader_parameter("wetness",float(settings.get("wetness",0)))
	result.set_shader_parameter("parallax",float(settings.get("parallax",0)))
	return result

static func has_custom_surface(room: String, slot: String) -> bool:
	if not loaded: reload()
	return not document.get("rooms",{}).get(room,{}).get(slot,{}).is_empty()

static func settings_for(room: String, slot: String) -> Dictionary:
	if not loaded: reload()
	var custom: Dictionary = document.get("rooms",{}).get(room,{}).get(slot,{})
	if not custom.is_empty(): return custom
	return preload("res://scripts/life/ReadyBuildings.gd").surface(room,slot)

static func surface(canvas: CanvasItem, room: String, slot: String, area: Rect2, exclusions: Array[Rect2] = []) -> bool:
	if not loaded: reload()
	var settings: Dictionary = settings_for(room,slot)
	var name := "ImportedSurface_"+slot+"_"+str(hash(str(area)))
	var node := canvas.get_node_or_null(name)
	if settings.is_empty():
		if node!=null: node.visible = false
		return false
	var signature := room+":"+str(settings.hash())+":"+str(generation)+":"+str(exclusions.hash())
	if node!=null and node.get_meta("surface_signature","")==signature:
		node.visible = true
		return true
	var entry: Dictionary = document.get("library",{}).get(settings.get("material",""),{})
	if entry.is_empty() or texture(entry.get("maps",{}).get("color",{}))==null: return false
	if node==null:
		node = SURFACE.new()
		node.name = name
		node.show_behind_parent = true
		canvas.add_child(node)
	node.visible = true
	node.configure(area,exclusions,make_material(entry,settings,area.size))
	node.set_meta("surface_signature",signature)
	return true

static func clear_surfaces(canvas: CanvasItem) -> void:
	for child in canvas.get_children():
		if str(child.name).begins_with("ImportedSurface_"): child.visible = false
