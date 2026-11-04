extends "res://scripts/life/LifeService.gd"
const DURATION_MINUTES := 60

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("personal_prayer"): root.personal_prayer = {"active":{},"rewarded":{},"witnesses":{}}
	return root.personal_prayer

func clear_line(origin: Vector2, destination: Vector2) -> bool:
	var steps: int = maxi(1,int(ceilf(origin.distance_to(destination)/8.0)))
	for index in range(steps+1):
		if not game.v07_home.walkable(origin.lerp(destination,float(index)/steps)): return false
	return true

func mat_position(item: Dictionary) -> Vector2:
	return Vector2(float(item.get("x",0)),float(item.get("y",0)))

func is_mat(item: Dictionary) -> bool:
	var asset: String = str(item.get("asset","")).get_file().to_lower()
	var kind: String=str(state.data.properties.get(life.home_id,{}).get("building_kind",""))
	var prayer_room: bool=kind in ["mescit","mosque","worship","chapel"] or life.worship.data().venues.get(state.data.region_id,"")==life.home_id
	return "seccade" in asset or "prayer_mat" in asset or "saf_halisi" in asset or (prayer_room and item.get("seatable",false) and item.get("layer","")=="floor")

func reserved(position: Vector2) -> bool:
	if not npc_visit.is_empty() and Vector2(npc_visit.x,npc_visit.y).distance_to(position)<42: return true
	for guest in (game.v07_home.guest_frame if game.v07_home.current_floor==0 else []):
		var key: String = str(int(guest.get("id",-1)))
		var feet: Vector2 = game.v07_home.guest_positions.get(key,Vector2(-1000,-1000))
		if feet.distance_to(position)<42: return true
		if Vector2(float(guest.get("x",-1000)),float(guest.get("y",-1000))).distance_to(position)<42: return true
	for meeting in state.data.meetings.values():
		if meeting.get("venue","")!=life.home_id or not meeting.has("worship"): continue
		if meeting.get("status","")=="gathering": return true
		if meeting.get("status","")=="scheduled" and float(meeting.starts_at)-state.now()<=30: return true
	return false

func available() -> Dictionary:
	if not life.worship.worship_venue(life.home_id,state.data.region_id): return result(false,"İbadet için dergâha veya ibadethaneye git.")
	if busy() or not game.inside_home or life.home_id.is_empty() or life.sleeping.active or life.library.occupied or life.lessons.studying: return result(false,"İbadet için iç mekânda boş bir seccadeye yaklaş.")
	for item in game.v07_home.furniture:
		if not is_mat(item): continue
		var spot: Vector2 = mat_position(item)
		if game.v07_home.actor_position.distance_to(spot)>45 or not clear_line(game.v07_home.actor_position,spot): continue
		if reserved(spot): return result(false,"Seccade dolu veya cemaat için ayrılmış.")
		return {"ok":true,"reason":"Bireysel ibadet %d oyun dakikası sürer." % DURATION_MINUTES,"mat":str(item.get("studio_id",item.get("seat_id",""))),"x":spot.x,"y":spot.y}
	return result(false,"Ulaşılabilir boş bir seccadeye yaklaş.")

func start() -> Dictionary:
	if not data().active.is_empty(): return result(false,"Zaten ibadet ediyorsun.")
	var option: Dictionary = available()
	if not option.ok: return option
	data().active = {"venue":life.home_id,"floor":game.v07_home.current_floor,"region":state.data.region_id,"mat":option.mat,"x":option.x,"y":option.y,"last":state.now(),"minutes":0.0}
	return result(true,"İbadete başladın. 60 oyun dakikası seccadenin yanında kal; ayrılmak ibadeti iptal eder.")

func cancel() -> Dictionary:
	data().active = {}
	return result(true,"Bireysel ibadet sona erdi; tamamlanmayan ibadet ödül vermez.")

func tick() -> void:
	tick_npc()
	var active: Dictionary = data().active
	if active.is_empty(): return
	if game.v07_home.current_floor!=int(active.get("floor",0)) or not game.inside_home or life.home_id!=active.venue or state.data.region_id!=active.region:
		cancel()
		return
	var option: Dictionary = available()
	if not option.ok or str(option.get("mat",""))!=active.mat or Vector2(option.get("x",-1000),option.get("y",-1000)).distance_to(Vector2(active.x,active.y))>1: cancel()

func advance(from: float, to: float) -> void:
	tick()
	advance_npc(from,to)
	var active: Dictionary = data().active
	if active.is_empty(): return
	active.minutes += maxf(0,to-maxf(from,float(active.last)))
	active.last = maxf(to,float(active.last))
	if float(active.minutes)<DURATION_MINUTES: return
	var day: int = int(floorf(to/1440.0))
	if int(data().rewarded.get("player",-1))!=day:
		game.stamina = mini(100,game.stamina+5)
		data().rewarded["player"] = day
	for guest in (game.v07_home.guest_frame if game.v07_home.current_floor==0 else []):
		var person = npc(int(guest.get("id",-1)))
		if person==null or not known(person) or not life.worship.eligible(person.data): continue
		var feet: Vector2 = game.v07_home.guest_positions.get(str(int(person.data.id)),Vector2(-1000,-1000))
		if feet.distance_to(game.v07_home.actor_position)>105 or not clear_line(feet,game.v07_home.actor_position): continue
		var uid: String = str(person.data.uid)
		if int(data().witnesses.get(uid,-1))==day: continue
		person.data.trust = mini(100,int(person.data.get("trust",0))+1)
		data().witnesses[uid] = day
	data().active = {}
	game._event("Bireysel ibadet tamamlandı. Günün ilk ibadeti yorgunluğu 5 azaltır.")

func status_text() -> String:
	if data().active.is_empty(): return available().reason
	return "Bireysel ibadet · %d / %d oyun dakikası · Ayrılırsan iptal olur." % [int(data().active.minutes),DURATION_MINUTES]
var npc_visit: Dictionary = {}

func active() -> bool:
	return not data().active.is_empty()

func npc_reserved(identifier: int) -> bool:
	return not npc_visit.is_empty() and int(npc_visit.id)==identifier

func npc_free(person) -> bool:
	if person==null or not life.worship.eligible(person.data) or busy(): return false
	if person.move_mode in ["attack","defend","flee","down","work","construction"]: return false
	if int(person.data.get("hp",100))<60 or life.requests.has_status(person.data,"illness"): return false
	var phase: String = life.daily.phase(person.data,game.minute)
	var day: int = int(state.now()/1440)
	if phase!="home" and not (phase=="shopping" and int(person.data.get("daily_purchase",-1))==day): return false
	if life.operations.reserved(str(person.data.uid)) or life.escort.reserved(person.data) or life.home_visitors.reserved(person.data) or life.property_links.reserved(person.data) or game.omens.reserved(person): return false
	return true

func request_npc(person) -> bool:
	if game.v07_home.current_floor>0 or not npc_visit.is_empty() or not game.inside_home or not npc_free(person) or life.gatherings.reserved(int(person.data.id)): return false
	if person.data.get("inside",false) or person.data.has("gathering_venue"): return false
	if int(data().rewarded.get(str(person.data.uid),-1))==int(state.now()/1440): return false
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if not property.get("public_access",false) or not property.get("built",false) or int(property.get("damage",0))>0 or property.get("building_kind","") not in ["mescit","dergah","tekke"]: return false
	for item in game.v07_home.furniture:
		if not is_mat(item): continue
		var spot: Vector2 = mat_position(item)
		if reserved(spot) or (active() and spot.distance_to(Vector2(data().active.x,data().active.y))<42): continue
		if game.v07_home.guest_route(game.v07_home.ENTRY,spot).is_empty(): continue
		npc_visit = {"id":int(person.data.id),"uid":str(person.data.uid),"venue":life.home_id,"region":state.data.region_id,"stage":"travel","x":spot.x,"y":spot.y,"minutes":0.0,"last":state.now(),"deadline":state.now()+120}
		person.go_to(life.gatherings.worship_entry_approach(life.gatherings.worship_door(npc_visit)),"life_personal_prayer")
		return true
	return false

func dismiss_npc() -> void:
	if npc_visit.is_empty(): return
	var person = npc(int(npc_visit.id))
	if person!=null:
		person.data.erase("personal_prayer_inside")
		person.visible = not person.data.get("dead",false)
		person.go_to(person.position,"routine")
	npc_visit = {}

func tick_npc() -> void:
	if npc_visit.is_empty():
		for person in game.villagers:
			if person.data.get("personal_prayer_inside",false):
				person.data.erase("personal_prayer_inside")
				person.visible = not person.data.get("dead",false)
			if request_npc(person): break
		return
	var person = npc(int(npc_visit.id))
	if game.v07_home.current_floor>0 or person==null or not game.inside_home or life.home_id!=npc_visit.venue or state.data.region_id!=npc_visit.region:
		dismiss_npc()
		return
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	var mat_remains: bool = false
	for item in game.v07_home.furniture:
		if is_mat(item) and mat_position(item).distance_to(Vector2(npc_visit.x,npc_visit.y))<1: mat_remains = true
	var interrupted: bool = not npc_free(person) or not mat_remains or not property.get("public_access",false) or int(property.get("damage",0))>0 or state.now()>=float(npc_visit.deadline) or state.now()<float(npc_visit.last)
	for meeting in state.data.meetings.values():
		if meeting.get("venue","")!=npc_visit.venue or not meeting.has("worship"): continue
		if meeting.get("status","")=="gathering" or (meeting.get("status","")=="scheduled" and float(meeting.starts_at)-state.now()<=90): interrupted = true
	if interrupted:
		if npc_visit.stage=="travel":
			dismiss_npc()
			return
		npc_visit.stage = "exit"
	if npc_visit.stage=="travel":
		var door: Vector2 = life.gatherings.worship_door(npc_visit)
		if person.position.distance_to(door)>24:
			person.go_to(life.gatherings.worship_entry_approach(door),"life_personal_prayer")
			return
		person.visible = false
		person.data.personal_prayer_inside = true
		npc_visit.stage = "inside"
		npc_visit.last = state.now()
	var feet: Vector2 = game.v07_home.guest_positions.get(str(int(npc_visit.id)),game.v07_home.ENTRY)
	if npc_visit.stage=="exit" and feet.distance_to(game.v07_home.ENTRY)<12: dismiss_npc()

func npc_guests() -> Array:
	if npc_visit.is_empty() or npc_visit.stage=="travel" or not game.inside_home or life.home_id!=npc_visit.venue: return []
	var leaving: bool = npc_visit.stage=="exit"
	var spot: Vector2 = game.v07_home.ENTRY if leaving else Vector2(npc_visit.x,npc_visit.y)
	return [{"id":int(npc_visit.id),"x":spot.x,"y":spot.y,"seated":false,"can_sit":false,"action":"" if leaving else "worship","worship_seated":true,"facing":3}]

func advance_npc(from: float, to: float) -> void:
	if npc_visit.is_empty() or npc_visit.stage!="inside": return
	var feet: Vector2 = game.v07_home.guest_positions.get(str(int(npc_visit.id)),game.v07_home.ENTRY)
	if feet.distance_to(Vector2(npc_visit.x,npc_visit.y))<8:
		npc_visit.minutes += maxf(0,to-maxf(from,float(npc_visit.last)))
	npc_visit.last = to
	if float(npc_visit.minutes)>=DURATION_MINUTES:
		data().rewarded[str(npc_visit.uid)] = int(to/1440)
		npc_visit.stage = "exit"

func position_reserved(position: Vector2) -> bool:
	if active() and Vector2(data().active.x,data().active.y).distance_to(position)<48: return true
	return not npc_visit.is_empty() and Vector2(npc_visit.x,npc_visit.y).distance_to(position)<48

# Add a small initial supply of mats to existing public prayer rooms without
# replacing furniture. A saved marker respects later intentional removals.
func ensure_public_mats(room) -> void:
	# The saved Toolkit layout owns all decorative mats. Remove only our old
	# migration-generated extras, never an explicitly authored object.
	if room.studio_authored():
		var authored: Array=life.interiors.rooms.get(life.home_id,[])
		room.furniture.assign(room.furniture.filter(func(item):
			var key: String=str(item.get("studio_id",""))
			return not key.begins_with("public_prayer_mat_") or authored.any(func(spec): return str(spec.get("id",""))==key)))
		return
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if not property.get("public_access",false) or property.get("building_kind","") not in ["mescit","tekke","dergah"] or property.get("personal_mats_initialized",false): return
	for item in room.furniture:
		if is_mat(item):
			property.personal_mats_initialized = true
			return
	var asset := "res://assets/packs/dergah-kit/prayer_mat.png"
	if not FileAccess.file_exists(asset): return
	var added := 0
	var serial := 0
	for y in [440.0,500.0,350.0,280.0]:
		for x in [400.0,520.0,760.0,880.0,280.0,1000.0]:
			if added>=4: break
			var spot := Vector2(x,y)
			var clear := true
			for offset in [Vector2.ZERO,Vector2(-32,-44),Vector2(32,-44),Vector2(-32,44),Vector2(32,44)]:
				if not room.walkable(spot+offset): clear = false
			for existing in room.furniture:
				if is_mat(existing) and mat_position(existing).distance_to(spot)<110: clear = false
			if not clear or room.guest_route(room.ENTRY,spot).is_empty(): continue
			var identifier: String = "public_prayer_mat_"+str(serial)
			while room.furniture.any(func(item): return str(item.get("studio_id",""))==identifier or str(item.get("id",""))==identifier):
				serial += 1
				identifier = "public_prayer_mat_"+str(serial)
			room.furniture.append({"id":identifier,"studio_id":identifier,"asset":asset,"behavior":"decor","type":7,"rotation":0,"layer":"floor","x":x,"y":y,"width":68,"height":92,"angle":0,"z":-1,"flip_x":false,"flip_y":false,"solid":false,"collision":{"width":60,"height":84}})
			serial += 1
			added += 1
	if added>0:
		property.personal_mats_initialized = true
		property.layout = room.snapshot()
		property.furnished = true
