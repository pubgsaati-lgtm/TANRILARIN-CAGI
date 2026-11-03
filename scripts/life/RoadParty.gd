extends "res://scripts/life/LifeService.gd"
func data() -> Array: return life.continuity.data().party
func reserved(uid: String) -> bool:
	return uid in data() or life.continuity.data().returning.has(uid)
func begin() -> void:
	data().clear()
	for person in game.villagers:
		if person.data.get("escort_mode","")!="follow" or person.position.distance_to(game.player.position)>130 or not life.escort.willing(person.data): continue
		if life.operations.reserved(str(person.data.uid)): continue
		data().append(str(person.data.uid))
		person.visible=false
		person.go_to(person.position,"life_road_party")
func arrive(region: String) -> void:
	for uid in data():
		if str(uid).get_slice(":",0)!=region:
			life.continuity.data().returning[uid]=state.now()+life.travel_conditions.minutes()
		else: release(uid)
	data().clear()
func release(uid: String) -> void:
	var profile: Dictionary=life.operations.profile(uid)
	for field in ["escort_mode","escort_region","escort_home","gathering_venue"]: profile.erase(field)
	for person in game.villagers:
		if str(person.data.uid)==uid:
			person.visible=not person.data.get("inside",false)
			person.go_to(Vector2(float(profile.get("home_x",person.position.x)),float(profile.get("home_y",person.position.y))),"routine")
func advance(to: float) -> void:
	var returning: Dictionary=life.continuity.data().returning
	for uid in returning.keys():
		if to>=float(returning[uid]):
			release(uid)
			returning.erase(uid)
	for uid in data().duplicate():
		if life.operations.profile(uid).get("dead",false): data().erase(uid)
	if not life.journey.data().active and not data().is_empty(): arrive(state.data.region_id)
	for person in game.villagers:
		if reserved(str(person.data.uid)):
			person.visible=false
			person.go_to(person.position,"life_road_party")
func rest() -> String:
	var count:=0
	for uid in data():
		var profile: Dictionary=life.operations.profile(uid)
		if profile.is_empty() or profile.get("dead",false): continue
		profile.life_thirst=maxf(0,float(profile.get("life_thirst",0))-25)
		count+=1
	return " %d yol arkadaşın da çeşmede su içti. Varışta kendi köylerine dönecekler." % count if count>0 else ""
func paint(canvas, center: Vector2, moving: bool, facing: int, elapsed: float) -> void:
	var index:=0
	for uid in data():
		var profile: Dictionary=life.operations.profile(uid)
		if profile.is_empty() or profile.get("dead",false): continue
		var at: Vector2=center+Vector2(-50-(index%2)*55,35+(index/2)*40)
		preload("res://scripts/CharacterVisual.gd").paint(canvas,at,profile,int(profile.get("id",0)),facing,int(elapsed*8)%4 if moving else 0)
		index+=1
