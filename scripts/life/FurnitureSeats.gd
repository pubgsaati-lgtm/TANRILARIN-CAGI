extends RefCounted

var room
var occupants: Dictionary = {}
var standing_occupants: Dictionary = {}
var player_seat := ""
var signature := ""
var cached: Dictionary = {}

func reset(owner_room) -> void:
	room = owner_room
	occupants.clear()
	standing_occupants.clear()
	player_seat = ""
	signature = ""
	var used: Array = []
	for item in room.furniture:
		if item.has("seat_id"): used.append(str(item.seat_id))
	var assigned: Array = []
	var serial := 0
	for item in room.furniture:
		var identifier: String = str(item.get("seat_id",""))
		if identifier.is_empty() or identifier in assigned:
			while "seat_"+str(serial) in used: serial += 1
			identifier = "seat_"+str(serial)
			item.seat_id = identifier
		used.append(identifier)
		assigned.append(identifier)

static func layout_signature(items: Array) -> String:
	# Light state is not geometry. Preserve seats and paths when a lamp switches.
	var geometry: Array = []
	for item in items:
		var copy: Dictionary = item.duplicate()
		copy.erase("lamp_on")
		geometry.append(copy)
	return JSON.stringify(geometry)

func available(include_standing: bool = false) -> Dictionary:
	var current: String = layout_signature(room.furniture)+room.building_kind()
	if current==signature: return slot_view(include_standing)
	signature = current
	room.guest_routes.clear()
	var found: Dictionary = {}
	# Sitting slots precede standing markers regardless of editor draw order.
	var ordered: Array = room.furniture.filter(func(item): return item.get("behavior","")!="standing")
	ordered.append_array(room.furniture.filter(func(item): return item.get("behavior","")=="standing"))
	for item in ordered:
		if item.get("behavior","")=="standing":
			var point := Vector2(item.x,item.y)
			if point.distance_to(room.ENTRY)<80 or not room.walkable(point) or room.guest_route(room.ENTRY,point).is_empty(): continue
			if found.values().any(func(slot): return Vector2(slot.x,slot.y).distance_to(point)<40): continue
			found[str(item.seat_id)]={"x":point.x,"y":point.y,"draw_x":point.x,"draw_y":point.y,"facing":int(item.get("seat_facing",3)),"standing":true,"follow_speaker":not item.has("seat_facing")}
			continue
		var seat_enabled: bool = bool(item.get("seatable",false))
		if item.has("seatable") and not seat_enabled: continue
		if int(item.type) not in [1,2,9] and not seat_enabled: continue
		var area: Rect2 = room._item_rect(item)
		var center := area.get_center()
		var cushion: bool = seat_enabled and (item.get("layer","")=="floor" or int(item.get("type",-1))==7)
		var prayer_room: bool = room.life!=null and room.life.worship.data().venues.get(room.life.state.data.region_id,"")==room.life.home_id
		# Manually authored boxes always take priority over automatic offsets.
		# Stored relative to PNG centre: moving, rotating or mirroring the object
		# also moves the seating locations. Box centre is the final sit visual.
		if item.has("seat_boxes"):
			var boxes: Array = item.seat_boxes
			var default_facing: int = 3 if cushion and prayer_room else 0
			var final_facing: int = int(item.get("seat_facing",default_facing))
			for index in range(boxes.size()):
				var box: Dictionary = boxes[index]
				var local: Vector2 = Vector2(float(box.x),float(box.y))
				if item.get("flip_x",false): local.x = -local.x
				if item.get("flip_y",false): local.y = -local.y
				var spot: Vector2 = Vector2(float(item.x),float(item.y))+local.rotated(deg_to_rad(float(item.get("angle",0.0))))
				var duplicate: bool = false
				for placed in found.values():
					if Vector2(float(placed.draw_x),float(placed.draw_y)).distance_to(spot)<28.0:
						duplicate = true
						break
				if duplicate: continue
				var approach: Vector2 = Vector2(-9999,-9999)
				var alternatives: Array[Vector2] = [spot,
					spot+Vector2(0,area.size.y*0.5+22.0),
					spot+Vector2(0,-area.size.y*0.5-22.0),
					spot+Vector2(area.size.x*0.5+22.0,0),
					spot+Vector2(-area.size.x*0.5-22.0,0)]
				for candidate in alternatives:
					if room.walkable(candidate) and not room.guest_route(room.ENTRY,candidate).is_empty():
						approach = candidate
						break
				if approach.x < -1000: continue
				var key: String = str(item.seat_id) if index==0 else str(item.seat_id)+":"+str(index)
				found[key] = {"x":approach.x,"y":approach.y,"draw_x":spot.x,"draw_y":spot.y,"facing":final_facing,"floor_seat":cushion or int(item.type)==9}
			continue
		# One stool keeps its legacy seat ID. Wider floor carpets may hold up to
		# six separate citizens, each with an exclusive stable suffix.
		# Cami: one person at the exact center of each individual seccade.
		# Other venues still support previously authored multi-seat rugs.
		var requested: int = 1 if cushion and prayer_room else (clampi(int(item.get("seat_count",1)),1,6) if seat_enabled else 1)
		var count: int = mini(requested,maxi(1,int(area.size.x/38.0))) if cushion else 1
		for index in range(count):
			var offsets: Array[Vector2] = []
			if cushion:
				var shift: float = (float(index)-float(count-1)*0.5)*minf(56.0,area.size.x/float(count))
				offsets.append(Vector2(shift,0).rotated(deg_to_rad(float(item.get("angle",0)))))
			else:
				offsets = [Vector2(0,area.size.y/2+26),Vector2(area.size.x/2+26,0),Vector2(0,-area.size.y/2-26),Vector2(-area.size.x/2-26,0)]
			for offset in offsets:
				var approach: Vector2 = center+offset
				if not room.walkable(approach) or room.guest_route(room.ENTRY,approach).is_empty(): continue
				var overlaps: bool = false
				for existing in found.values():
					if Vector2(float(existing.x),float(existing.y)).distance_to(approach)<36.0:
						overlaps = true
						break
				if overlaps: continue
				var key: String = str(item.seat_id) if index==0 else str(item.seat_id)+":"+str(index)
				var default_facing: int = 3 if cushion and prayer_room else (0 if cushion else preload("res://scripts/CharacterVisual.gd").direction(offset))
				var facing: int = int(item.get("seat_facing",default_facing))
				found[key] = {"x":approach.x,"y":approach.y,"draw_x":approach.x,"draw_y":approach.y,"facing":facing,"floor_seat":cushion or int(item.type)==9}
				break
	# Old rooms still need safe overflow positions; never stack on a chair or door.
	for y in [500,440,380,320,260]:
		for x in [300,380,460,540,740,820,900,980]:
			if found.size()>=24: break
			var point := Vector2(x,y)
			if not room.walkable(point) or room.guest_route(room.ENTRY,point).is_empty(): continue
			if found.values().any(func(slot): return Vector2(slot.draw_x,slot.draw_y).distance_to(point)<60 or Vector2(slot.x,slot.y).distance_to(point)<60): continue
			found["overflow_%s_%s"%[x,y]]={"x":x,"y":y,"draw_x":x,"draw_y":y,"standing":true,"follow_speaker":true,"facing":3}
	cached = found
	return slot_view(include_standing)

func slot_view(include_standing: bool) -> Dictionary:
	if include_standing: return cached
	var result: Dictionary = {}
	for key in cached:
		if not cached[key].get("standing",false): result[key]=cached[key]
	return result

func assign(guests: Array) -> Array:
	var slots := available(true)
	var reservations: Dictionary = occupants.duplicate()
	reservations.merge(standing_occupants)
	var present: Array = []
	for guest in guests:
		if guest.get("can_sit",true): present.append(int(guest.id))
	for key in reservations.keys():
		if not slots.has(key) or int(reservations[key]) not in present or room.editing or key==player_seat: reservations.erase(key)
	var result: Array = []
	var handled: Array = []
	for raw in guests:
		if int(raw.id) in handled: continue
		handled.append(int(raw.id))
		var guest: Dictionary = raw.duplicate(true)
		guest.seated = false
		guest.erase("seat_id")
		if not room.editing and guest.get("can_sit",true):
			var selected := ""
			for key in reservations:
				if int(reservations[key])==int(guest.id): selected = key; break
			if selected.is_empty():
				var choices: Array=slots.keys()
				if room.life!=null and room.life.lodge.is_lodge():
					var person=room.life.requests.npc(int(guest.id))
					if person!=null:
						choices.sort_custom(func(a,b): return preload("res://scripts/life/LodgeSocial.gd").seat_score(person.data,room.life.requests.known(person),slots[a],room.actor_position)<preload("res://scripts/life/LodgeSocial.gd").seat_score(person.data,room.life.requests.known(person),slots[b],room.actor_position))
				if guest.get("prefer_standing",false): choices.sort_custom(func(a,b): return (10000.0 if slots[a].get("standing",false) else 0.0)+float(slots[a].y)>(10000.0 if slots[b].get("standing",false) else 0.0)+float(slots[b].y))
				for key in choices:
					if not reservations.has(key) and key!=player_seat:
						if room.life!=null and room.life.personal_prayer.position_reserved(Vector2(slots[key].x,slots[key].y)): continue
						selected = key
						reservations[key] = int(guest.id)
						break
			if not selected.is_empty():
				guest.merge(slots[selected],true)
				guest.seat_id = selected
				if slots[selected].get("follow_speaker",false): guest.facing=preload("res://scripts/visual/FounderAnimation.gd").direction(room.actor_position-Vector2(guest.x,guest.y),3)
				guest.seated = not slots[selected].get("standing",false)
		# Prayer direction belongs to the ritual, never an authored chair rotation.
		if guest.get("worship_seated",false): guest.facing = 3
		result.append(guest)
	occupants.clear()
	standing_occupants.clear()
	for key in reservations:
		if slots[key].get("standing",false): standing_occupants[key]=reservations[key]
		else: occupants[key]=reservations[key]
	return result

func claim_player(index: int) -> bool:
	if index<0 or index>=room.furniture.size(): return false
	var key: String = room.furniture[index].get("seat_id","")
	if not available().has(key) or available()[key].get("standing",false) or occupants.has(key): return false
	player_seat = key
	return true

func release_player() -> void:
	player_seat = ""

func free_origin(origin: Vector2) -> Vector2:
	if room.walkable(origin): return origin
	for radius in [20,40,60,80,100]:
		for direction in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP]:
			var candidate: Vector2 = origin+direction*radius
			if room.walkable(candidate): return candidate
	return room.ENTRY

func seated(identifier: int) -> bool:
	# Drawing a seat label must never recompute the entire congregation.
	for guest in room.guest_frame:
		if int(guest.id)==identifier and guest.get("seated",false):
			var at: Vector2 = room.guest_positions.get(str(identifier),room.ENTRY)
			return at.distance_to(Vector2(guest.x,guest.y))<5
	return false
