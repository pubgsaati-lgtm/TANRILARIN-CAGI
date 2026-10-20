extends Node

const EVENTS := {"rain":"Yağmur", "snow":"Kar"}
const PLACES := {"meeting":"Toplantı alanı", "shrine":"Sunak", "forest":"Orman açıklığı"}
const OFFERINGS := {"coins":"5 altın", "wood":"3 odun", "mana":"15 mana"}
var game
var catalog = preload("res://scripts/content/ContentCatalog.gd").new()
var rules = preload("res://scripts/content/ContentRules.gd").new()
var runner = preload("res://scripts/content/RitualRunner.gd").new()
const CONTENT_SAVE = preload("res://scripts/content/ContentSave.gd")
var recipes: Dictionary = {}
var cooldowns: Dictionary = {}
var prophecy: Dictionary = {}
var ritual: Dictionary = {}
var journal: Array[String] = []
var next_id: int = 1
var prophecy_ready: float = 0.0
var ritual_ready: float = 0.0

func setup(owner_game) -> void:
	game = owner_game
	catalog.load_directory("res://content")
	rules.setup(game,catalog)
	runner.setup(game,rules)
	for message in catalog.errors:
		log_event("İÇERİK HATASI: "+message)

func log_event(message: String) -> void:
	journal.append(message)
	if journal.size() > 30:
		journal.pop_front()
	game.society.log_event(message)

func proclaim(kind: String, days: int) -> void:
	var now: float = game._absolute_minutes()
	var definition: Dictionary = catalog.get_entry("core."+kind if kind in ["rain","snow"] else kind)
	if definition.get("category") != "prophecy" or days < 1 or days > 3 or not rules.available(definition):
		return
	if prophecy.get("status","") in ["pending","explanation"] or now < prophecy_ready:
		game._toast("Önce mevcut kehaneti sonuçlandır; yeni ilan için bir gün bekle.")
		return
	if definition.event in ["rain","snow"] and float(game.climate.get("rain" if definition.event == "rain" else "snowfall")) >= 0.25:
		game._toast("Zaten gerçekleşen hava olayını önceden bildiremezsin.")
		return
	if definition.event == "shrine_built" and game.shrine_built:
		game._toast("Sunak zaten inşa edilmiş.")
		return
	if definition.event == "brawl" and game.conflict.active():
		game._toast("Zaten süren bir kavgayı önceden bildiremezsin.")
		return
	var condition: Dictionary = rules.validate_conditions(definition.get("conditions",[]),{})
	if not condition.ok or not rules.pay(definition.get("costs",[])):
		game._toast("Kehanetin koşulları veya maliyeti karşılanmıyor.")
		return
	prophecy = {"id":next_id,"kind":kind,"definition":definition,"start":now,"baseline":game.coins,"deadline":now+float(days)*1440.0,"status":"pending"}
	next_id += 1
	log_event("KEHANET: %d gün içinde %s! Halk bu sözü hatırlayacak." % [days,definition.name])

func prophecy_definition() -> Dictionary:
	var definition = prophecy.get("definition",catalog.get_entry("core."+str(prophecy.get("kind",""))))
	return definition if definition is Dictionary else {}

func prophecy_name() -> String:
	return str(prophecy_definition().get("name",prophecy.get("kind","")))

func record_event(kind: String, _payload: Dictionary, at: float, player_caused: bool = false) -> void:
	if prophecy.get("status","") != "pending" or at < float(prophecy.get("start",0.0)) or at > float(prophecy.deadline): return
	var definition: Dictionary = prophecy_definition()
	if definition.get("event") != kind: return
	prophecy["status"] = "fulfilled"
	prophecy_ready = at+1440.0
	var reward: int = 2 if player_caused else 5
	game.fame = mini(100,game.fame+reward)
	rules.apply_effects(definition.get("effects",[]),{"id":"prophecy:%d" % prophecy.id})
	log_event("KEHANET GERÇEKLEŞTİ: %s. +%d ün.%s" % [prophecy_name(),reward," Olayı sen tetikledin; halk kuşkulu." if player_caused else ""])

func explain(choice: String) -> void:
	if prophecy.get("status","") != "explanation" or choice not in ["admit","reinterpret"]:
		return
	prophecy["status"] = "resolved"
	var honest: bool = choice == "admit"
	for npc in game.villagers:
		if bool(npc.data.get("follower",false)):
			game.society.remember(npc,"prophecy","Yanıldığını kabul etti" if honest else "Tutmayınca kehanetin anlamını değiştirdi",2 if honest else -5,"omen-explain:%d" % prophecy["id"],false)
	game.respect = clampi(game.respect+(1 if honest else -3),0,100)
	log_event("KEHANET AÇIKLAMASI: " + ("Yanıldığını kabul ettin; güvenin bir kısmı onarıldı." if honest else "İşaretin mecaz olduğunu söyledin; müritlerin kuşkusu arttı."))

func site(place: String) -> Vector2:
	match place:
		"meeting": return Vector2(1285,1075)
		"shrine": return Vector2(1250,1032)
		_: return Vector2(850,1060)

func schedule(place: String, hour: int, offering: String, selected: Array) -> void:
	var now: float = game._absolute_minutes()
	if not PLACES.has(place) or not OFFERINGS.has(offering) or hour < 0 or hour > 23:
		return
	if runner.active() or ritual.get("status","") in ["scheduled","gathering","performing"] or now < ritual_ready:
		game._toast("Bir ritüel zaten planlı veya 24 saatlik hazırlık süresi dolmadı.")
		return
	if (place == "meeting" and not game.meeting_built) or (place == "shrine" and not game.shrine_built):
		game._toast("Bu ritüel mekânını önce inşa etmelisin.")
		return
	var ids: Array[int] = []
	for value in selected:
		var participant_id: int = int(value)
		if ids.has(participant_id) or participant_id < 0 or participant_id >= game.villagers.size():
			game._toast("Katılımcı listesi geçersiz; aynı kişiyi iki kez seçemezsin.")
			return
		var profile: Dictionary = game.villagers[participant_id].data
		if bool(profile.get("dead",false)) or not bool(profile.get("follower",false)) or int(profile.get("loyalty",0)) < 30:
			game._toast("Katılımcılar en az 30 sadakatli yaşayan müritler olmalı.")
			return
		ids.append(participant_id)
	if ids.is_empty() or ids.size() > 5:
		game._toast("Bir ile beş arasında mürit seç.")
		return
	var resource: String = {"coins":"coins","wood":"wood","mana":"mana"}[offering]
	var cost: int = {"coins":5,"wood":3,"mana":15}[offering]
	if int(game.get(resource)) < cost:
		game._toast("Adak için yeterli kaynak yok: " + OFFERINGS[offering])
		return
	var due: float = floorf(now/1440.0)*1440.0+float(hour)*60.0
	if due <= now:
		due += 1440.0
	game.set(resource,int(game.get(resource))-cost)
	ritual = {"id":next_id,"place":place,"offering":offering,"participants":ids,"due":due,"status":"scheduled","attending":[]}
	next_id += 1
	ritual_ready = now+1440.0
	log_event("RİTÜEL: %s, %d. gün %02d:00. Adak ayrıldı: %s. Başlangıçta alanda bulun!" % [PLACES[place],int(due/1440.0)+1,hour,OFFERINGS[offering]])

func chance(place: String, hour: int, offering: String, count: int, season: String, rain: float, wind: float) -> int:
	var score: int = 35+count*8
	score += 12 if place == "shrine" else (5 if place == "meeting" else 0)
	if place == "forest":
		score += 12 if season == "İlkbahar" else (-10 if season == "Kış" else 5)
	score += 8 if hour >= 20 or hour < 6 else 0
	score += {"coins":8,"wood":6,"mana":10}.get(offering,0)
	score += 8 if game.society.doctrine.has("gizem") else 0
	score -= roundi(rain*20.0+wind*15.0)
	return clampi(score,10,90)

func eligible(npc) -> bool:
	if game.life != null and game.life.operations.reserved(str(game.life_state.data.region_id)+":"+str(int(npc.data.id))): return false
	return not bool(npc.data.get("dead",false)) and bool(npc.data.get("follower",false)) and int(npc.data.get("loyalty",0)) >= 30 and int(npc.data.get("attack_target",-1)) == -1 and npc.move_mode != "down"

func reserved(npc) -> bool:
	return runner.reserved(npc) or (ritual.get("status","") in ["gathering","performing"] and ritual.get("participants",[]).has(int(npc.data["id"])) and eligible(npc))

func start_content_ritual(id: String, selection: Dictionary) -> bool:
	if ritual.get("status","") in ["scheduled","gathering","performing"] or game._absolute_minutes() < ritual_ready: return false
	if not runner.start(content_entry(id),selection): return false
	ritual_ready = game._absolute_minutes()+1440.0
	return true

func content_entry(id: String) -> Dictionary:
	return recipes[id].duplicate(true) if recipes.has(id) else catalog.get_entry(id)

func save_recipe(title: String, definition: Dictionary) -> String:
	title = title.strip_edges()
	if title.is_empty() or title.length() > 80 or definition.get("category") != "ritual" or not catalog.validate_definition(definition).is_empty(): return ""
	var id: String = "user.recipe_%d" % next_id
	next_id += 1
	var recipe: Dictionary = definition.duplicate(true)
	recipe["source_id"] = recipe.get("source_id",recipe.id)
	recipe.id = id
	recipe.name = title
	recipes[id] = recipe
	return id

func delete_recipe(id: String) -> bool:
	return recipes.erase(id)

func use_content(id: String, context: Dictionary) -> bool:
	var definition: Dictionary = content_entry(id)
	if definition.get("category") not in ["spell","offering"] or not rules.available(definition): return false
	var now: float = game._absolute_minutes()
	if now < float(cooldowns.get(id,0.0)): return false
	var actual: Dictionary = {"place":"","participants":[]}
	var selected_place = context.get("place","")
	if selected_place in PLACES and game.player.position.distance_to(site(selected_place)) <= 160.0 and not game.inside_home:
		if selected_place == "forest" or (selected_place == "meeting" and game.meeting_built) or (selected_place == "shrine" and game.shrine_built): actual.place = selected_place
	var selected = context.get("participants",[])
	if not selected is Array: return false
	for value in selected:
		if not catalog.integer(value,0,game.villagers.size()-1) or actual.participants.has(int(value)): return false
		var npc = game.villagers[int(value)]
		if eligible(npc) and npc.visible and not bool(npc.data.get("inside",false)) and npc.position.distance_to(game.player.position) <= 160.0: actual.participants.append(int(value))
	if not rules.validate_conditions(definition.get("conditions",[]),actual).ok: return false
	if not rules.pay(definition.get("costs",[])): return false
	cooldowns[id] = now+float(definition.get("cooldown",60))
	rules.apply_effects(definition.get("effects",[]),{"id":"use:%s:%s" % [id,now]})
	log_event("İÇERİK: "+definition.name)
	return true

func advance(now: float) -> void:
	runner.advance(now)
	if prophecy.get("status","") == "pending":
		var deadline: float = float(prophecy["deadline"])
		var definition: Dictionary = prophecy_definition()
		var event_kind: String = str(definition.get("event",""))
		if event_kind in ["rain","snow"] and float(game.climate.get("rain" if event_kind == "rain" else "snowfall")) >= 0.25:
			record_event(event_kind,{},now)
		elif event_kind == "wealth" and game.coins-int(prophecy.get("baseline",game.coins)) >= int(definition.get("target",1)):
			record_event(event_kind,{},now,true)
		if prophecy.get("status") == "pending" and now >= deadline:
			prophecy["status"] = "explanation"
			prophecy_ready = now+1440.0
			game.fame = maxi(0,game.fame-3)
			rules.apply_effects(definition.get("failure_effects",[]),{"id":"prophecy-fail:%d" % prophecy.id})
			for npc in game.villagers:
				if bool(npc.data.get("follower",false)):
					game.society.remember(npc,"prophecy","Kehaneti gerçekleşmedi; açıklama bekliyorum",-5,"omen-fail:%d" % prophecy["id"],false)
			log_event("KEHANET BOŞA ÇIKTI: Müritler açıklama bekliyor. J → Kehanet / Ritüel.")
	var state: String = str(ritual.get("status",""))
	if state not in ["scheduled","gathering","performing"]:
		return
	var due: float = float(ritual["due"])
	var location: Vector2 = site(str(ritual["place"]))
	if state == "scheduled" and now >= due-60.0:
		ritual["status"] = "gathering"
		for participant_id in ritual["participants"]:
			var npc = game.villagers[int(participant_id)]
			if eligible(npc):
				if game.visitor == npc:
					game.visitor = null
				npc.go_to(location+Vector2(int(participant_id)*10-20,30),"ritual")
		log_event("RİTÜEL: Seçilen müritler alana yürüyor.")
	if ritual["status"] == "gathering" and now >= due:
		var attending: Array[int] = []
		for participant_id in ritual["participants"]:
			var npc = game.villagers[int(participant_id)]
			if eligible(npc) and npc.visible and npc.position.distance_to(location) < 160.0:
				attending.append(int(participant_id))
		ritual["attending"] = attending
		if attending.is_empty() or game.player.position.distance_to(location) > 160.0 or game.conflict.active() or game.inside_home:
			finish(false,"Lider veya katılımcılar zamanında gelmedi ya da çatışma çıktı.")
			return
		game._abort_sermon()
		ritual["status"] = "performing"
		ritual["chance"] = chance(ritual["place"],int(due/60.0)%24,ritual["offering"],attending.size(),game._season(),game.climate.rain,game.climate.wind)
		ritual["end"] = now+20.0
		game.v07_fx.call("emit_spell",location,24)
		log_event("RİTÜEL BAŞLADI: 20 oyun dakikası alanda kal. Başarı olasılığı %%%d." % ritual["chance"])
	if ritual["status"] == "performing":
		if game.player.position.distance_to(location) > 160.0 or game.conflict.active() or game.inside_home:
			finish(false,"Tören alanı terk edildi veya kavga töreni bozdu.")
			return
		for participant_id in ritual["attending"]:
			var npc = game.villagers[int(participant_id)]
			if not eligible(npc) or npc.position.distance_to(location) > 160.0:
				finish(false,"Bir katılımcı töreni yarıda bıraktı.")
				return
		if now >= float(ritual["end"]):
			var roll: int = posmod(int(ritual["id"])*37+int(due/60.0)*13,100)
			finish(roll < int(ritual["chance"]),"Mevsim, saat, adak, katılımcılar ve hava sonucu belirledi.")

func finish(success: bool, reason: String) -> void:
	ritual["status"] = "succeeded" if success else "failed"
	ritual["result"] = reason
	game.respect = clampi(game.respect+(4 if success else -2),0,100)
	for participant_id in ritual.get("participants",[]):
		var npc = game.villagers[int(participant_id)]
		game.society.remember(npc,"ritual","Ritüelimiz karşılık buldu" if success else "Tören boşa çıktı: "+reason,4 if success else -3,"ritual:%d" % ritual["id"],false)
		if npc.move_mode == "ritual":
			npc.go_to(npc.position,"routine")
	log_event(("RİTÜEL BAŞARILI: " if success else "RİTÜEL BAŞARISIZ: ")+reason)
	game._update_routines()
	game._update_ritual_marker()

func next_checkpoint(now: float, end: float) -> float:
	var checkpoints: Array = []
	if prophecy.get("status","") == "pending":
		checkpoints.append(float(prophecy["deadline"]))
	if ritual.get("status","") in ["scheduled","gathering"]:
		checkpoints.append(float(ritual["due"])-60.0)
		checkpoints.append(float(ritual["due"]))
	if ritual.get("status","") == "performing":
		checkpoints.append(float(ritual["end"]))
	var result: float = runner.checkpoint(now,end)
	for checkpoint in checkpoints:
		if float(checkpoint) > now+0.0001:
			result = minf(result,float(checkpoint))
	return result

func snapshot() -> Dictionary:
	return {"prophecy":prophecy.duplicate(true),"ritual":ritual.duplicate(true),"journal":journal.duplicate(),"next_id":next_id,"prophecy_ready":prophecy_ready,"ritual_ready":ritual_ready,"content":CONTENT_SAVE.encode({"inventory":rules.inventory,"unlocked":rules.unlocked,"vision":rules.vision,"recipes":recipes,"cooldowns":cooldowns,"runner":runner.state})}

func restore(data: Dictionary) -> void:
	for npc in game.villagers:
		if npc.move_mode == "ritual": npc.go_to(npc.position,"routine")
	var restored: Dictionary = CONTENT_SAVE.decode(data.get("content",{}) if data.get("content",{}) is Dictionary else {},catalog)
	rules.inventory = restored.inventory
	rules.unlocked = restored.unlocked
	rules.vision = restored.vision
	recipes = restored.recipes
	cooldowns = restored.cooldowns
	runner.state = restored.runner
	for field in ["participants","sacrifices"]:
		for value in runner.state.get(field,[]):
			if int(value) >= game.villagers.size():
				runner.state = {}
				restored.errors.append("Ayindeki kişi artık bulunamıyor; ayin iptal edildi.")
				break
	prophecy = data.get("prophecy",{}).duplicate(true) if data.get("prophecy",{}) is Dictionary else {}
	ritual = data.get("ritual",{}).duplicate(true) if data.get("ritual",{}) is Dictionary else {}
	if not prophecy.is_empty():
		var definition: Dictionary = prophecy_definition()
		if not catalog.integer(prophecy.get("id"),1) or not CONTENT_SAVE.number(prophecy.get("deadline")) or prophecy.get("status") not in ["pending","fulfilled","explanation","resolved"] or definition.get("category") != "prophecy" or not catalog.validate_definition(definition).is_empty() or not CONTENT_SAVE.number(prophecy.get("start",0)) or not catalog.integer(prophecy.get("baseline",0)):
			prophecy = {}
	if not ritual.is_empty():
		if not catalog.integer(ritual.get("id"),1) or not CONTENT_SAVE.number(ritual.get("due")) or ritual.get("place") not in PLACES or ritual.get("offering") not in OFFERINGS or ritual.get("status") not in ["scheduled","gathering","performing","succeeded","failed"]:
			ritual = {}
		elif ritual.status == "performing" and (not CONTENT_SAVE.number(ritual.get("end")) or not catalog.integer(ritual.get("chance"),10,90)):
			ritual = {}
	if not ritual.is_empty():
		for field in ["participants","attending"]:
			var normalized: Array[int] = []
			if not ritual.get(field,[]) is Array:
				ritual = {}
				break
			for participant_id in ritual.get(field,[]):
				if not catalog.integer(participant_id,0,game.villagers.size()-1) or normalized.has(int(participant_id)):
					ritual = {}
					break
				normalized.append(int(participant_id))
			if ritual.is_empty(): break
			ritual[field] = normalized
	journal.clear()
	if data.get("journal",[]) is Array:
		for value in data.get("journal",[]):
			if value is String: journal.append(value.left(2000))
		while journal.size() > 30: journal.pop_front()
	next_id = int(data.get("next_id",1)) if catalog.integer(data.get("next_id",1),1) else 1
	for entry in [prophecy,ritual,runner.state]: next_id = maxi(next_id,int(entry.get("id",0))+1)
	for id in recipes:
		if id.begins_with("user.recipe_" ): next_id = maxi(next_id,int(id.trim_prefix("user.recipe_"))+1)
	prophecy_ready = float(data.get("prophecy_ready",0.0)) if CONTENT_SAVE.number(data.get("prophecy_ready",0.0)) else 0.0
	ritual_ready = float(data.get("ritual_ready",0.0)) if CONTENT_SAVE.number(data.get("ritual_ready",0.0)) else 0.0
	for message in restored.errors: log_event("KAYIT: "+message)
	if runner.state.get("status","") in ["gathering","performing"]:
		if runner.valid_ids(runner.ids()): runner.gather()
		else: runner.cancel("Kayıttaki ayin katılımcıları artık uygun değil.")
	for participant_id in ritual.get("participants",[]):
		if int(participant_id) < 0 or int(participant_id) >= game.villagers.size():
			ritual.clear()
			break
	if ritual.get("status","") in ["gathering","performing"]:
		for participant_id in ritual["participants"]:
			var npc = game.villagers[int(participant_id)]
			if eligible(npc):
				npc.go_to(site(ritual["place"])+Vector2(int(participant_id)*10-20,30),"ritual")
