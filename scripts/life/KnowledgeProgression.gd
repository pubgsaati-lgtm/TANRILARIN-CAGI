extends "res://scripts/life/LifeService.gd"

const BOOKS := {
	91001:{"title":"Babamın Şifa Notları","pages":["Babam köyün hocasıydı. Ardında bu evle birkaç kitap bıraktı. Şifa bir hevesle değil, sabırla öğrenilir.","Önce hastanın derdini öğren. Sıradan bakım ve dua, doğaüstü şifadan ayrıdır.","Şifa uygulaması: tanıdığın hastaya yaklaş. Bir şifalı ot ve 10 mana gerekir; sağlıklı kişiye uygulanmaz.","Nefesi ve odağı birleştir. Bu son alıştırmayı tamamlayınca temel şifa uygulamasını deneyebilirsin."]},
	91002:{"title":"Otlar ve Merhemler","pages":["Şifalı otları ormandan topla ya da aktardan al. Temiz su kullan; çalışmak için evde masaya yaklaş.","Ot çayı: 2 şifalı ot ve 1 su; masada 20 dakika. Hastalığın şiddetini 25 azaltır. Doğaüstü güç gerektirmez.","Yara lapası: 3 şifalı ot ve 1 su; masada 30 dakika. Yaranın şiddetini 30 azaltır. Her uygulama bir hazırlanmış ilaç tüketir."]},
	91003:{"title":"Babamın Köy Defteri","pages":["Bu köyde önce isimleri öğren, sonra dertleri dinle. İnsanları tanımadan onlar adına karar verme.","Hocalık bir unvandan önce emektir. Kitaplıkta ilim çalış; dua ve vaaz için büyü öğrenmen gerekmez.","Şifacı Zehra inanç ilimlerini bilir; avcı Suna yolculuklarında gizli ilimleri öğrenmiştir. Güvenlerini kazan. İleri uygulamalar için önce temel şifayı, ardından kuramsal bilgi, öğretici rehberliği ve masa başında çalışmayı tamamla."]}
}
const STUDIES := {
	"spell.rain":{"name":"Yağmur Çağrısı","subject":"faith","required":15,"minutes":120},
	"spell.nightmare":{"name":"Kâbus","subject":"magic","required":15,"minutes":120},
	"spell.fire":{"name":"Ateş","subject":"magic","required":30,"minutes":180},
	"legacy.0":{"name":"Rüyaya Gir","subject":"magic","required":15,"minutes":120},
	"legacy.1":{"name":"Cin Musallatı","subject":"magic","required":30,"minutes":180},
	"legacy.2":{"name":"Kehanet Göster","subject":"faith","required":20,"minutes":120},
	"legacy.3":{"name":"Karanlık Ritüel","subject":"magic","required":40,"minutes":240},
	"miracle":{"name":"Mucizevi Şifa","subject":"faith","required":50,"minutes":240},
	"core.spark":{"name":"Kıvılcım Görüsü","subject":"faith","required":10,"minutes":60},
	"core.circle":{"name":"Bereket Çemberi","subject":"faith","required":15,"minutes":120},
	"core.veil":{"name":"İki Gölgenin Ayini","subject":"magic","required":40,"minutes":240},
	"core.secret":{"name":"Perdenin Ardı","subject":"magic","required":40,"minutes":180}
}

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("knowledge"):
		# Old saves already exposed these abilities. Preserve that access once;
		# only the explicit new-game initializer starts without knowledge.
		var learned: Array = ["spell.heal"]
		learned.append_array(STUDIES.keys())
		root.knowledge = {"version":1,"origin":"legacy","learned":learned,"read":{},"progress":{},"teachers":{},"seeded":false}
	return root.knowledge

func initialize_new_game() -> void:
	life.powers.data().knowledge = {"version":1,"origin":"inherited","learned":[],"read":{},"progress":{},"teachers":{},"seeded":false}
	life.powers.data().arcane = {"hints":[],"learned":[],"progress":{},"sources":[],"experiment_day":-1}
	if life.get("alchemy")!=null: life.powers.data().alchemy = {"version":1,"recipes":[]}
	for specification in [[5,"faith",40],[7,"magic",30]]:
		var person = npc(int(specification[0]))
		if person==null: continue
		if not person.data.has("education"): person.data.education = {}
		person.data.education[specification[1]] = maxi(int(person.data.education.get(specification[1],0)),int(specification[2]))

func seed_inherited_books(room_id: String, shelf: String) -> void:
	if data().seeded or shelf.is_empty() or not state.data.properties.has(room_id): return
	for book_id in BOOKS:
		var definition: Dictionary = BOOKS[book_id]
		if game._v07_book_index(book_id)<0: game.books.append({"id":book_id,"title":definition.title,"pages":definition.pages.duplicate(),"copies":0})
		life.library.data().serial += 1
		var identifier := "copy_"+str(life.library.data().serial)
		life.library.data().copies[identifier] = {"book":book_id,"title":definition.title,"pages":definition.pages.duplicate(),"room":room_id,"shelf":shelf,"origin_room":"","origin_shelf":"","borrowed":false,"stolen":false}
	data().seeded = true

func learned_spells() -> Array:
	var learned: Array = data().learned.duplicate()
	for identifier in life.arcane.data().learned:
		if identifier not in learned: learned.append(identifier)
	return learned

func knows(identifier: String) -> bool:
	if identifier.begins_with("order."): return life.career.capability("leader").ok
	var source: String = str(game.omens.recipes.get(identifier,{}).get("source_id",identifier))
	return source in data().learned or source in life.arcane.data().learned

func can_cast(identifier: String) -> Dictionary:
	if identifier.begins_with("order."): return life.career.capability("leader")
	return result(knows(identifier),"Bu uygulamayı henüz öğrenmedin. Babandan kalan kitapları oku; ileri bilgiler için öğreticiyle çalış.")

func read_page(book_id: int, page: int) -> void:
	if not BOOKS.has(book_id): return
	var key := str(book_id)
	if not data().read.has(key): data().read[key] = []
	if page in data().read[key]: return
	data().read[key].append(page)
	if data().read[key].size()<BOOKS[book_id].pages.size(): return
	if book_id==91001: unlock("spell.heal","Şifa öğrenildi · 10 mana + 1 şifalı ot. Tanıdığın hasta veya yaralı kişiye yaklaş.")
	if book_id==91002 and life.get("alchemy")!=null:
		life.alchemy.learn_basics()
		game._toast("Ot çayı ve yara lapası öğrenildi. Ot, su ve evde çalışma masası gerekiyor.",6)

func unlock(identifier: String, message: String) -> void:
	if identifier in data().learned: return
	data().learned.append(identifier)
	game._event(message)
	game._toast(message,6)

func teacher(identifier: int, subject: String) -> Dictionary:
	var person = npc(identifier)
	if subject not in ["faith","magic"] or not known(person) or not nearby(person) or busy(): return result(false,"Tanıdığın öğreticiyle yüz yüze görüş.")
	if int(person.data.get("trust",0))<60 or int(person.data.get("education",{}).get(subject,0))<20: return result(false,"Öğreticinin 20 konu bilgisi ve sana 60 güveni gerekiyor.")
	if life.library.spend(30)<30: return result(false,"Öğreticiyle çalışma kesildi.")
	data().teachers[subject] = str(person.data.uid)
	return result(true,"Öğreticinin rehberliği kaydedildi. Artık uygun ileri uygulamaları araştırabilirsin.")

func study(identifier: String, minutes: int) -> Dictionary:
	if not STUDIES.has(identifier) or knows(identifier): return result(false,"Henüz öğrenilmemiş bir çalışma seç.")
	var entry: Dictionary = STUDIES[identifier]
	if not knows("spell.heal") or not data().teachers.has(entry.subject): return result(false,"Önce temel şifa notlarını tamamla ve bu dalda bir öğreticiden rehberlik al.")
	if int(life.lessons.data().knowledge.get(entry.subject,0))<int(entry.required): return result(false,"Bu çalışma için %d kuramsal bilgi gerekiyor." % int(entry.required))
	if not life.alchemy.workspace() or life.library.copies_at("bag").is_empty() or minutes<5 or minutes>300: return result(false,"Çantanda kitapla güvenli evindeki çalışma masasına yaklaş; 5–300 dakika seç.")
	if life.economy.count("core.wax")<1: return result(false,"Çalışma için 1 mum gerekiyor.")
	game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-1)
	var elapsed: int = life.library.spend(mini(minutes,int(entry.minutes)-int(data().progress.get(identifier,0))))
	data().progress[identifier] = int(data().progress.get(identifier,0))+elapsed
	if data().progress[identifier]>=int(entry.minutes) and life.library.safe():
		unlock(identifier,str(entry.name)+" öğrenildi. Büyüler menüsünde malzeme ve hedef koşullarını incele.")
	return result(elapsed>0,"Çalışma: %d / %d dakika." % [data().progress[identifier],entry.minutes])

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1 or value.get("origin") not in ["inherited","legacy"] or not value.get("seeded") is bool: return false
	if not value.get("learned") is Array or not value.get("read") is Dictionary or not value.get("progress") is Dictionary or not value.get("teachers") is Dictionary: return false
	for identifier in value.learned:
		if not identifier is String: return false
	for pages in value.read.values():
		if not pages is Array: return false
		for page in pages:
			if not preload("res://scripts/life/LivingSchema.gd").integer(page,0,100): return false
	for minutes in value.progress.values():
		if not preload("res://scripts/life/LivingSchema.gd").integer(minutes,0,10000): return false
	for uid in value.teachers.values():
		if not uid is String: return false
	return true
