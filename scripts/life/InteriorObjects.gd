extends "res://scripts/life/LifeService.gd"
const BEHAVIORS := ["decor","bookshelf","seat","fireplace","door","altar","bed","standing","stair","light_switch"]
const RENDER_LAYERS := ["floor","wall","object","ceiling"]
const STROKES = preload("res://scripts/life/CollisionStrokes.gd")

static func furniture_defaults(source: Dictionary) -> Dictionary:
	var item: Dictionary = source.duplicate(true)
	if item.get("asset","") in ["res://assets/packs/dergah-kit/divan.png","res://assets/packs/room-kit/divan.png"] and item.get("behavior","")=="decor" and not item.has("seatable"):
		item.behavior = "seat"
		item.seatable = true
		item.layer = "object"
		if not item.has("seat_boxes"): item.seat_boxes = [{"x":0,"y":0,"width":maxf(8,float(item.width)/2),"height":maxf(8,float(item.height)/4)}]
	return item

# Legacy imported rooms have no layer: infer without rewriting the player's JSON.
static func render_layer(item: Dictionary) -> String:
	var defined: String = str(item.get("layer",""))
	if defined in RENDER_LAYERS: return defined
	var file: String = str(item.get("asset","")).get_file().to_lower()
	for hint in ["hali","kilim","seccade","carpet","rug","floor","zemin","tile"]:
		if hint in file: return "floor"
	for hint in ["avize","chandelier","sarkit","asma_kandil","pendant"]:
		if hint in file: return "ceiling"
	for hint in ["mihrap","duvar","vitray","pencere","window","hat_levha","wall_","sconce","mumluk"]:
		if hint in file: return "wall"
	return "object"
var window_lights: Dictionary = {}
var rooms: Dictionary = {}
var collision_paths: Dictionary = {}
var error := ""

func setup(system) -> void:
	super.setup(system)
	load_config("res://content/living/interiors.json")

static func valid(item: Variant) -> bool:
	if not item is Dictionary: return false
	if not preload("res://scripts/life/AreaLightSwitch.gd").valid(item): return false
	if item.get("behavior","")=="stair":
		var target: Variant = item.get("target_floor",null)
		if not (target is int or target is float) or not is_finite(float(target)) or float(target) not in [0.0,1.0]: return false
	if item.has("effect") and not preload("res://scripts/life/InteriorEffects.gd").valid(item.effect): return false
	if not item.get("id") is String or item.id.is_empty() or item.id.length()>80 or item.get("behavior") not in BEHAVIORS: return false
	if item.has("layer") and item.layer not in RENDER_LAYERS: return false
	if item.has("seatable") and not item.seatable is bool: return false
	if item.has("seat_count"):
		var seat_count: Variant = item.seat_count
		if not (seat_count is int or seat_count is float) or not is_finite(float(seat_count)) or float(seat_count)!=floorf(float(seat_count)) or seat_count<1 or seat_count>6: return false
	if item.has("seat_facing"):
		var direction: Variant = item.seat_facing
		if not (direction is int or direction is float) or not is_finite(float(direction)) or float(direction)!=floorf(float(direction)) or direction<0 or direction>7: return false
	if item.has("seat_boxes"):
		if not item.seat_boxes is Array or item.seat_boxes.size()>6: return false
		for box in item.seat_boxes:
			if not box is Dictionary: return false
			for field in ["x","y","width","height"]:
				var coord: Variant = box.get(field,null)
				if not (coord is float or coord is int) or not is_finite(float(coord)): return false
			var w: float = float(box.width)
			var h: float = float(box.height)
			if w<8 or h<8 or w>float(item.width) or h>float(item.height): return false
			if absf(float(box.x))+w/2>float(item.width)/2+0.01 or absf(float(box.y))+h/2>float(item.height)/2+0.01: return false
	if item.has("warp"):
		if not item.warp is Array or item.warp.size()!=9: return false
		for point in item.warp:
			if not point is Array or point.size()!=2: return false
			for coordinate in point:
				if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)) or absf(float(coordinate))>600.0: return false
		for row in range(2):
			for column in range(2):
				var tl: int = row*3+column
				var triangles: Array = [[tl,tl+1,tl+4],[tl,tl+4,tl+3]]
				for triangle in triangles:
					var a: Vector2 = Vector2(item.warp[triangle[0]][0],item.warp[triangle[0]][1])
					var b: Vector2 = Vector2(item.warp[triangle[1]][0],item.warp[triangle[1]][1])
					var c: Vector2 = Vector2(item.warp[triangle[2]][0],item.warp[triangle[2]][1])
					if (b-a).cross(c-a)<=5.0: return false
	if not item.get("asset") is String or not item.asset.begins_with("res://assets/") or not item.asset.to_lower().ends_with(".png") or ".." in item.asset or "\\" in item.asset: return false
	for spec in [["x",120,1160],["y",55,620],["width",16,400],["height",16,400],["angle",-180,180],["z",-20,20]]:
		var value = item.get(spec[0])
		if not (value is int or value is float) or not is_finite(value) or value<spec[1] or value>spec[2]: return false
	for field in ["flip_x","flip_y","solid"]:
		if not item.get(field) is bool: return false
	if not item.get("collision") is Dictionary: return false
	for field in ["width","height"]:
		var value = item.collision.get(field)
		if not (value is int or value is float) or not is_finite(value) or value<1 or value>400: return false
	return true

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary: return false
	var document: Dictionary = parser.data
	if document.get("schema_version")!=1 or not document.get("rooms") is Dictionary or document.rooms.size()>100: return false
	if not STROKES.valid_paths(document.get("collision_paths",null),1280,720): return false
	if not preload("res://scripts/visual/InteriorWindowLight.gd").valid(document.get("window_lights",{})): return false
	for room in document.rooms:
		if not room is String or room.is_empty() or not document.rooms[room] is Array or document.rooms[room].size()>100: return false
		var identifiers: Array = []
		for item in document.rooms[room]:
			if not valid(item) or item.id in identifiers or not FileAccess.file_exists(item.asset):
				error = "İç mekân nesnesi geçersiz: "+str(room)
				return false
			identifiers.append(item.id)
	rooms = document.rooms.duplicate(true)
	for room_id in rooms:
		for index in range(rooms[room_id].size()): rooms[room_id][index] = furniture_defaults(rooms[room_id][index])
	collision_paths = document.get("collision_paths",{}).duplicate(true)
	window_lights = document.get("window_lights",{}).duplicate(true)
	error = ""
	return true

func apply(room) -> void:
	var room_key: String = str(life.home_id)+(".floor_"+str(room.current_floor) if room.current_floor>0 else "")
	if not rooms.has(room_key): return
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	var signature: String = JSON.stringify(rooms[room_key])
	var signature_key: String = "studio_signature" if room.current_floor==0 else "studio_signature_floor_"+str(room.current_floor)
	if property.get(signature_key,"")==signature: return
	var retained: Array[Dictionary] = []
	for item in room.furniture:
		if not item.has("studio_id") or life.library.shelf_count(life.home_id,str(item.studio_id))>0: retained.append(item)
	for raw_spec in rooms[room_key]:
		var spec: Dictionary = raw_spec.duplicate(true)
		if room.current_floor>0: spec.id = "floor_%d_" % room.current_floor+str(spec.id)
		if spec.behavior!="bookshelf" and life.library.shelf_count(life.home_id,str(spec.id))>0: continue
		retained = retained.filter(func(item): return item.get("studio_id","")!=spec.id)
		var item: Dictionary = spec.duplicate(true)
		item.studio_id = spec.id
		item.type = {"decor":7,"bookshelf":6,"seat":1,"fireplace":4,"door":3,"altar":3,"bed":0,"standing":7,"stair":7,"light_switch":7}[spec.behavior]
		if spec.behavior=="standing": item.solid=false; item.seatable=false
		item.rotation = 0
		retained.append(item)
	room.furniture = retained
	property[signature_key] = signature

func stroke_blocked(room_id: String, point: Vector2) -> bool:
	return STROKES.blocks(collision_paths.get(room_id,[]),point,9.0)

func rect(item: Dictionary) -> Rect2:
	var dimensions := Vector2(item.collision.width,item.collision.height)
	var angle := deg_to_rad(float(item.angle))
	var bounds := Vector2(absf(cos(angle))*dimensions.x+absf(sin(angle))*dimensions.y,absf(sin(angle))*dimensions.x+absf(cos(angle))*dimensions.y)
	return Rect2(Vector2(item.x,item.y)-bounds/2,bounds)

func draw(canvas: CanvasItem, item: Dictionary) -> void:
	if item.get("behavior","")=="standing": return
	var identifier: String = "studio:"+str(item.asset)
	life.visuals.entries[identifier] = {"world":{"path":item.asset}}
	var texture: Texture2D = life.visuals.texture_for(identifier)
	if texture==null: return
	texture = preload("res://scripts/visual/UnlitLampVisual.gd").texture(item,texture)
	canvas.draw_set_transform(Vector2(item.x,item.y),deg_to_rad(float(item.angle)),Vector2(-1 if item.flip_x else 1,-1 if item.flip_y else 1))
	var finish=preload("res://scripts/visual/FurnitureFinish.gd")
	var tint: Color=finish.tint(canvas)
	finish.shadow(canvas,item)
	if item.has("warp") and item.warp is Array and item.warp.size()==9:
		# Render the same four quads/eight textured triangles used by Toolkit.
		# Local coordinates are centred on the asset; UV coordinates use pixels.
		var texture_size: Vector2 = texture.get_size()
		for row in range(2):
			for column in range(2):
				var tl: int = row*3+column
				var triangles: Array = [[tl,tl+1,tl+4],[tl,tl+4,tl+3]]
				for triangle in triangles:
					var corners := PackedVector2Array()
					var uvs := PackedVector2Array()
					for index in triangle:
						corners.append(Vector2(float(item.warp[index][0]),float(item.warp[index][1])))
						uvs.append(Vector2(float(index%3)*texture_size.x/2.0,float(floori(float(index)/3.0))*texture_size.y/2.0))
					canvas.draw_polygon(corners,PackedColorArray([tint,tint,tint]),uvs,texture)
	else:
		canvas.draw_texture_rect(texture,Rect2(-Vector2(item.width,item.height)/2,Vector2(item.width,item.height)),false,tint)
	preload("res://scripts/life/InteriorEffects.gd").draw(canvas,item,canvas.effect_time,canvas.fire_lit)
	canvas.draw_set_transform(Vector2.ZERO)

func interact(item: Dictionary) -> bool:
	match item.get("behavior",""):
		"bookshelf":
			life.library.open_shelf(item)
			return true
		"door":
			game._toast(life.hidden_rooms.traverse().reason)
			return true
		"altar":
			life.open("research")
			return true
	return false
