extends RefCounted
var entries: Dictionary = {}
var cache: Dictionary = {}
var errors: Array[String] = []

func _init() -> void:
	load_config("res://content/living/visuals.json")

func valid_reference(reference: Variant) -> bool:
	if not reference is Dictionary: return false
	if reference.has("cell"):
		var cell = reference.cell
		if not cell is Array or cell.size()!=4: return false
		for number in cell:
			if not (number is float or number is int) or number!=floorf(number) or number<0 or number>16: return false
		if cell[2]<1 or cell[3]<1 or cell[0]>=cell[2] or cell[1]>=cell[3]: return false
	if reference.has("png"):
		return reference.png is String and reference.png.length()<=1400000 and reference.png.begins_with("iVBORw0KGgo")
	var path = reference.get("path","")
	return path is String and path.begins_with("res://assets/") and path.ends_with(".png") and not ".." in path and not "\\" in path and FileAccess.file_exists(path)

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary: return false
	var document: Dictionary = parser.data
	if document.get("schema_version")!=1 or not document.get("entries") is Dictionary or document.entries.size()>1000: return false
	for identifier in document.entries:
		var entry = document.entries[identifier]
		if not entry is Dictionary: return false
		for slot in ["icon","world"]:
			if entry.has(slot) and not valid_reference(entry[slot]): return false
		for dimension in ["width","height"]:
			var value = entry.get(dimension,64)
			if not (value is int or value is float) or value<16 or value>400: return false
	entries = document.entries.duplicate(true)
	cache.clear()
	return true

func texture_for(identifier: String, slot: String = "world") -> Texture2D:
	var key := identifier+":"+slot
	if cache.has(key): return cache[key]
	var reference: Dictionary = entries.get(identifier,{}).get(slot,{})
	if reference.is_empty(): return null
	var bytes: PackedByteArray = Marshalls.base64_to_raw(reference.png) if reference.has("png") else FileAccess.get_file_as_bytes(reference.path)
	if bytes.size()<24 or bytes.size()>8000000: return null
	var width := (int(bytes[16])<<24)+(int(bytes[17])<<16)+(int(bytes[18])<<8)+int(bytes[19])
	var height := (int(bytes[20])<<24)+(int(bytes[21])<<16)+(int(bytes[22])<<8)+int(bytes[23])
	if width<1 or height<1 or width>4096 or height>4096: return null
	var image := Image.new()
	if image.load_png_from_buffer(bytes)!=OK: return null
	if reference.has("cell"):
		var cell: Array = reference.cell
		var region := Rect2i(int(cell[0]*width/cell[2]),int(cell[1]*height/cell[3]),int(width/cell[2]),int(height/cell[3]))
		image = image.get_region(region)
		var used := image.get_used_rect()
		if used.has_area(): image = image.get_region(used)
	var texture := ImageTexture.create_from_image(image)
	cache[key] = texture
	return texture

func draw_furniture(canvas: CanvasItem, kind: int, area: Rect2) -> bool:
	var texture := texture_for("furniture."+str(kind))
	if texture==null: return false
	var entry: Dictionary = entries.get("furniture."+str(kind),{})
	var width: float = entry.get("width",area.size.x)
	var height: float = entry.get("height",width*texture.get_height()/texture.get_width())
	var origin := Vector2(area.get_center().x-width/2,area.end.y-height)
	if kind==7: origin.y = area.get_center().y-height/2
	canvas.draw_texture_rect(texture,Rect2(origin,Vector2(width,height)),false)
	return true
