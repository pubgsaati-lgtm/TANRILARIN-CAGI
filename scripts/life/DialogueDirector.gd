extends "res://scripts/life/LifeService.gd"
const SCHEMA = preload("res://scripts/life/DialogueSchema.gd")
const PILOTS := [1,2,8]
func data() -> Dictionary:
	var living: Dictionary = life.powers.data()
	if not living.has("dialogue"): living.dialogue = {"version":1,"rules":[],"memory":{}}
	return living.dialogue
func context(person) -> Dictionary:
	var profile: Dictionary = person.data
	var public := public_context(person)
	var venue: Dictionary = state.data.properties.get(life.home_id,{}) if game.inside_home else {}
	var known_event: Dictionary = life.personality.personal_event(profile)
	var last: Dictionary = life.personality.latest(profile)
	return {"always":true,"public":public,"private":not public,"work":person.move_mode=="work","aid":str(last.get("key","")).begins_with("aid_"),"broken_promise":life.personality.reluctant(profile),"event":not known_event.is_empty(),"event_text":str(known_event.get("text","")),"worship":game.inside_home and life.worship.data().venues.get(state.data.region_id,"")==life.home_id,"lodge":venue.get("building_kind","") in ["lodge","dergah","tekke"],"season":game._season(),"weather":actual_weather()}
func public_context(person) -> bool:
	if not game.inside_home:
		for witness in game.villagers:
			if witness==person or not witness.visible or witness.data.get("dead",false) or witness.position.distance_to(person.position)>=160: continue
			var query := PhysicsRayQueryParameters2D.create(person.position,witness.position,2)
			if game.get_world_2d().direct_space_state.intersect_ray(query).is_empty(): return true
		return false
	if not life.visits.active_id.is_empty():
		var people: Array = life.chapter.room_people()
		var origin := Vector2(-1000,-1000)
		for entry in people:
			if entry.person==person: origin = entry.position
		if origin.x<0: return false
		for entry in people:
			if entry.person!=person and origin.distance_to(entry.position)<160: return true
		return false
	var positions: Dictionary = game.v07_home.guest_positions
	var key := str(int(person.data.id))
	if not positions.has(key): return false
	var origin: Vector2 = positions[key]
	for guest in life.gatherings.guests():
		var other_key := str(int(guest.id))
		if other_key==key or not positions.has(other_key): continue
		var destination: Vector2 = positions[other_key]
		if origin.distance_to(destination)<160 and room_line_clear(origin,destination,game.v07_home.building_kind()): return true
	return false
static func room_line_clear(origin: Vector2, destination: Vector2, kind: String) -> bool:
	for wall in preload("res://scripts/life/BuildingInteriors.gd").walls(kind):
		if wall.has_point(origin) or wall.has_point(destination): return false
		var corners := [wall.position,Vector2(wall.end.x,wall.position.y),wall.end,Vector2(wall.position.x,wall.end.y)]
		for index in range(4):
			if Geometry2D.segment_intersects_segment(origin,destination,corners[index],corners[(index+1)%4])!=null: return false
	return true
func known_contradiction(profile: Dictionary) -> String:
	if life.get("doctrine")==null: return ""
	var doctrine: Dictionary = life.doctrine.data()
	var read_books: Dictionary = profile.get("read_books",{})
	for identifier in doctrine.editions:
		if not read_books.has(str(identifier)): continue
		var edition: Dictionary = doctrine.editions[identifier]
		for key in edition.rules:
			if not doctrine.rules.has(key): continue
			var old: Dictionary = edition.rules[key]
			var current: Dictionary = doctrine.rules[key]
			if old.enabled!=current.enabled or old.kind!=current.kind or old.start!=current.start or old.finish!=current.finish:
				return "Okuduğum «%s» kitabındaki «%s» kuralı şimdi farklı. Bu değişikliği açıklar mısın?" % [edition.title,old.title]
	return ""
func actual_weather() -> String:
	var climate: Dictionary = game.climate.snapshot()
	if float(climate.get("snowfall",0))>0.15: return "kar yağıyor"
	if float(climate.get("rain",0))>0.15: return "yağmurlu"
	if float(climate.get("wind",0))>0.65: return "rüzgârlı"
	if float(climate.get("fog",0))>0.4: return "sisli"
	if float(climate.get("clouds",0))>0.5: return "bulutlu"
	return "açık"
func preview(person, rules: Array = []) -> Dictionary:
	var ctx := context(person)
	var text: String = life.personality.greeting(person.data)
	var replies: Array = [{"text":"Seni dinliyorum.","action":"listen"},{"text":"İnancını konuşalım.","action":"values"},{"text":"Şimdilik görüşürüz.","action":"close"}]
	var authored := false
	for rule in rules:
		if SCHEMA.valid_rule(rule) and int(rule.npc)==int(person.data.id) and ctx.get(rule.condition,false):
			text = rule.line
			replies = rule.replies.duplicate(true)
			authored = true
			break
	if not authored and int(person.data.id) in PILOTS:
		text = {1:"Önce birbirimizi dinleyelim. ",2:"Anlattıklarının dayanağını merak ediyorum. ",8:"Kendi kararımı kendim vermek isterim. "}[int(person.data.id)]+text
	var contradiction := known_contradiction(person.data)
	if not contradiction.is_empty(): text += " "+contradiction
	if ctx.work: text = "İş başındayım; kısa konuşabilirim. "+text
	if ctx.public: text += " Bunu herkesin önünde uzun uzun açmak istemiyorum."
	elif ctx.event and str(ctx.event_text) not in text: text += " Aklımda kalan: "+str(ctx.event_text)
	elif int(person.data.get("trust",0))>=60: text += " Baş başayken daha rahat konuşabiliyorum."
	if ctx.worship: text += " Burada ibadet ve içimdeki sorular üzerine konuşmak istiyorum."
	elif ctx.lodge: text += " Dergâhta biraz soluklanıp derdimi anlatmak istiyorum."
	text += " Mevsim %s; bugün hava %s." % [ctx.season,ctx.weather]
	return {"line":text,"replies":replies,"context":ctx,"topic":life.personality.topic(person.data)+":"+str(ctx.public)+":"+str(ctx.weather)}
func remember(uid: String, topic: String, text: String) -> void:
	var memory: Dictionary = data().memory
	if not memory.has(uid):
		if memory.size()>=1024: memory.erase(memory.keys()[0])
		memory[uid] = []
	memory[uid].append({"topic":topic,"line":text.left(2000),"at":state.now()})
	while memory[uid].size()>12: memory[uid].pop_front()
func show_person(identifier: int) -> void:
	var person = npc(identifier)
	if not nearby(person) or busy(): return
	var view := preview(person,data().rules)
	var history: Array = data().memory.get(str(person.data.uid),[])
	var repeated := false
	for memory in history:
		if memory.topic==view.topic and state.now()-float(memory.at)<720: repeated = true
	life.quick.clear(str(person.data.name)+" · Bağlama göre sohbet")
	life.quick.feedback.text = ("Bunu az önce konuştuk. "+view.line) if repeated else view.line
	remember(str(person.data.uid),view.topic,view.line)
	for reply in view.replies:
		life.quick.button(reply.text,respond.bind(identifier,str(reply.action)))
func respond(identifier: int, action: String) -> void:
	if action=="close": life.quick.hide(); return
	if action not in SCHEMA.ACTIONS: return
	var outcome: Dictionary = life.seat_conversations.talk(identifier,action) if life.seat_conversations.can_talk(identifier) else life.personality.converse(identifier,action)
	life.quick.feedback.text = outcome.reason
	var person = npc(identifier)
	if person!=null: remember(str(person.data.uid),"reply:"+action,str(outcome.reason))
func open_editor() -> void:
	var editor = preload("res://scripts/life/DialogueEditor.gd").new()
	editor.setup(self)
