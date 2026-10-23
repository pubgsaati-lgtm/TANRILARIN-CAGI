extends "res://scripts/life/LifeService.gd"

func data() -> Dictionary:
	var career: Dictionary = life.career.data()
	if not career.has("rewards"): career.rewards = {"granted":false,"lodge":"","robe":false,"turban":false,"equipped":false,"old_style":0,"old_clothes":false,"create_cult":false}
	return career.rewards

func equipped() -> bool:
	return life!=null and bool(data().equipped) and bool(data().robe) and bool(data().turban)

func has_key(identifier: String) -> bool:
	return life!=null and bool(data().granted) and not identifier.is_empty() and str(data().lodge)==identifier

func grant() -> Dictionary:
	if data().granted: return result(true,"Görev eşyaları zaten yanında.")
	var lodge := find_lodge()
	if lodge.is_empty(): return result(false,"Dergâh için güvenli bir yer bulunamadı.")
	data().lodge = lodge
	data().granted = true
	data().robe = true
	data().turban = true
	data().old_clothes = true
	data().old_style = int(game.robe_style)
	data().equipped = true
	data().create_cult = true
	sync_visual()
	life.storage.initialize()
	life.refresh_markers()
	return result(true,"Dergâh anahtarı, cübbe ve sarık çantana verildi; eski kıyafetlerin saklandı.")

func find_lodge() -> String:
	var region: String = state.data.region_id
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if property.get("region","")==region and property.get("building_kind","") in ["dergah","tekke"] and property.get("public_access",false) and property.get("owners",[]).is_empty() and property.get("residents",[]).is_empty() and property.get("built",false) and int(property.get("damage",0))==0:
			if property.get("floorplan","")=="dergah_2floor": return str(identifier)
			if property.get("layout",[]).is_empty():
				preload("res://scripts/life/ReadyBuildings.gd").furnish(property,"dergah_2floor")
				return str(identifier)
	var identifier := region+".imam_lodge"
	if state.data.properties.has(identifier): return ""
	for y in range(220,1450,180):
		for x in range(220,2250,180):
			var spot := Vector2(x,y)
			if not life.zones.permits_building(region,spot) or not placement_clear(spot): continue
			var property := {"name":"İmam Dergâhı","region":region,"x":float(x),"y":float(y),"owners":[],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],"price":0,"fire_lit":false,"built":true,"extra":true,"building_kind":"dergah","capacity":18,"public_access":false}
			preload("res://scripts/life/ReadyBuildings.gd").furnish(property,"dergah_2floor")
			state.data.properties[identifier] = property
			return identifier
	return ""

func placement_clear(door: Vector2) -> bool:
	var footprint := Rect2(door+Vector2(-82,-76),Vector2(164,46)).grow(12)
	if not Rect2(Vector2(32,32),game.world.world_size-Vector2(64,64)).encloses(footprint): return false
	var blocks: Array = game.world.property_footprints.duplicate()
	blocks.append_array(game.world.prop_footprints)
	for center in game.world.native_house_positions: blocks.append(Rect2(center+Vector2(-55,-44),Vector2(110,48)))
	for center in game.world.home_positions: blocks.append(Rect2(center+Vector2(-54,-44),Vector2(108,48)))
	if is_instance_valid(game.world.player_cottage): blocks.append(Rect2(game.world.player_cottage.position+game.world.COTTAGE.FOOTPRINT.position,game.world.COTTAGE.FOOTPRINT.size))
	for block in blocks:
		if footprint.intersects(block) or block.grow(20).has_point(door): return false
	if game.world.nav_grid==null: return false
	var cell := Vector2i(door/32)
	if not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell): return false
	return not game.world.find_route(game.player.position,door).is_empty()

func equip(wear: bool) -> Dictionary:
	if not data().granted or not data().robe or not data().turban: return result(false,"Görev kıyafetlerin henüz yok.")
	data().equipped = wear
	game.robe_style = 1 if wear else int(data().old_style)
	sync_visual()
	return result(true,"Cübbe ve sarık giyildi." if wear else "Eski kıyafetlerin giyildi; cübbe ve sarık çantanda.")

func sync_visual() -> void:
	if equipped(): game.robe_style = 1
	game._v07_apply_outfit()

static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in ["granted","robe","turban","equipped","old_clothes","create_cult"]:
		if not value.get(key) is bool: return false
	return value.get("lodge") is String and preload("res://scripts/life/LivingSchema.gd").integer(value.get("old_style"),0,5)
