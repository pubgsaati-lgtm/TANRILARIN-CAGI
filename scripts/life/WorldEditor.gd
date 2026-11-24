extends RefCounted
## Optional map additions. Default worlds and persistent resident identities are untouched.
const SCHEMA = preload("res://scripts/life/LivingSchema.gd")
const VISUALS = preload("res://scripts/visual/MainVisuals.gd")
const STROKES = preload("res://scripts/life/CollisionStrokes.gd")
const SHOP_KINDS := ["greengrocer","bakery","grocer","fisher","woodcutter","miner","tailor","smith","butcher","farmer","rancher","carpenter","herbalist"]

# Original world buildings are drawn by World.gd; this catalogue only adds
# editor discovery, their door destinations and a public Han property.
static func native_world_buildings() -> Array:
	var result: Array = []
	var path := "res://content/living/native-world-buildings.json"
	if not FileAccess.file_exists(path): return result
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or parsed.get("schema_version")!=1: return result
	var buildings: Variant = parsed.get("native_world_houses",[])
	if not buildings is Array or buildings.size()!=8: return result
	for entry in buildings:
		if not entry is Dictionary: return []
		if not entry.get("id") is String or not entry.get("name") is String: return []
		if not SCHEMA.integer(entry.get("x"),32,2464) or not SCHEMA.integer(entry.get("y"),32,1632): return []
		result.append(entry)
	return result

static func native_point(region: String, identifier: String, fallback: Vector2, candidate: Dictionary = {}) -> Vector2:
	for entry in native_world_buildings():
		if entry.id==identifier:
			var old=Vector2(entry.x,entry.y)
			return fallback+authored_position(read_document() if candidate.is_empty() else candidate,region,"native_positions",identifier,old)-old
	return fallback

static func native_inn(region: String) -> Dictionary:
	if region not in ["karakuyu","sile"]: return {}
	for entry in native_world_buildings():
		if entry.get("id","")=="legacy_2" and entry.get("name","")=="Han" and entry.get("room_id","")=="native_han" and entry.get("service","")=="inn":
			var at=native_point(region,str(entry.id),Vector2(entry.x,entry.y))
			entry.x=at.x; entry.y=at.y
			return entry
	return {}

static func native_worship(region: String) -> Dictionary:
	if region not in ["karakuyu","sile"]: return {}
	for entry in native_world_buildings():
		if not entry.get("retired",false) and entry.get("id","")=="legacy_6" and entry.get("room_id","")=="native_legacy_6" and entry.get("service","")=="worship":
			var at=native_point(region,str(entry.id),Vector2(entry.x,entry.y))
			entry.x=at.x; entry.y=at.y
			return entry
	return {}

static func read_document() -> Dictionary:
	var path := "res://content/living/maplayout.json"
	if not FileAccess.file_exists(path): return {}
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if valid(value) else {}

# Saved positions are map authoring data, never a destructive world/save migration.
static func authored_position(document: Dictionary, region: String, kind: String, identifier: String, fallback: Vector2) -> Vector2:
	var region_data: Variant = document.get(kind,{}).get(region,{})
	if not region_data is Dictionary: return fallback
	var point: Variant = region_data.get(identifier,[])
	if not point is Array or point.size()!=2: return fallback
	return Vector2(float(point[0]),float(point[1]))

static func valid_positions(source: Variant, native: bool) -> bool:
	if source == null: return true
	if not source is Dictionary: return false
	for region in source:
		if region not in ["karakuyu","sile"] or not source[region] is Dictionary or source[region].size()>32: return false
		for identifier in source[region]:
			var key: String = str(identifier)
			if native:
				if key not in ["founder","legacy_0","legacy_1","legacy_2","legacy_3","legacy_4","legacy_5","legacy_6","legacy_7"]: return false
			elif not key.is_valid_int() or int(key)<0 or int(key)>31 or str(int(key))!=key: return false
			var pos = source[region][identifier]
			if not pos is Array or pos.size()!=2: return false
			for coord in pos:
				if not (coord is int or coord is float) or not is_finite(float(coord)): return false
			var x: float = float(pos[0])
			var y: float = float(pos[1])
			if x<100 or x>2300 or y<200 or y>1460: return false
			if (x>=325 and x<=2275 and y>=755 and y<=870) or (x>=1160 and x<=1330 and y>=125 and y<=1575): return false
	return true

# Optional visual-only catalogue. Changes never modify map collision,
# native buildings, households, deeds or visitor records.
static func visual_key_allowed(key: String) -> bool:
	var parts: PackedStringArray = key.split(".")
	if parts.size()==2 and parts[0]=="home":
		return parts[1].is_valid_int() and int(parts[1])>=0 and int(parts[1])<=31 and str(int(parts[1]))==parts[1]
	if parts.size()==2 and parts[0]=="native" and parts[1].begins_with("legacy_"):
		var identifier: String = parts[1].trim_prefix("legacy_")
		return identifier.is_valid_int() and int(identifier)>=0 and int(identifier)<8 and str(int(identifier))==identifier
	if key in ["decor.well","decor.watermill","decor.stage"]: return true
	if parts.size()==3 and parts[0]=="decor":
		if not parts[2].is_valid_int() or str(int(parts[2]))!=parts[2]: return false
		if parts[1] in ["tree","plant","table","shrub"]: return int(parts[2])>=0 and int(parts[2])<1000
		return (parts[1]=="market" and int(parts[2])<3 and int(parts[2])>=0) or (parts[1]=="lantern" and int(parts[2])<5 and int(parts[2])>=0) or (parts[1]=="bench" and int(parts[2])<10 and int(parts[2])>=0)
	return false

static func removable_decor(identifier: String) -> bool:
	return visual_key_allowed(identifier) and (identifier.begins_with("decor.lantern.") or identifier.begins_with("decor.bench.") or identifier.begins_with("decor.market.") or movable_decor(identifier))

static func movable_decor(key: String) -> bool:
	return key=="decor.stage" or visual_key_allowed(key) and key.get_slice(".",1) in ["bench","tree","plant","table","shrub"]

static func valid_visual_overrides(source: Variant) -> bool:
	if source==null: return true
	if not source is Dictionary: return false
	for region in source:
		if region not in ["karakuyu","sile"] or not source[region] is Dictionary or source[region].size()>512: return false
		for key in source[region]:
			var identifier: String = str(key)
			var record: Variant = source[region][key]
			if not visual_key_allowed(identifier) or not record is Dictionary: return false
			if record.is_empty(): return false
			for field in record:
				if field not in ["asset","hidden","x","y"]: return false
			if record.has("asset"):
				var asset: Variant = record.asset
				if not asset is String or not str(asset).begins_with("res://assets/") or not str(asset).ends_with(".png") or ".." in str(asset) or "\\" in str(asset): return false
			if record.has("hidden"):
				if not record.hidden is bool or not removable_decor(identifier): return false
			if record.has("x") or record.has("y"):
				if not movable_decor(identifier): return false
				for axis in ["x","y"]:
					var value=record.get(axis)
					if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(value)) or float(value)<0 or float(value)>(2496 if axis=="x" else 1664): return false
			if not record.has("asset") and record.get("hidden",false)!=true and not record.has("x"): return false
	return true

static func visual_override(document: Dictionary, region: String, identifier: String) -> Dictionary:
	var result: Variant = document.get("visual_overrides",{}).get(region,{}).get(identifier,{})
	return result if result is Dictionary else {}

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema_version")!=1 or not value.get("regions") is Dictionary: return false
	if not STROKES.valid_paths(value.get("collision_paths",null),2496,1664,true): return false
	if not valid_positions(value.get("native_positions",null),true) or not valid_positions(value.get("home_positions",null),false): return false
	if not valid_visual_overrides(value.get("visual_overrides",null)): return false
	if value.has("road_mode"):
		if not value.road_mode is Dictionary: return false
		for region_id in value.road_mode:
			if region_id not in ["karakuyu","sile"] or value.road_mode[region_id] not in ["legacy","custom"]: return false
	if value.has("housing_zones"):
		if not value.housing_zones is Dictionary: return false
		for region in value.housing_zones:
			if region not in ["karakuyu","sile"]: return false
			var plots = value.housing_zones[region]
			if not plots is Array or plots.size()>24: return false
			var assigned: Array = []
			for plot in plots:
				if not plot is Dictionary: return false
				if plot.get("purpose","housing") not in ["housing","social"]: return false
				if not plot.get("id") is String or plot.id.is_empty() or plot.id.length()>120 or plot.id in assigned: return false
				assigned.append(plot.id)
				for field in ["x","y","width","height"]:
					if not (plot.get(field) is int or plot.get(field) is float) or not is_finite(plot[field]): return false
				if plot.x<0 or plot.y<0 or plot.width<96 or plot.height<96 or plot.width>1000 or plot.height>1000 or plot.x+plot.width>2496 or plot.y+plot.height>1664: return false
	for region in value.regions:
		if region not in ["karakuyu","sile"]: return false
	for region in ["karakuyu","sile"]:
		var items = value.regions.get(region)
		if not items is Array or items.size()>500: return false
		var ids: Array = []
		var road_count: int = 0
		var linked: Array[String] = []
		for item in items:
			if not item is Dictionary or not item.get("id") is String or item.id.is_empty() or item.id.length()>120 or item.id in ids: return false
			ids.append(item.id)
			if item.get("kind","")=="road": road_count += 1
			if item.get("kind") not in ["building","prop","vegetation","road","spawn","door"] or not item.get("solid") is bool: return false
			if item.has("collision_custom") and not item.collision_custom is bool: return false
			for key in ["x","y","width","height","angle"]:
				if not (item.get(key) is int or item.get(key) is float) or not is_finite(item[key]): return false
			if item.x<32 or item.x>2464 or item.y<32 or item.y>1632 or item.width<8 or item.width>800 or item.height<8 or item.height>800 or absf(item.angle)>180: return false
			if item.kind=="spawn" and item.get("role") not in ["player","visitor"]: return false
			if item.kind=="road" and item.solid: return false
			if item.kind=="door" and (item.solid or not item.get("building_id") is String or str(item.building_id).is_empty()): return false
			if item.has("model_3d"):
				var model: Variant = item.model_3d
				if item.kind!="building" or not (model is int or model is float): return false
				if not is_finite(model) or model != floor(model) or model<0 or model>15: return false
			if item.has("scale_3d"):
				var model_scale: Variant = item.scale_3d
				if item.kind!="building" or not (model_scale is int or model_scale is float): return false
				if not is_finite(model_scale) or model_scale<0.5 or model_scale>2.0: return false
			if item.has("ready_preset"):
				var preset_id: Variant = item.ready_preset
				var ready: Dictionary = preload("res://scripts/life/ReadyBuildings.gd").catalog()
				if item.kind!="building" or not preset_id is String or not ready.has(preset_id): return false
				var preset: Dictionary = ready[preset_id]
				var compatible: bool = item.get("service","")==preset.service or (preset_id=="dergah" and item.get("service","")=="worship")
				if not compatible: return false
				if preset.service=="shop" and item.get("shop_kind","")!=preset.shop_kind: return false
			if item.has("service"):
				if item.kind!="building" or item.service not in ["decor","house","shop","worship","inn"]: return false
				if item.service=="house" and (not bool(item.solid) or not item.get("name","") is String or str(item.name).strip_edges().is_empty() or str(item.name).length()>64 or not SCHEMA.integer(item.get("price",25),1,1000)):
					return false
				if item.service=="shop":
					if item.has("staff_capacity") and not SCHEMA.integer(item.staff_capacity,0,12): return false
					if not item.solid or item.get("shop_kind","") not in SHOP_KINDS or not SCHEMA.integer(item.get("owner_id",-1),0,31):
						return false
				if item.service in ["worship","inn"] and (not item.solid or not item.get("name","") is String or str(item.name).strip_edges().is_empty() or str(item.name).length()>64):
					return false
			if item.kind in ["building","prop","vegetation"]:
				var asset = item.get("asset","")
				if not asset is String or not asset.begins_with("res://assets/") or not asset.ends_with(".png") or ".." in asset or "\\" in asset: return false
		for item in items:
			if item.kind!="door": continue
			if str(item.building_id) in linked: return false
			linked.append(str(item.building_id))
			var matched: bool = false
			for building in items:
				if building.kind=="building" and str(building.id)==str(item.building_id) and building.get("service","decor") in ["house","shop","worship","inn"]:
					matched = Vector2(float(building.x),float(building.y)).distance_to(Vector2(float(item.x),float(item.y)))<=190.0
					break
			if not matched: return false
		if value.get("road_mode",{}).get(region,"legacy")=="custom" and road_count<3:
			return false
	return true

# Only explicitly marked house sprites become property records, without cloning
# NPCs, shops, owners or inventing new workers. Older deeds remain authoritative.
static func linked_doors(region: String, candidate: Dictionary = {}) -> Array[Dictionary]:
	var document: Dictionary = read_document() if candidate.is_empty() else candidate
	var result: Array[Dictionary] = []
	if not valid(document): document = {"regions":{}}
	for entry in document.regions.get(region,[]):
		if entry.get("kind","") != "door": continue
		var shop_door := false
		for building in document.regions.get(region,[]):
			if building.get("id","")==entry.building_id and building.get("service","")=="shop": shop_door = true
		if shop_door: continue # Shop access is owned by VisitsAndShops, not property access.
		result.append({"id":region+".toolkit_"+str(entry.building_id),
			"position":Vector2(float(entry.x),float(entry.y)),
			"room_id":region+".toolkit_"+str(entry.building_id)})
	var original_han: Dictionary = native_inn(region)
	if not original_han.is_empty():
		result.append({"id":region+".native_han","position":Vector2(float(original_han.x),float(original_han.y)+34.0),"room_id":region+".native_han"})
	var original_worship: Dictionary = native_worship(region)
	if not original_worship.is_empty():
		var identifier: String = region+"."+str(original_worship.room_id)
		result.append({"id":identifier,"position":Vector2(float(original_worship.x),float(original_worship.y)+34.0),"room_id":identifier})
	return result

static func public_inns(region: String, candidate: Dictionary = {}) -> Array[Dictionary]:
	var doc: Dictionary = read_document() if candidate.is_empty() else candidate
	var result: Array[Dictionary] = []
	if not valid(doc): doc = {"regions":{}}
	for entry in doc.regions.get(region,[]):
		if entry.get("kind","") != "building" or entry.get("service","") != "inn": continue
		for door in doc.regions[region]:
			if door.get("kind","")=="door" and door.get("building_id","")==entry.id:
				result.append({"property":region+".toolkit_"+str(entry.id),"x":float(door.x),"y":float(door.y)})
				break
	var original_han: Dictionary = native_inn(region)
	if not original_han.is_empty():
		result.append({"property":region+".native_han","x":float(original_han.x),"y":float(original_han.y)+34.0})
	return result

static func use_custom_roads(region: String) -> bool:
	var document: Dictionary = read_document()
	return document.get("road_mode",{}).get(region,"legacy")=="custom"

static func property_record(region: String, entry: Dictionary) -> Dictionary:
	if entry.get("kind")!="building" or entry.get("service","decor") not in ["house","worship","inn"]: return {}
	var inn: bool = entry.get("service","decor")=="inn"
	var public_place: bool = entry.get("service","decor") in ["worship","inn"]
	var player_lodge: bool = entry.get("service","")=="house" and entry.get("ready_preset","") in ["dergah","dergah_2floor"]
	return {"name":str(entry.get("name","Yeni köy evi")),"region":region,
		"x":float(entry.get("x",0)),"y":float(entry.get("y",0)),
		"owners":[-1] if player_lodge else [],"residents":[],"layout":[],"furnished":false,
		"damage":0,"history":[],"price":0 if public_place or player_lodge else int(entry.get("price",25)),
		"fire_lit":false,"built":true,"extra":true,
		"ready_preset":str(entry.get("ready_preset","")),
		"building_kind":"dergah" if preload("res://scripts/life/ReadyBuildings.gd").catalog().get(entry.get("ready_preset",""),{}).get("building_kind","")=="dergah" else ("han" if inn else ("mescit" if public_place else "house")),"capacity":20 if inn else (18 if public_place else 8),
		"public_access":public_place,"visual_from_map":true}

static func ensure_properties(life, candidate: Dictionary = {}) -> int:
	var document: Dictionary = read_document() if candidate.is_empty() else candidate
	if not valid(document): document = {"regions":{"karakuyu":[],"sile":[]}}
	var total: int = 0
	for region in ["karakuyu","sile"]:
		for item in document.regions[region]:
			var record: Dictionary = property_record(region,item)
			if record.is_empty(): continue
			var identifier: String = region+".toolkit_"+str(item.id)
			if life.state.data.properties.has(identifier):
				var existing: Dictionary = life.state.data.properties[identifier]
				if record.owners==[-1] and existing.get("visual_from_map",false) and existing.get("owners",[]).is_empty() and existing.get("residents",[]).is_empty() and existing.get("history",[]).is_empty() and not existing.has("estate_uid"):
					existing.owners = [-1]
					existing.price = 0
					existing.building_kind = "dergah"
				# Convert only an unsold untouched test home; preserve purchased deeds.
				if record.get("public_access",false) and existing.get("visual_from_map",false) and existing.get("owners",[]).is_empty() and existing.get("history",[]).is_empty():
					existing["public_access"] = true
					existing["building_kind"] = record.building_kind
					existing["price"] = 0
					existing["capacity"] = record.capacity
					existing["name"] = record.name
				continue
			preload("res://scripts/life/ReadyBuildings.gd").furnish(record,str(record.get("ready_preset","")))
			life.state.data.properties[identifier] = record
			total += 1
	# Existing decorative Han receives exactly one persistent public interior,
	# without spawning a new building or altering deeds/layouts already in saves.
	for region in ["karakuyu","sile"]:
		var original_han: Dictionary = native_inn(region)
		if original_han.is_empty(): continue
		var identifier: String = str(region)+".native_han"
		if life.state.data.properties.has(identifier): continue
		life.state.data.properties[identifier] = {
			"name":"Han","region":region,"x":float(original_han.x),"y":float(original_han.y)+34.0,
			"owners":[],"residents":[],"layout":[],"furnished":false,
			"damage":0,"history":[],"price":0,"fire_lit":false,"built":true,
			"extra":true,"visual_from_map":true,"native_world":true,"public_access":true,
			"building_kind":"han","capacity":20
		}
		total += 1
	for region in ["karakuyu","sile"]:
		var original_worship: Dictionary = native_worship(region)
		if original_worship.is_empty(): continue
		var identifier: String = str(region)+"."+str(original_worship.room_id)
		if life.state.data.properties.has(identifier): continue
		life.state.data.properties[identifier] = {
			"name":str(original_worship.name),"region":region,"x":float(original_worship.x),"y":float(original_worship.y)+34.0,
			"owners":[],"residents":[],"layout":[],"furnished":false,
			"damage":0,"history":[],"price":0,"fire_lit":false,"built":true,
			"extra":true,"visual_from_map":true,"native_world":true,"public_access":true,
			"building_kind":"mescit","capacity":18
		}
		total += 1
	for region in ["karakuyu","sile"]:
		for entry in [native_inn(region),native_worship(region)]:
			if entry.is_empty(): continue
			var id=region+"."+str(entry.room_id)
			if life.state.data.properties.has(id):
				life.state.data.properties[id].x=entry.x
				life.state.data.properties[id].y=entry.y+34
	# Keep history/layout in old saves but retire the temple from usable properties.
	for region in ["karakuyu","sile"]:
		var old_id: String = region+".native_legacy_6"
		if life.state.data.properties.has(old_id):
			life.state.data.properties[old_id].built = false
			life.state.data.properties[old_id].public_access = false
	return total

# Apply only opt-in house relocation to existing deeds and resident addresses.
# No identities, ownership, inventory, furniture, histories or save slots are replaced.
static func sync_authored_home_positions(life) -> void:
	var document: Dictionary = read_document()
	if document.is_empty(): return
	for region in ["karakuyu","sile"]:
		var homes: Dictionary = document.get("home_positions",{}).get(region,{})
		for key in homes:
			var position: Vector2 = authored_position(document,region,"home_positions",str(key),Vector2(-1,-1))
			if position.x<0: continue
			var property_id: String = region+".home_"+str(key)
			var properties: Dictionary = life.state.data.properties
			if properties.has(property_id) and properties[property_id] is Dictionary:
				var property: Dictionary = properties[property_id]
				if not property.has("secret_parent"):
					property.x = position.x
					property.y = position.y+30.0
			var region_data: Dictionary = life.state.data.regions.get(region,{})
			for person in region_data.get("people",[]):
				if not person is Dictionary or int(person.get("id",-1))!=int(key): continue
				if str(person.get("residence",property_id))!=property_id: continue
				person.home_x = position.x
				person.home_y = position.y+30.0
			# Live NPCs keep walking naturally; only their home destination changes.
			if life.game.world != null and str(life.game.world.region_id)==region:
				for actor in life.game.villagers:
					if int(actor.data.get("id",-1))!=int(key): continue
					if str(actor.data.get("residence",property_id))!=property_id: continue
					actor.data.home_x = position.x
					actor.data.home_y = position.y+30.0

static func footprint(item: Dictionary) -> Rect2:
	# A conservative rotated foot rectangle is shared by physics and AStar.
	var width := float(item.width)*0.8
	var height := minf(float(item.height)*0.24,48.0)
	var angle := deg_to_rad(float(item.angle))
	var size := Vector2(absf(cos(angle))*width+absf(sin(angle))*height,absf(sin(angle))*width+absf(cos(angle))*height)
	return Rect2(Vector2(item.x,item.y)-Vector2(size.x*0.5,size.y),size)

static func apply_world(world: Node2D, candidate: Dictionary = {}) -> int:
	var data := read_document() if candidate.is_empty() else candidate
	if not valid(data):
		# Missing/rejected optional authoring must not remove an existing map.
		# Native buildings still need their real E hotspots in a fresh game.
		var retained: Array = world.get_meta("toolkit_doors",[]).duplicate(true)
		for door in linked_doors(world.region_id,{"schema_version":0}):
			if not retained.any(func(existing): return existing.get("id","")==door.id): retained.append(door)
		world.set_meta("toolkit_doors",retained)
		return 0
	for old_rect in world.get_meta("toolkit_footprints",[]): world.prop_footprints.erase(old_rect)
	for old in [world.get_node_or_null("ToolkitRoads"),world.depth_root.get_node_or_null("ToolkitMap"),world.get_node_or_null("ToolkitCollisions")]:
		if old!=null:
			old.get_parent().remove_child(old)
			old.queue_free()
	var roads := Node2D.new()
	roads.name = "ToolkitRoads"
	world.add_child(roads)
	world.move_child(roads,mini(1,world.get_child_count()-1))
	var group := Node2D.new()
	group.name = "ToolkitMap"
	group.y_sort_enabled = true
	world.depth_root.add_child(group)
	var footprints: Array[Rect2] = []
	var hotspots: Array[Dictionary] = linked_doors(world.region_id,data)
	var count := 0
	var lines: Array = data.get("collision_paths",{}).get(world.region_id,[])
	for item in data.regions.get(world.region_id,[]):
		if item.kind in ["spawn","door"]: continue
		var node := Node2D.new()
		node.name = "Map_"+str(count)
		node.set_meta("map_id",item.id)
		node.position = Vector2(item.x,item.y)
		if item.kind=="road":
			var polygon := Polygon2D.new()
			var half := Vector2(item.width,item.height)*0.5
			polygon.polygon = PackedVector2Array([Vector2(-half.x,-half.y),Vector2(half.x,-half.y),half,Vector2(-half.x,half.y)])
			polygon.color = Color.WHITE
			polygon.rotation_degrees = item.angle
			polygon.texture = load("res://assets/visual/materials/stone.png")
			polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			polygon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var coords := PackedVector2Array()
			for vertex in polygon.polygon:
				coords.append((vertex+node.position)*4.0)
			polygon.uv = coords
			if world.painterly_ground != null and world.painterly_ground.materials.has("stone"):
				polygon.material = world.painterly_ground.materials["stone"]
			node.add_child(polygon)
			roads.add_child(node)
		else:
			if not ResourceLoader.exists(item.asset):
				node.free()
				continue
			var image := Sprite2D.new()
			image.texture = load(item.asset)
			preload("res://scripts/visual/VillageHousePalette.gd").apply(image)
			image.scale = Vector2(item.width,item.height)/image.texture.get_size()
			image.offset = Vector2(0,-image.texture.get_height()*0.5)
			image.rotation_degrees = item.angle
			image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			node.add_child(image)
			group.add_child(node)
		if item.solid and not (item.get("collision_custom",false) and lines.any(func(line): return line.get("owner_id","")==item.id)):
			var rect := footprint(item)
			footprints.append(rect)
			world.prop_footprints.append(rect)
			var body := StaticBody2D.new()
			body.position = rect.get_center()-node.position
			body.collision_layer = 2
			body.collision_mask = 0
			var collision := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = rect.size
			collision.shape = shape
			body.add_child(collision)
			node.add_child(body)
			VISUALS.occluder(node,Rect2(rect.position-node.position,rect.size))
		count += 1
	world.set_meta("toolkit_footprints",footprints)
	world.set_meta("toolkit_doors",hotspots)
	world.set_meta("toolkit_collision_paths",lines.duplicate(true))
	world._build_navigation()
	if not lines.is_empty():
		var barriers := Node2D.new()
		barriers.name = "ToolkitCollisions"
		world.add_child(barriers)
		STROKES.add_map_shapes(barriers,lines)
		STROKES.mark_navigation(world.nav_grid,lines)
	return count

static func spawn_point(region: String, role: String, fallback: Vector2) -> Vector2:
	for item in read_document().get("regions",{}).get(region,[]):
		if item.kind=="spawn" and item.role==role: return Vector2(item.x,item.y)
	return fallback

static func apply(game, apply_spawn := false) -> int:
	var count := apply_world(game.world)
	if apply_spawn:
		var point := spawn_point(game.world.region_id,"player",game.player.position)
		var cell := Vector2i(point/32.0)
		if game.world.nav_grid.is_in_boundsv(cell) and not game.world.nav_grid.is_point_solid(cell): game.player.position = point
	return count
