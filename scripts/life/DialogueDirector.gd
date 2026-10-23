extends "res://scripts/life/LifeService.gd"
const SCHEMA = preload("res://scripts/life/DialogueSchema.gd")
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
			if old.enabled!=current.enabled or old.kind!=current.kind or old.start!=current.start or old.finish!=current.finish or old.get("item_filter","")!=current.get("item_filter",""):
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
	var replies: Array = default_replies(person.data)
	var authored := false
	for rule in rules:
		if SCHEMA.valid_rule(rule) and SCHEMA.matches(rule,person.data) and ctx.get(rule.condition,false):
			text = render_line(rule.line,person.data)
			replies = rule.replies.duplicate(true)
			authored = true
			break
	if not authored: text = voice(person.data)+text
	var contradiction := known_contradiction(person.data)
	if not contradiction.is_empty(): text += " "+contradiction
	if ctx.work: text = "İş başındayım; kısa konuşabilirim. "+text
	if ctx.public: text += " Bunu herkesin önünde uzun uzun açmak istemiyorum."
	elif ctx.event and str(ctx.event_text) not in text: text += " Aklımda kalan: "+str(ctx.event_text)
	elif int(person.data.get("trust",0))>=60: text += " Baş başayken daha rahat konuşabiliyorum."
	if ctx.worship: text += " Burada ibadet ve içimdeki sorular üzerine konuşmak istiyorum."
	elif ctx.lodge: text += " Dergâhta biraz soluklanıp derdimi anlatmak istiyorum."
	if not authored and life.personality.topic(person.data)=="introduction" and posmod((str(person.data.uid)+str(int(state.now()/1440))).hash(),4)==0:
		text += " Bugün hava %s; dışarıdaki işlerini bitirebildin mi?" % ctx.weather
	return {"line":text,"replies":replies,"context":ctx,"topic":life.personality.topic(person.data)+":"+str(ctx.public)}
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
	life.quick.clear((str(person.data.name) if known(person) else "Tanımadığın köylü")+" · Bağlama göre sohbet")
	life.quick.focus_actor = person
	life.quick.feedback.text = life.personality.repeat_response(person.data) if repeated else view.line
	remember(str(person.data.uid),view.topic,view.line)
	for reply in view.replies:
		life.quick.button(reply.text,respond.bind(identifier,str(reply.action)))
func respond(identifier: int, action: String) -> void:
	if action=="close": life.quick.hide(); return
	if action not in SCHEMA.ACTIONS: return
	var outcome: Dictionary = life.seat_conversations.talk(identifier,action) if life.seat_conversations.can_talk(identifier) else life.personality.converse(identifier,action)
	life.quick.show_outcome(outcome)
	var person = npc(identifier)
	if person!=null: remember(str(person.data.uid),"reply:"+action,str(outcome.reason))
func open_editor() -> void:
	var editor = preload("res://scripts/life/DialogueEditor.gd").new()
	editor.setup(self)

func voice(profile: Dictionary) -> String:
	match str(profile.get("belief_stance","")):
		"kuşkucu": return "Önce neye dayandığını anlamak isterim. "
		"araştırmacı": return "Sebepleri birlikte düşünelim. "
		"bağımsız": return "Karar vermeden önce kendi payıma düşüneyim. "
		_: return life.personality.line(profile,["Sözünü kesmeden dinleyeyim. ","Acele etmeden konuşalım. ","Aklındakini açıkça söyleyebilirsin. "])
func render_line(text: String, profile: Dictionary) -> String:
	var memory: Dictionary = life.personality.latest(profile)
	if memory.is_empty(): memory = life.personality.personal_event(profile)
	return text.replace("{name}",str(profile.get("name",""))).replace("{job}",str(profile.get("job",""))).replace("{memory}",str(memory.get("text","")))
func roster() -> Array:
	var records: Array = []
	for region in catalog.entries:
		if catalog.entries[region].kind!="region": continue
		var existing: Array = life.regions.people(region)
		if not existing.is_empty():
			for profile in existing: records.append(profile.duplicate(true))
			continue
		# Unvisited-region authoring mirrors Regions.load_region without instantiating,
		# travelling, saving, or introducing anybody to the player.
		var templates: Array = life.regions.templates if not life.regions.templates.is_empty() else game.initial_profiles
		for index in range(mini(int(catalog.entries[region].population),templates.size())):
			var profile: Dictionary = templates[index].duplicate(true)
			profile.id = index
			profile.uid = str(region)+":"+str(index)
			if region!="karakuyu": profile.name = ["Selim","Elif","Tahir","Dilan","Cem","İpek"][index%6]
			profile.erase("community_memories")
			life.blueprint.apply_profile(region,profile)
			records.append(profile)
	return records
func roster_caption(profile: Dictionary) -> String:
	var region: String = str(profile.uid).get_slice(":",0)
	return "%s · %s · %s" % [profile.name,catalog.entries.get(region,{}).get("name",region),profile.get("job","Köylü")]
func preview_uid(uid: String, rule: Dictionary) -> Dictionary:
	for person in game.villagers:
		if str(person.data.uid)==uid: return preview(person,[rule])
	for profile in roster():
		if str(profile.uid)!=uid: continue
		# No offscreen weather/witness/work assumptions. Only unconditional rules
		# can be evaluated without a physical actor in the active region.
		return {"line":render_line(str(rule.line),profile) if rule.condition=="always" else voice(profile)+life.personality.greeting(profile),"context":{"always":true},"remote":true}
	return {}

func default_replies(profile: Dictionary) -> Array:
	var values := "İnancını konuşalım."
	match str(profile.get("belief_stance","")):
		"kuşkucu": values = "Sorularını ve itirazlarını dinlemek isterim."
		"araştırmacı": values = "Düşüncelerimizin dayanaklarını konuşalım."
		"bağımsız": values = "Kararın sana ait; fikirlerimizi paylaşalım."
	return [{"text":"Seni dinliyorum.","action":"listen"},{"text":values,"action":"values"},{"text":"Şimdilik görüşürüz.","action":"close"}]
