extends RefCounted

var life
var game
var state
var catalog

func setup(system) -> void:
	life = system
	game = system.game
	state = system.state
	catalog = system.catalog

func result(ok: bool, reason: String = "") -> Dictionary:
	return {"ok":ok,"reason":reason}

func npc(identifier: int):
	for person in game.villagers:
		if int(person.data.id) == identifier: return person
	return null

func nearby(person) -> bool:
	if person!=null and life.get("leadership")!=null and life.leadership.represented(person.data): return false
	if person!=null and game.inside_home and not person.data.get("dead",false):
		# Indoor citizens are drawn at independent room coordinates while their
		# exterior bodies are hidden. Talk against their real interior feet.
		var identifier: int = int(person.data.get("id",-1))
		for guest in game.v07_home.guest_frame:
			if int(guest.get("id",-1))!=identifier: continue
			var spot: Vector2 = game.v07_home.guest_positions.get(str(identifier),Vector2(-1000,-1000))
			var visual: Vector2 = game.v07_home.guest_render_point(guest)
			return minf(spot.distance_to(game.v07_home.actor_position),visual.distance_to(game.v07_home.actor_position))<=105.0
		if life.get("visits")==null or life.visits.active_id.is_empty(): return false
	if person != null and game.inside_home and life.get("visits") != null and not life.visits.active_id.is_empty():
		var door: Dictionary = life.visits.doors.get(life.visits.active_id,{})
		if door.get("kind")=="venue": return life.chapter.room_near(person)
		if door.get("kind")=="shop" and not life.visits.shop_access(str(door.shop_id)).ok: return false
		if door.get("kind")=="home" and not life.visits.available_home(door): return false
		return (life.visits.seller(str(door.shop_id))==person if door.get("kind")=="shop" else life.visits.resident(door)==person) and not person.data.get("dead",false) and life.visits.room.actor_position.distance_to(life.visits.room.keeper_position)<=155
	return person != null and not person.data.get("dead",false) and not game.inside_home and person.visible and person.position.distance_to(game.player.position) <= 80 and person.move_mode not in ["attack","down","flee"] and preload("res://scripts/life/InteractionResolver.gd").clear_path(game,person.position,true)

func known(person) -> bool:
	return person != null and bool(state.data.known_people.get(str(person.data.get("uid",str(state.data.region_id)+":"+str(person.data.id))),false))

func introduce(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy(): return result(false,"Tanışmak için yüz yüze gelmelisin.")
	if known(person): return result(true,"Zaten tanışıyorsunuz.")
	state.data.known_people[str(person.data.uid)] = true
	if not game.inside_home and game.story_step == 0: game._talk(person)
	else: person.say("Memnun oldum, ben "+str(person.data.name)+".",4)
	return result(true,"Memnun oldum, ben "+str(person.data.name)+".")

func point(entry: Dictionary) -> Vector2:
	return Vector2(float(entry.get("x",0)),float(entry.get("y",0)))

func busy() -> bool:
	return game.game_over or game.conflict.active() or game.sermon_step != -1 or game.omens.runner.active() or game.omens.ritual.get("status","") in ["scheduled","gathering","performing"]
