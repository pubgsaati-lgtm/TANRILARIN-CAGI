extends RefCounted
## Explicit, property-owned floorplans. Legacy properties remain untouched.
const IMPORTED = preload("res://scripts/visual/ImportedMaterials.gd")
static var cached: Dictionary = {}
static var plan_overrides: Dictionary = {}
static var room_objects: Dictionary = {}
static var override_read := 0
static var override_path := "res://content/living/interiors.json"
static func selected_plan(room_id: String) -> Dictionary:
	if Time.get_ticks_msec()>=override_read:
		override_read=Time.get_ticks_msec()+1000
		if FileAccess.file_exists(override_path):
			var doc=JSON.parse_string(FileAccess.get_file_as_string(override_path))
			if doc is Dictionary and doc.get("room_plans",{}) is Dictionary: plan_overrides=doc.get("room_plans",{}); room_objects=doc.get("rooms",{})
	var choice=plan_overrides.get(room_id,{})
	if not choice is Dictionary or not catalog().has(choice.get("plan","")): return {}
	var index=int(choice.get("floor",-1))
	if index<0 or index>=catalog()[choice.plan].floors.size(): return {}
	return customize_stairs(catalog()[choice.plan].floors[index],room_id)
static func customize_stairs(floor: Dictionary, room_id: String) -> Dictionary:
	var stairs: Array = []
	for item in room_objects.get(room_id,[]):
		if item.get("behavior","")=="stair":
			stairs.append({"id":item.id,"rect":[float(item.x)-float(item.width)/2,float(item.y)-float(item.height)/2,float(item.width),float(item.height)],"target":int(item.get("target_floor",0)),"custom":true})
	if stairs.is_empty(): return floor
	var result: Dictionary = floor.duplicate(true)
	result.stairs = stairs
	return result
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
	if plan_id.begins_with("anatolian_"): property.shell_revision = 3
	property.floor_layouts = {}
	property.floor_doors = {}
	property.active_floor = 0
	for index in range(plan.floors.size()):
		property.floor_layouts[str(index)] = [] if plan_id.begins_with("anatolian_") else items(plan.floors[index].get("items",[]),"ready_f%d_" % index)
		property.floor_doors[str(index)] = {}
		for door in plan.floors[index].get("doors",[]): property.floor_doors[str(index)][str(door.id)] = true
	property.layout = property.floor_layouts["0"].duplicate(true)
	property.furnished = true
	return true
static func property_for(home) -> Dictionary:
	if home.life==null: return {}
	return home.life.state.data.properties.get(home.life.home_id,{})
static func upgrade_upper(property: Dictionary, has_books: bool = false) -> void:
	if has_books: return
	var key: String = str(property.get("floorplan",""))
	if not key in ["anatolian_1","anatolian_2","anatolian_3","anatolian_4","anatolian_5"]: return
	if int(property.get("shell_revision",0))!=2: return
	var old: Dictionary = catalog().get(key+"_v2",{})
	var defaults: Array = []
	if old.get("floors",[]).size()>1: defaults = items(old.floors[1].get("items",[]),"ready_f1_")
	var saved: Array = property.get("floor_layouts",{}).get("1",[])
	if saved!=defaults: return
	property.shell_revision = 3
	property.floor_layouts["1"] = []
	property.floor_doors["1"] = {}

static func restore(home) -> void:
	var property: Dictionary = property_for(home)
	if home.life!=null and not selected_plan(str(home.life.home_id)).is_empty() and not property.has("floorplan"):
		property.floorplan = str(plan_overrides[str(home.life.home_id)].plan)
		property.shell_revision = 3
		property.floor_layouts = {"0":property.get("layout",[]).duplicate(true),"1":[]}
		property.floor_doors = {"0":{},"1":{}}
		property.active_floor = 0
	var has_books := false
	if home.life!=null:
		for item in property.get("floor_layouts",{}).get("1",[]):
			if home.life.library.shelf_count(home.life.home_id,str(item.get("studio_id","")))>0: has_books = true
	upgrade_upper(property,has_books)
	home.floorplan_id = str(property.get("floorplan",""))
	home.current_floor = clampi(int(property.get("active_floor",0)),0,maxi(0,catalog().get(home.floorplan_id,{}).get("floors",[]).size()-1))
	if not active(home): return
	home.furniture.assign(property.get("floor_layouts",{}).get(str(home.current_floor),property.get("layout",[])).duplicate(true))
static func active(home) -> bool:
	return catalog().has(home.floorplan_id)
static func floor_data(home) -> Dictionary:
	if not active(home): return {}
	if home.life!=null:
		var selected: Dictionary=selected_plan(str(home.life.home_id)+(".floor_%d" % home.current_floor if home.current_floor>0 else ""))
		if not selected.is_empty(): return selected
	var key: String = home.floorplan_id
	if key.begins_with("anatolian_") and not key.ends_with("_legacy") and int(property_for(home).get("shell_revision",0))<2:
		key += "_legacy"
	elif key.begins_with("anatolian_") and not key.ends_with("_v2") and not key.ends_with("_legacy") and int(property_for(home).get("shell_revision",0))==2:
		key += "_v2"
	return customize_stairs(catalog()[key].floors[home.current_floor],str(home.life.home_id)+(".floor_%d" % home.current_floor if home.current_floor>0 else ""))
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
	if home.life!=null:
		home.life.interiors.apply(home)
		preload("res://scripts/life/InteriorLamps.gd").prepare(home)
		capture(home)
	home.selected = -1
	home.seated = false
	home.guest_positions.clear()
	home.guest_sitting.clear()
	home.guest_seat_visuals.clear()
	home.guest_frame.clear()
	home.seats.reset(home)
	var entrance: Array = floor_data(home).get("entry",[640,565])
	home.ENTRY = Vector2(entrance[0],entrance[1])
	home.actor_position = home.ENTRY
	for stair in floor_data(home).get("stairs",[]):
		if int(stair.target)==previous: home.actor_position = area(stair.rect).get_center()
	home._ensure_free_position()
	home.actor_visual = home.actor_position
	invalidate(home)
	home._set_status(str(floor_data(home).get("name","Kat %d" % (index+1))))
	return true
static func stair_interaction_area(stair: Dictionary) -> Rect2:
	var bounds := area(stair.rect)
	if stair.get("baked",false):
		# Painted stair openings extend above the small label anchor.
		bounds = area(stair.cutout) if stair.has("cutout") else Rect2(bounds.position-Vector2(0,90),bounds.size+Vector2(0,90))
	return bounds.grow(35)

static func click_stair(home, point: Vector2) -> bool:
	for stair in floor_data(home).get("stairs",[]):
		if stair_interaction_area(stair).has_point(point):
			if not stair_interaction_area(stair).has_point(home.actor_position):
				home._set_status("Merdivene yaklaş; E ile kat değiştir.")
				return true
			return switch_floor(home,int(stair.target))
	return false

static func interact(home) -> bool:
	if not active(home): return false
	for passage in floor_data(home).get("passages",[]):
		if area(passage.rect).grow(18).has_point(home.actor_position):
			home.actor_position = Vector2(passage.destination[0],passage.destination[1])
			home._ensure_free_position()
			home.actor_visual = home.actor_position
			home.queue_redraw()
			return true
	for stair in floor_data(home).get("stairs",[]):
		if stair_interaction_area(stair).has_point(home.actor_position): return switch_floor(home,int(stair.target))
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
static func daylight(minute: float) -> float:
	return maxf(0.0,sin((fposmod(minute,1440.0)-360.0)/720.0*PI))
static func draw_daylight(home, floor: Dictionary) -> void:
	if home.life==null: return
	if floor.get("presentation",{}).has("night_backplate"): return
	var sun: float = daylight(float(home.life.game.minute))
	var rain: float = clampf(float(home.life.game.climate.rain),0.0,1.0)
	var panes: Array = floor.get("presentation",{}).get("window_panes",[])
	for point in floor.get("windows",[]):
		var position := Vector2(point[0],point[1])
		var glass := Color("7192c3").lerp(Color("ffe6ad"),sun)
		glass.a = lerpf(0.08,0.24,sun)*(1.0-rain*0.6)
		if panes.is_empty(): home.draw_rect(Rect2(position.x-24,105,48,52),glass)
		var tint := Color("a8c8ef").lerp(Color("ffe5aa"),sun)
		tint.a = lerpf(0.15,0.28,sun)*(1.0-rain*0.7)
		# Clip light strips to their room so they never cross an interior partition.
		for room in floor.get("rooms",[]):
			var bounds: Rect2 = area(room.rect)
			if position.x<bounds.position.x or position.x>bounds.end.x or bounds.position.y>position.y+45: continue
			var slant: float = float(floor.get("presentation",{}).get("window_slant",0.48))
			var slants: Array = floor.get("presentation",{}).get("window_slants",[])
			var window_index: int = floor.get("windows",[]).find(point)
			if window_index>=0 and window_index<slants.size(): slant = float(slants[window_index])
			for patch in preload("res://scripts/visual/WindowBeam.gd").patches(position,bounds,sun,slant):
				var fade := tint
				fade.a *= float(patch.alpha)
				home.draw_colored_polygon(patch.polygon,fade)
	for room in floor.get("rooms",[]):
		if not room.get("outdoor",false): continue
		var bounds: Rect2 = area(room.rect)
		# Replace the upper wall over the outdoor deck with an open village skyline.
		var sky := Rect2(bounds.position.x,83,bounds.size.x,107)
		home.draw_rect(sky,Color("172238").lerp(Color("a5b8ad"),sun))
		var hills := PackedVector2Array([sky.position+Vector2(0,75),sky.position+Vector2(70,43),sky.position+Vector2(160,70),sky.position+Vector2(245,35),sky.position+Vector2(sky.size.x,68),sky.end,Vector2(sky.position.x,sky.end.y)])
		home.draw_colored_polygon(hills,Color("182b28").lerp(Color("526b45"),sun))
		home.draw_line(Vector2(bounds.position.x,83),Vector2(bounds.position.x,190),Color("735132"),9)
		home.draw_line(Vector2(bounds.end.x-5,83),Vector2(bounds.end.x-5,190),Color("735132"),9)
		home.draw_rect(bounds,Color(0.65,0.78,1.0,0.08*(1.0-sun)))
		for x in range(int(bounds.position.x)+12,int(bounds.end.x),24):
			home.draw_line(Vector2(x,bounds.end.y-25),Vector2(x,bounds.end.y-3),Color("735132"),5)
		home.draw_line(Vector2(bounds.position.x,bounds.end.y-25),Vector2(bounds.end.x,bounds.end.y-25),Color("aa8050"),7)
		home.draw_string(ThemeDB.fallback_font,bounds.position+Vector2(18,30),"BALKON",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("ecd7b4"))
static func stair_cutouts(floor: Dictionary) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for stair in floor.get("stairs",[]):
		if stair.get("baked",false):
			var r: Rect2 = area(stair.rect)
			result.append(area(stair.cutout) if stair.has("cutout") else Rect2(r.position-Vector2(8,90),r.size+Vector2(16,98)))
	return result

static func draw(home) -> void:
	var floor: Dictionary = floor_data(home)
	if home.life!=null:
		var room_id: String=str(home.life.home_id)+(".floor_%d" % home.current_floor if home.current_floor>0 else "")
		if IMPORTED.has_custom_surface(room_id,"floor"):
			for space in floor.get("rooms",[]):
				if not space.get("outdoor",false): IMPORTED.surface(home,room_id,"floor",area(space.rect),stair_cutouts(floor))
	for room in floor.get("rooms",[]):
		if floor.has("presentation"): continue
		var material: String = str(room.get("floor","wood"))
		surface(home,area(room.rect),"ready_"+material.trim_prefix("ready_"),Vector2(190,190))
	for wall in floor.get("walls",[]):
		if floor.get("presentation",{}).get("baked_shell",false): continue
		var bounds: Rect2 = area(wall)
		if floor.has("presentation"):
			var style: Dictionary = floor.presentation
			var face := Rect2(bounds.position-Vector2(9,0),Vector2(float(style.wall_width),bounds.size.y))
			home.draw_rect(Rect2(face.position+Vector2(6,4),face.size+Vector2(7,0)),Color(0,0,0,0.22))
			home.draw_rect(face,Color(style.partition_color))
			surface(home,face,"ready_plaster",Vector2(120,90))
			home.draw_rect(face,Color(style.timber_color),false,5)
			for y in [face.position.y,face.end.y-8]:
				home.draw_rect(Rect2(face.position.x-3,y,face.size.x+6,8),Color(style.timber_color))
			continue
		var material: String = "plaster"
		for room in floor.get("rooms",[]):
			if area(room.rect).grow(16).intersects(bounds):
				material = str(room.get("wall","plaster"))
				break
		home.draw_rect(bounds.grow(2),Color("382a20"))
		surface(home,bounds,"ready_"+material.trim_prefix("ready_"),Vector2(120,90))
	draw_daylight(home,floor)
	for passage in floor.get("passages",[]):
		var at: Vector2 = area(passage.rect).get_center()
		home.draw_string(ThemeDB.fallback_font,at,"E · "+str(passage.label),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f0ddba"))
	var states: Dictionary = property_for(home).get("floor_doors",{}).get(str(home.current_floor),{})
	for door in floor.get("doors",[]):
		var bounds: Rect2 = area(door.rect)
		if floor.get("presentation",{}).get("baked_shell",false): continue
		if floor.has("presentation") and not floor.presentation.get("baked_shell",false):
			for y in [bounds.position.y,bounds.end.y]:
				home.draw_rect(Rect2(bounds.position.x-12,y-4,float(floor.presentation.wall_width)+12,8),Color("5c3a23"))
		if states.get(str(door.id),false):
			home.draw_rect(bounds,Color("67492f") if floor.has("presentation") else Color(0.8,0.7,0.4,0.2),false,2)
		else:
			surface(home,bounds,"ready_planks",Vector2(80,80))
			home.draw_circle(bounds.get_center(),3,Color("e4bf70"))
	for stair in floor.get("stairs",[]):
		var bounds: Rect2 = area(stair.rect)
		if stair_texture==null and FileAccess.file_exists("res://assets/packs/multiroom/stairs.png"):
			stair_texture = IMPORTED.texture({"path":"res://assets/packs/multiroom/stairs.png"})
		if stair_texture!=null and not stair.get("baked",false) and not stair.get("custom",false): home.draw_texture_rect(stair_texture,bounds,false)
		home.draw_string(ThemeDB.fallback_font,bounds.position-Vector2(0,5),"E · Alt kata in" if int(stair.target)<home.current_floor else "E · Üst kata çık",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f0ddba"))
