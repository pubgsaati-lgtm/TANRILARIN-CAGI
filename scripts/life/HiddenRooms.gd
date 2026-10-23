extends "res://scripts/life/LifeService.gd"

func parent() -> String:
	return str(state.data.properties.get(life.home_id,{}).get("secret_parent",life.home_id))

func build(shelf: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	var identifier: String = life.home_id+".ritual"
	if not life.library.nearby_shelf(shelf) or -1 not in property.get("owners",[]) or property.has("secret_parent"): return result(false,"Kendi evindeki kitaplığın yanına gel.")
	if state.data.properties.has(identifier): return result(false,"Bu evin gizli odası zaten var.")
	if game.coins<40 or game.wood<12 or game.stone<8: return result(false,"Gizli oda: 40 altın, 12 odun, 8 taş ve 180 dakika.")
	if life.library.spend(180)<180 or not life.library.safe(): return result(false,"İnşaat tehlike nedeniyle tamamlanamadı; malzemeler alınmadı.")
	if game.coins<40 or game.wood<12 or game.stone<8: return result(false,"İnşaat bitiminde malzemeler yetersiz.")
	game.coins -= 40
	game.wood -= 12
	game.stone -= 8
	var room: Dictionary = property.duplicate(true)
	room.merge({"name":"Gizli ayin odası","secret_parent":life.home_id,"secret_shelf":shelf,"known_by":["player"],"secret_access":[],"layout":[],"furnished":true,"fire_lit":false,"price":0,"residents":[],"history":[],"pantry_migrated":true},true)
	for field in ["floorplan","floor_layouts","floor_doors","active_floor","ready_preset"]: room.erase(field)
	room.erase("studio_signature")
	room.erase("visual_items")
	room.erase("offer")
	room.erase("lease")
	room.erase("construction")
	room.for_rent = false
	state.data.properties[identifier] = room
	return result(true,"Kitaplığın arkasında gizli oda tamamlandı. Erişim yalnız sende.")

func switch_to(identifier: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.is_empty() or not life.library.safe(): return result(false,"Geçiş güvenli değil.")
	life.capture_home()
	if life.saved_founder.is_empty() and property.has("secret_parent") and life.home_id==str(state.data.region_id)+".founder_home":
		var founder: Dictionary = state.data.properties[life.home_id]
		life.saved_founder = {"home_items":founder.layout.duplicate(true),"home_layout_started":founder.furnished,"fire_lit":founder.fire_lit}
	life.close()
	life.home_id = identifier
	game.fire_lit = bool(property.fire_lit)
	game.home_items = property.layout.duplicate(true)
	game.v07_home.configure(game.home_items,false)
	game.v07_home.set_fire_lit(game.fire_lit)
	game.v07_home.show()
	if identifier==str(state.data.region_id)+".founder_home": life.saved_founder.clear()
	return result(true,"Geçitten geçtin.")

func traverse(shelf: String = "") -> Dictionary:
	if not game.inside_home or busy(): return result(false,"Önce geçidin yanına gel.")
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if property.has("secret_parent"): return switch_to(str(property.secret_parent))
	var room: Dictionary = state.data.properties.get(life.home_id+".ritual",{})
	if room.is_empty(): return result(false,"Önce kitaplık arkasına gizli oda inşa et.")
	if not shelf.is_empty() and shelf!=room.get("secret_shelf",""): return result(false,"Geçit bu kitaplığın arkasında değil.")
	var near_passage: bool = life.library.nearby_shelf(str(room.secret_shelf))
	if shelf.is_empty():
		for item in game.v07_home.furniture:
			if item.get("behavior","")=="door" and game.v07_home.actor_position.distance_to(Vector2(item.x,item.y))<=110: near_passage = true
	if not near_passage: return result(false,"Gizli geçidin yanına gel.")
	if -1 not in property.get("owners",[]) and "player" not in room.get("secret_access",[]): return result(false,"Gizli odaya erişim iznin yok.")
	return switch_to(life.home_id+".ritual")

func authorize(identifier: int, allowed: bool) -> Dictionary:
	var room: Dictionary = state.data.properties.get(parent()+".ritual",{})
	var person = npc(identifier)
	if room.is_empty() or -1 not in room.get("owners",[]) or not known(person) or not nearby(person) or not person.data.get("follower",false): return result(false,"İzni tanıdığın müridine yüz yüze ver.")
	var uid: String = person.data.uid
	if allowed:
		if uid not in room.secret_access: room.secret_access.append(uid)
		if uid not in room.known_by: room.known_by.append(uid)
	else: room.secret_access.erase(uid)
	return result(true,"Erişim güncellendi. İzni kaldırılan kişi odanın varlığını unutmaz.")
