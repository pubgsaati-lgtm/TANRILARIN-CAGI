extends "res://scripts/life/LifeService.gd"
var definitions: Dictionary = {}
var error := ""

func setup(system) -> void:
	super.setup(system)
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string("res://content/living/research.json"))!=OK or not parser.data is Dictionary:
		error = "Araştırma kataloğu okunamadı."
		return
	var source: Dictionary = parser.data
	if source.get("schema_version")!=1 or not source.get("families") is Dictionary or not source.get("forms") is Dictionary: return
	for family in source.families:
		var effect: Dictionary = source.families[family]
		if effect.get("branch") not in ["ilahi","kara"] or not effect.get("name") is String or not catalog.integer(effect.get("amount"),-100,100): error = "Büyü ailesi geçersiz."; return
		if effect.get("field","") not in ["","hp","fear","doubt","loyalty","anger","hostility","life_hunger"] or effect.get("status","") not in ["","illness","wound","nightmare"]: error = "Etki desteklenmiyor."; return
		for form in source.forms:
			var shape: Dictionary = source.forms[form]
			if shape.get("targets") not in ["single","family","circle","followers","hostile"] or not shape.get("name") is String: return
			for field in ["radius","limit","minutes","mana","wax","required"]:
				if not catalog.integer(shape.get(field),0,10000): error = "Büyü biçimi geçersiz."; return
			var identifier: String = str(family)+"."+str(form)
			var entry: Dictionary = effect.duplicate(true)
			entry.merge(shape,true)
			entry.name = effect.name+" · "+shape.name
			entry.prerequisite = str(family)+".touch" if form!="touch" else ""
			definitions[identifier] = entry

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("arcane"): root.arcane = {"hints":[],"learned":[],"progress":{},"sources":[],"experiment_day":-1}
	return root.arcane

func hint(source: String, branch: String) -> bool:
	if source in data().sources: return false
	data().sources.append(source)
	for identifier in definitions:
		var entry: Dictionary = definitions[identifier]
		if entry.branch!=branch or identifier in data().hints: continue
		if not entry.prerequisite.is_empty() and entry.prerequisite not in data().learned: continue
		data().hints.append(identifier)
		game._toast("Yeni araştırma ipucu: "+str(entry.name))
		return true
	return false

func discover_from_book(book_id: int) -> void:
	var index: int = game._v07_book_index(book_id)
	if index<0: return
	var text: String = life.calls.fold(" ".join(game.books[index].pages))
	if "şifa" in text or "ilahi" in text: hint("book:"+str(book_id),"ilahi")
	elif "kara" in text or "kabus" in text: hint("book:"+str(book_id),"kara")

func workspace() -> bool:
	if not game.inside_home or not life.library.safe(): return false
	for item in game.v07_home.furniture:
		var altar: bool = item.get("behavior","")=="altar" or (int(item.type)==3 and state.data.properties.get(life.home_id,{}).has("secret_parent"))
		if altar and game.v07_home.actor_position.distance_to(Vector2(item.x,item.y))<=110: return true
	return false

func experiment() -> Dictionary:
	if not workspace() or life.library.copies_at("bag").is_empty(): return result(false,"Ayin masasına yaklaş; çantanda fiziksel kitap olsun.")
	if int(data().experiment_day)>=game.day or life.economy.count("core.wax")<1: return result(false,"Deney için 1 mum ve yeni bir gün gerekiyor.")
	data().experiment_day = game.day
	game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-1)
	if life.library.spend(60)<60 or not life.library.safe(): return result(false,"Deney tehlike nedeniyle kesildi.")
	var branch := "kara" if life.powers.value("cinni")>life.powers.value("ilahi") else "ilahi"
	var learned_hint := hint("experiment:"+str(game.day),branch)
	return result(true,"Deney bir ipucu verdi." if learned_hint else "Bu dalda yeni ipucu yok; mevcut çalışmaları tamamla.")

func teacher(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not known(person) or not nearby(person) or busy() or int(person.data.get("trust",0))<60: return result(false,"Öğretici seni tanımalı ve en az 60 güven duymalı.")
	if int(person.data.get("education",{}).get("magic",0))<20 and int(person.data.get("education",{}).get("faith",0))<20: return result(false,"Bu kişi büyü veya inanç öğreticisi değil.")
	var branch := "kara" if int(person.data.get("education",{}).get("magic",0))>int(person.data.get("education",{}).get("faith",0)) else "ilahi"
	return result(hint("teacher:"+str(person.data.uid)+":"+str(game.day),branch),"Öğreticinin günlük bilgisini dinledin.")

func study(identifier: String, minutes: int) -> Dictionary:
	if not definitions.has(identifier) or identifier not in data().hints or identifier in data().learned: return result(false,"Araştırılabilir bir ipucu seç.")
	var entry: Dictionary = definitions[identifier]
	if not workspace() or life.library.copies_at("bag").is_empty() or minutes<5 or minutes>300: return result(false,"Kitap, ayin masası ve 5–300 dakika gerekli.")
	if not entry.prerequisite.is_empty() and entry.prerequisite not in data().learned: return result(false,"Önce dokunuş biçimini öğren.")
	var knowledge := int(life.lessons.data().knowledge.get("faith" if entry.branch=="ilahi" else "magic",0))
	if knowledge<int(entry.required): return result(false,"Bu biçim için %d kuramsal bilgi gerekiyor." % int(entry.required))
	if life.economy.count("core.wax")<2: return result(false,"Çalışma için 2 mum gerekiyor.")
	game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-2)
	var elapsed: int = life.library.spend(mini(minutes,int(entry.minutes)-int(data().progress.get(identifier,0))))
	data().progress[identifier] = mini(int(entry.minutes),int(data().progress.get(identifier,0))+elapsed)
	if data().progress[identifier]>=int(entry.minutes) and life.library.safe():
		data().learned.append(identifier)
		game._toast("Büyü öğrenildi: %s · %d mana + %d mum; tanıdığın hedefe yaklaş." % [entry.name,entry.mana,entry.wax],6)
		return result(true,"Büyü öğrenildi: "+str(entry.name))
	return result(elapsed>0,"Araştırma %d / %d dakika. Kazanılan ilerleme korundu." % [data().progress[identifier],entry.minutes])

func cast(identifier: String, target_id: int) -> Dictionary:
	if identifier not in data().learned or not definitions.has(identifier) or busy(): return result(false,"Önce bu büyüyü öğren.")
	var target = npc(target_id)
	if not known(target) or not nearby(target): return result(false,"Tanıdığın hedefe yaklaş.")
	var entry: Dictionary = definitions[identifier]
	var key := "arcane:"+identifier
	if float(life.powers.data().cooldowns.get(key,0))>state.now(): return result(false,"Bu büyü henüz dinlenmedi.")
	var targets: Array = []
	for person in game.villagers:
		if person.data.get("dead",false) or not known(person): continue
		if game.inside_home:
			if not nearby(person): continue
		elif not person.visible or person.position.distance_to(game.player.position)>float(entry.radius): continue
		match entry.targets:
			"single":
				if person!=target: continue
			"family":
				if person.data.get("household_id","")!=target.data.get("household_id",""): continue
			"followers":
				if not person.data.get("follower",false): continue
			"hostile":
				if int(person.data.get("trust",50))>=30 and int(person.data.get("hostility",0))<40: continue
		targets.append(person)
		if targets.size()>=int(entry.limit): break
	if targets.is_empty(): return result(false,"Bu biçim için uygun hedef yok.")
	if game.mana<int(entry.mana) or life.economy.count("core.wax")<int(entry.wax): return result(false,"Mana veya mum yetersiz.")
	game.mana -= int(entry.mana)
	game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-int(entry.wax))
	life.powers.data().cooldowns[key] = state.now()+240
	for person in targets:
		if entry.has("field"):
			var field: String = entry.field
			person.data[field] = clampi(int(person.data.get(field,0))+int(entry.amount),1 if field=="hp" else 0,100)
		else:
			var status: String = entry.status
			var severity := clampi(int(person.data.get("life_statuses",{}).get(status,{}).get("severity",0))+int(entry.amount),0,100)
			if severity==0: person.data.get("life_statuses",{}).erase(status)
			else: life.requests.add_status(person.data,status,severity,360)
		life.community.remember(person.data,key+":"+str(state.now()),str(entry.name)+" büyüsüne tanık oldum.",-5 if entry.branch=="kara" else 2)
		person.say(str(entry.name),3)
	life.powers.reward("nightmare" if entry.branch=="kara" else "heal",str(target.data.uid))
	if entry.branch=="kara": game.suspicion = mini(100,game.suspicion+targets.size())
	return result(true,"%s · %d hedef etkilendi." % [entry.name,targets.size()])
