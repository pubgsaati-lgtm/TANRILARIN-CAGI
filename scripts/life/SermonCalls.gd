extends "res://scripts/life/LifeService.gd"

var queue: Array[Dictionary] = []
var pending: Array[Dictionary] = []

func fold(text: String) -> String:
	return text.replace("İ","i").replace("I","ı").to_lower()

func match_calls(text: String) -> Array[String]:
	var matched: Array[String] = []
	var normalized := fold(text)
	if normalized.contains('"') or normalized.contains("“") or normalized.contains("”"): return matched
	for negative in ["gelmesin","istemiyorum","demiyorum","demeyin","söylemeyin"]:
		if normalized.contains(negative): return matched
	var expression := RegEx.new()
	expression.compile("[^a-zçğıöşü0-9]+")
	normalized = " "+expression.sub(normalized," ",true).strip_edges()+" "
	for identifier in catalog.entries:
		var entry: Dictionary = catalog.entries[identifier]
		if entry.kind != "call": continue
		for phrase in entry.phrases:
			if normalized.contains(" "+fold(phrase)+" "):
				matched.append(identifier)
				break
	return matched

func proclaim(text: String, audience_ids: Array) -> void:
	for identifier in match_calls(text):
		var need: String = catalog.entries[identifier].need
		for person_id in audience_ids:
			var person = npc(int(person_id))
			if life.operations.reserved(str(state.data.region_id)+":"+str(int(person_id))): continue
			if person == null or person.data.get("dead",false) or person.move_mode in ["attack","down","flee"] or game.omens.reserved(person): continue
			var description: Dictionary = life.requests.describe(int(person_id))
			if not description.get(need,false): continue
			if queue.any(func(item): return int(item.id) == int(person_id)): continue
			if game.visitor == person: game.visitor = null
			queue.append({"id":int(person_id),"need":need,"expires":state.now()+120.0})

func advance(now: float) -> void:
	if game.sermon_step != -1: return
	for entry in queue.duplicate():
		var person = npc(int(entry.id))
		if life.operations.reserved(str(state.data.region_id)+":"+str(int(entry.id))): continue
		if person == null or person.data.get("dead",false) or now >= float(entry.expires) or (entry.need != "introduction" and not life.requests.describe(int(entry.id)).get(entry.need,false)) or (entry.need == "introduction" and known(person)):
			queue.erase(entry)
			if person != null and person.move_mode == "life_call": person.go_to(person.position,"routine")
			continue
		if person.move_mode in ["attack","down","flee"] or game.omens.reserved(person): continue
		if person.position.distance_to(game.player.position) > 65:
			person.go_to(game.player.position+Vector2(36,24),"life_call")
		elif not life.panel.visible and queue[0] == entry and not game._dialog_active() and not game.v07_hub.visible and not game.v08_panel.visible:
			if entry.need == "introduction" or not known(person):
				if not life.quick.visible: life.quick.person(int(entry.id))
				continue
			person.say("Çağrını duydum. Yardım eder misin?",5)
			life.open("people",{"npc":int(entry.id)})

func dismiss(identifier: int) -> void:
	queue = queue.filter(func(item): return int(item.id) != identifier)
	var person = npc(identifier)
	if person != null and person.move_mode == "life_call": person.go_to(person.position,"routine")

func cancel() -> void:
	for entry in queue.duplicate(): dismiss(int(entry.id))
	queue.clear()
