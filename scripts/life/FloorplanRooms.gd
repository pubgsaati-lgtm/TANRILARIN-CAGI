extends RefCounted
## Explicit, property-owned floorplans. Legacy properties remain untouched.
const IMPORTED = preload("res://scripts/visual/ImportedMaterials.gd")
static var cached: Dictionary = {}
static var stair_texture: Texture2D
static func catalog() -> Dictionary:
	if cached.is_empty() and FileAccess.file_exists("res://content/living/floorplans.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/floorplans.json"))
		if data is Dictionary: cached = data.get("plans",{})
	return cached
static func area(raw: Array) -> Rect2:
	return Rect2(float(raw[0]),float(raw[1]),float(raw[2]),float(raw[3]))
static func items(raw: Array, prefix: String) -> Array:
	var result: Array = []
	for definition in raw:
		var item: Dictionary = definition.duplicate(true)
		if item.has("behavior"):
			item.studio_id = prefix+str(item.get("id",result.size()))
			item.type = {"decor":7,"bookshelf":6,"seat":1,"fireplace":4,"door":3,"altar":3,"bed":0}.get(item.behavior,7)
			item.rotation = 0
		result.append(item)
	return result
static func valid_saved_item(item: Variant) -> bool:
	if not item is Dictionary: return false
	for key in ["type","x","y","rotation"]:
		var value = item.get(key)
		if not (value is int or value is float) or not is_finite(float(value)): return false
	if float(item.type)!=floorf(float(item.type)) or int(item.type)<0 or int(item.type)>9: return false
	if float(item.rotation)!=floorf(float(item.rotation)) or int(item.rotation)<0 or int(item.rotation)>3: return false
	if float(item.x)<0 or float(item.x)>1280 or float(item.y)<0 or float(item.y)>720: return false
	if item.has("studio_id") or item.has("asset"):
		return item.get("studio_id") is String and preload("res://scripts/life/InteriorObjects.gd").valid(item)
	return true
static func install(property: Dictionary, plan_id: String, definition: Dictionary = {}) -> bool:
	if property.has("floorplan"): return false
	var plan: Dictionary = definition if not definition.is_empty() else catalog().get(plan_id,{})
	if plan.get("floors",[]).is_empty(): return false
	property.floorplan = plan_id
	property.floor_layouts = {}
	property.floor_doors = {}
	property.active_floor = 0
	for index in range(plan.floors.size()):
		property.floor_layouts[str(index)] = items(plan.floors[index].get("items",[]),"ready_f%d_" % index)
		property.floor_doors[str(index)] = {}
		for door in plan.floors[index].get("doors",[]): property.floor_doors[str(index)][str(door.id)] = true
	property.layout = property.floor_layouts["0"].duplicate(true)
	property.furnished = true
	return true
static func property_for(home) -> Dictionary:
	if home.life==null: return {}
	return home.life.state.data.properties.get(home.life.home_id,{})
static func restore(home) -> void:
	var property: Dictionary = property_for(home)
	home.floorplan_id = str(property.get("floorplan",""))
	home.current_floor = clampi(int(property.get("active_floor",0)),0,maxi(0,catalog().get(home.floorplan_id,{}).get("floors",[]).size()-1))
	if not active(home): return
	home.furniture.assign(property.get("floor_layouts",{}).get(str(home.current_floor),property.get("layout",[])).duplicate(true))
static func active(home) -> bool:
	return catalog().has(home.floorplan_id)
static func floor_data(home) -> Dictionary:
	if not active(home): return {}
	return catalog()[home.floorplan_id].floors[home.current_floor]
static func capture(home) -> void:
	if not active(home) or not home.can_edit(): return
	var property: Dictionary = property_for(home)
	property.floor_layouts[str(home.current_floor)] = home.furniture.duplicate(true)
	property.active_floor = home.current_floor
	property.layout = property.floor_layouts.get("0",[]).duplicate(true)
static func floor_obstacles(floor: Dictionary, doors: Dictionary) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for raw in floor.get("walls",[]): result.append(area(raw))
	for door in floor.get("doors",[]):
		if not doors.get(str(door.id),false): result.append(area(door.rect))
	return result
static func obstacles(home) -> Array[Rect2]:
	return floor_obstacles(floor_data(home),property_for(home).get("floor_doors",{}).get(str(home.current_floor),{}))
static func invalidate(home) -> void:
	home.guest_nav_grid = null
	home.guest_nav_signature = ""
	home.guest_routes.clear()
	home.refresh_routes()
	home.queue_redraw()
static func switch_floor(home, index: int) -> bool:
	if not active(home) or index<0 or index>=catalog()[home.floorplan_id].floors.size() or index==home.current_floor: return false
	capture(home)
	var previous: int = home.current_floor
	home.current_floor = index
	var property: Dictionary = property_for(home)
	property.active_floor = index
	home.furniture.assign(property.floor_layouts.get(str(index),[]).duplicate(true))
	home.selected = -1
	home.seated = false
	home.guest_positions.clear()
	home.guest_sitting.clear()
	home.guest_seat_visuals.clear()
	home.guest_frame.clear()
	home.seats.reset(home)
	home.actor_position = home.ENTRY
	for stair in floor_data(home).get("stairs",[]):
		if int(stair.target)==previous: home.actor_position = area(stair.rect).get_center()
	home._ensure_free_position()
	home.actor_visual = home.actor_position
	invalidate(home)
	home._set_status(str(floor_data(home).get("name","Kat %d" % (index+1))))
	return true
static func interact(home) -> bool:
	if not active(home): return false
	for stair in floor_data(home).get("stairs",[]):
		if area(stair.rect).grow(25).has_point(home.actor_position): return switch_floor(home,int(stair.target))
	for door in floor_data(home).get("doors",[]):
		var bounds: Rect2 = area(door.rect)
		if not bounds.grow(35).has_point(home.actor_position): continue
		var property: Dictionary = property_for(home)
		var states: Dictionary = property.floor_doors[str(home.current_floor)]
		var was_open: bool = states.get(str(door.id),false)
		if was_open:
			if bounds.grow(12).has_point(home.actor_position):
				home._set_status("Kapıyı kapatmak için geçitten uzaklaş.")
				return true
			for position in home.guest_positions.values():
				if bounds.grow(12).has_point(position): return true
		states[str(door.id)] = not was_open
		invalidate(home)
		home._set_status("Kapı kapandı." if was_open else "Kapı açıldı.")
		return true
	return false
static func surface(canvas: CanvasItem, bounds: Rect2, material: String, tile_size: Vector2) -> void:
	if not IMPORTED.loaded: IMPORTED.reload()
	var entry: Dictionary = IMPORTED.document.get("library",{}).get(material,{})
	var texture: Texture2D = IMPORTED.texture(entry.get("maps",{}).get("color",{}))
	if texture==null: return
	var source := Vector2(texture.get_width(),texture.get_height())
	for row in range(ceili(bounds.size.y/tile_size.y)):
		for column in range(ceili(bounds.size.x/tile_size.x)):
			var tile := Rect2(bounds.position+Vector2(column,row)*tile_size,tile_size).intersection(bounds)
			canvas.draw_texture_rect_region(texture,tile,Rect2(Vector2.ZERO,tile.size/tile_size*source))
static func draw(home) -> void:
	var floor: Dictionary = floor_data(home)
	for room in floor.get("rooms",[]):
		var material: String = str(room.get("floor","wood"))
		surface(home,area(room.rect),"ready_"+material.trim_prefix("ready_"),Vector2(190,190))
	for wall in floor.get("walls",[]):
		var bounds: Rect2 = area(wall)
		var material: String = "plaster"
		for room in floor.get("rooms",[]):
			if area(room.rect).grow(16).intersects(bounds):
				material = str(room.get("wall","plaster"))
				break
		home.draw_rect(bounds.grow(2),Color("382a20"))
		surface(home,bounds,"ready_"+material.trim_prefix("ready_"),Vector2(120,90))
	var states: Dictionary = property_for(home).get("floor_doors",{}).get(str(home.current_floor),{})
	for door in floor.get("doors",[]):
		var bounds: Rect2 = area(door.rect)
		if states.get(str(door.id),false):
			home.draw_rect(bounds,Color(0.8,0.7,0.4,0.2),false,2)
		else:
			surface(home,bounds,"ready_planks",Vector2(80,80))
			home.draw_circle(bounds.get_center(),3,Color("e4bf70"))
	for stair in floor.get("stairs",[]):
		var bounds: Rect2 = area(stair.rect)
		if stair_texture==null and FileAccess.file_exists("res://assets/packs/multiroom/stairs.png"):
			stair_texture = IMPORTED.texture({"path":"res://assets/packs/multiroom/stairs.png"})
		if stair_texture!=null: home.draw_texture_rect(stair_texture,bounds,false)
		home.draw_string(ThemeDB.fallback_font,bounds.position-Vector2(0,5),"E · MERDİVEN",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f0ddba"))
