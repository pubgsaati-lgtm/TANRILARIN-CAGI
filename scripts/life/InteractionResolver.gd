extends RefCounted
## One deterministic target powers both the on-screen hint and the E action.
static func clear_path(game, destination: Vector2, talking_to_person: bool = false) -> bool:
	if game.player.position.distance_to(destination)<1.0: return true
	var query := PhysicsRayQueryParameters2D.create(game.player.position,destination,2)
	if talking_to_person:
		# Physical NPC bodies share the same collision layer as walls. Ignore
		# people ONLY when checking conversation sight; keep actual walls blocking.
		var exclude_bodies: Array[RID] = []
		for citizen in game.villagers:
			if not is_instance_valid(citizen) or citizen.physical_body==null: continue
			exclude_bodies.append(citizen.physical_body.get_rid())
		query.exclude = exclude_bodies
	return game.world.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

static func target(life) -> Dictionary:
	var game = life.game
	if game.inside_home: return {}
	var found: Array[Dictionary] = []
	for person in game.villagers:
		var shopkeeper_at_door := false
		if life.visits != null:
			var shop: Dictionary = life.visits.owner_shop(person)
			shopkeeper_at_door = not shop.is_empty() and person.position.distance_to(life.visits.door_point(shop))<80
			# Inn residents are presented inside; their exterior simulation must not swallow the door.
			if life.state.data.region_id=="karakuyu" and int(person.data.id) in [0,1,2,3,8] and life.chapter.present(person,life.chapter.inn_door()):
				shopkeeper_at_door=true
		if not shopkeeper_at_door and life.requests.nearby(person):
			found.append({"kind":"person","id":int(person.data.id),"position":person.position,"label":str(person.data.name)+" ile konuş" if life.requests.known(person) else "Köylüyle tanış"})
	if life.visits != null:
		for door in life.visits.candidates():
			var own_property := ""
			for identifier in life.state.data.properties:
				var property: Dictionary = life.state.data.properties[identifier]
				if property.get("region")==life.state.data.region_id and -1 in property.get("owners",[]) and Vector2(property.x,property.y).distance_to(door.position)<=45:
					own_property = identifier
					break
			if not own_property.is_empty():
				door = {"id":own_property,"kind":"property","position":door.position,"label":"Evin · İçeri gir / mülk işlemleri"}
			if game.player.position.distance_to(door.position)<=65 and clear_path(game,door.position): found.append(door)
	for hotspot in game.world.get_meta("toolkit_doors",[]):
		var identifier: String = str(hotspot.id)
		var point: Vector2 = hotspot.position
		if not life.state.data.properties.has(identifier): continue
		if game.player.position.distance_to(point)<=70 and clear_path(game,point):
			var enterable: bool = life.properties.can_enter(identifier)
			found.append({"kind":"toolkit_door","id":identifier,"position":point,
				"label":("E · Hana / yatakhaneye gir" if life.state.data.properties[identifier].get("building_kind","")=="han" else "E · İbadethaneye gir") if enterable and life.state.data.properties[identifier].get("public_access",false) else (("E · Dergâha gir" if life.state.data.properties[identifier].get("building_kind","")=="dergah" else "E · Eve gir") if enterable else "E · Evi incele / satın al")})
	if game._near_home_door(): found.append({"kind":"own_home","id":"home","position":game.home_pos+Vector2(0,30),"label":"Evine gir"})
	var grave: String = life.burials.nearby_grave()
	if not grave.is_empty(): found.append({"kind":"grave","id":grave,"position":game.player.position,"label":"Mezarı incele"})
	var gate := Vector2(1250,1500)
	if game.player.position.distance_to(gate)<=65: found.append({"kind":"regions","id":"regions","position":gate,"label":"Yolculuk"})
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if identifier=="karakuyu.founder_home" or property.has("secret_parent") or property.region!=life.state.data.region_id: continue
		var at := Vector2(property.x,property.y)
		var has_door := false
		if life.visits != null:
			for door in life.visits.doors.values():
				if life.visits.door_point(door).distance_to(at)<=45: has_door=true; break
		if property.get("visual_from_map",false):
			for hotspot in game.world.get_meta("toolkit_doors",[]):
				if str(hotspot.id)==identifier: has_door=true; break
		if not has_door and game.player.position.distance_to(at)<=60 and clear_path(game,at):
			found.append({"kind":"property","id":identifier,"position":at,"label":"Mülkü incele"})
	for id in life.garden.data():
		var property: Dictionary=life.state.data.properties.get(id,{})
		if property.get("region")!=life.state.data.region_id or -1 not in property.get("owners",[]): continue
		var at: Vector2=life.garden.position_for(id)
		if game.player.position.distance_to(at)<=40 and clear_path(game,at):
			found.append({"kind":"garden","id":id,"position":at,"label":"Bahçeyi sula / hasat et"})
	found.sort_custom(func(a,b):
		var da: float=game.player.position.distance_squared_to(a.position)
		var db: float=game.player.position.distance_squared_to(b.position)
		return str(a.id)<str(b.id) if is_equal_approx(da,db) else da<db)
	return found[0] if not found.is_empty() else {}
