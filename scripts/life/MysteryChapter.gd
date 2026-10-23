extends "res://scripts/life/LifeService.gd"

const DEFAULTS := {"dream_min_minutes":60,"preparation_minutes":20,"ritual_wax":2,"night_start":20,"night_end":5,"knowledge_reward":3}
var config: Dictionary = DEFAULTS.duplicate()
const CONTENT = preload("res://scripts/life/MysteryCatalog.gd")
var content: Dictionary = {}
var panel

func setup(system) -> void:
	super.setup(system)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/mystery.json"))
	if valid_config(parsed): config = parsed
	var chapter = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/mystery_chapter.json"))
	if CONTENT.valid(chapter): content = chapter

static func valid_config(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=DEFAULTS.size(): return false
	for key in DEFAULTS:
		if not value.has(key) or not (value[key] is int or value[key] is float) or not is_finite(float(value[key])) or float(value[key])!=floorf(float(value[key])): return false
		if value[key]<0 or value[key]>1440: return false
	return value.dream_min_minutes>=1 and value.preparation_minutes>=1 and value.ritual_wax>=1 and value.ritual_wax<=20 and value.night_start<=23 and value.night_end<=23 and value.knowledge_reward<=20

func data() -> Dictionary:
	var root: Dictionary = life.exploration.data()
	if not root.has("mystery"):
		root.mystery = {"mode":"","x":400.0,"y":430.0,"dream_day":-1,"dream_choice":"","tablet":false,"prepared":false,"outcome":"","fear":0}
	return root.mystery

func after_sleep(elapsed: float) -> void:
	if content.is_empty(): return
	if game.game_over or elapsed<float(config.dream_min_minutes) or int(data().dream_day)>=game.day or data().mode!="": return
	data().dream_day = game.day
	data().dream_choice = ""
	expanded().dream_id = CONTENT.DREAMS[int(expanded().dream_count)%CONTENT.DREAMS.size()]
	expanded().dream_count += 1
	_enter("dream")
	if panel!=null: panel.open_chapter()

func _enter(mode: String) -> void:
	data().mode = mode
	data().x = 400.0
	data().y = 430.0

func enter_tomb() -> Dictionary:
	if busy() or data().mode!="": return result(false,"Önce mevcut işini bitir.")
	if not life.exploration.near("cave") or "cave" not in life.exploration.data().resolved: return result(false,"Güney kapısından yola çık → Çamlıkta haritayı bul → Fısıltı Mağarasına gir → kuzey mührünü çöz. Mührün yanında Gizemler düğmesine bas.")
	_enter("tomb")
	return result(true,"Mührün arkasındaki geçit eski tapınağa açıldı. Kuzeyde kitabe, doğuda ayin taşı; güneyde dönüş kapısı.")

func step(direction: Vector2, delta: float) -> void:
	if data().mode=="" or game.game_over: return
	var at := Vector2(data().x,data().y)+direction.limit_length()*180*clampf(delta,0,0.1)
	at = at.clamp(Vector2(45,65),Vector2(755,460))
	# Two broken columns leave a central walkable aisle.
	for column in obstacles():
		if column.grow(14).has_point(at): return
	data().x = at.x
	data().y = at.y

func near(at: Vector2) -> bool:
	return Vector2(data().x,data().y).distance_to(at)<85

func leave() -> Dictionary:
	if data().mode=="": return result(true,"Köye döndün.")
	if data().mode in ["tomb","region"] and not near(Vector2(400,430)): return result(false,"Güneydeki dönüş kapısına yürü.")
	data().mode = ""
	return result(true,"Uyandın; rüyada buldukların yalnızca bir iz." if game.inside_home else "Geçitten mağara mührüne döndün.")

func act(action: String) -> Dictionary:
	if game.game_over: return result(false,"Yolculuk sona erdi.")
	if data().mode=="dream": return choose_dream(action)
	if data().mode=="region": return region_action(action)
	if data().mode!="tomb": return result(false,"Önce gizli geçide gir.")
	if action=="tablet":
		if not near(Vector2(400,100)): return result(false,"Kuzeydeki kitabeye yaklaş.")
		data().tablet = true
		life.arcane.hint("mystery:tablet","ilahi")
		return result(true,"Eski metin: ‘Üç halka: hatırla, hazırla, dinle. %02d–%02d saatleri, %d mum ve açık kitap. Acele eden kendi sesini duyar.’ Batı duvarında ince bir hava deliği var." % [int(config.night_start),int(config.night_end),int(config.ritual_wax)])
	if not near(Vector2(700,150)): return result(false,"Doğudaki ayin taşına yaklaş.")
	if action=="prepare":
		if not data().tablet or life.library.copies_at("bag").is_empty(): return result(false,"Kitabeyi oku ve çantana fiziksel bir kitap koy. Kitabı kütüphaneden alabilirsin.")
		if data().prepared: return result(false,"Sembolleri zaten karşılaştırdın.")
		game._advance_time(float(config.preparation_minutes))
		if game.game_over: return result(false,"Hazırlık yarıda kaldı.")
		data().prepared = true
		return result(true,"Kitabındaki halkalarla kitabeyi karşılaştırdın. Duyduğun fısıltının bir bölümü hava deliğinden geliyor. Gece ayin taşında dinle.")
	if action not in ["ritual","expose"]: return result(false,"Geçerli bir eylem seç.")
	if data().outcome!="": return result(false,"Bu tapınağın sonucu kaydedildi; tekrar ödül yok: "+str(data().outcome))
	if action=="expose":
		if not data().tablet: return result(false,"Önce kitabenin çevresini incele.")
		data().outcome = "trick"
		data().fear = maxi(0,int(data().fear)-15)
		return result(true,"Hava deliğinde kamış ve eski bir ip buldun. Fısıltı bir düzenekmiş; köydeki her söylenti gerçek değil. Diğer ışığın kaynağı belirsiz kaldı.")
	if life.economy.count("core.wax")<int(config.ritual_wax): return result(false,"Ayin için %d mum gerekiyor." % int(config.ritual_wax))
	game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-int(config.ritual_wax))
	var hour: int = int(fposmod(state.now(),1440)/60)
	var night: bool = (hour>=int(config.night_start) or hour<int(config.night_end)) if int(config.night_start)>=int(config.night_end) else (hour>=int(config.night_start) and hour<int(config.night_end))
	if data().prepared and data().tablet and night and not life.library.copies_at("bag").is_empty():
		data().outcome = "presence"
		var knowledge: Dictionary = life.lessons.data().knowledge
		knowledge.faith = mini(100,int(knowledge.get("faith",0))+int(config.knowledge_reward))
		life.arcane.hint("mystery:presence","ilahi")
		return result(true,"Kamış sustuğu halde ışık halkası elini izledi. Açıklayamadığın bir varlıkla karşılaştın. İnanç bilgisi +%d; araştırma izi kaydedildi." % int(config.knowledge_reward))
	data().outcome = "rumor"
	data().fear = mini(100,int(data().fear)+20)
	life.requests.add_status(life.exploration.data().player,"nightmare",40,360)
	return result(true,"Hazırlık, kitap veya gece koşulu eksikti. Yankıyı bir ses sandın; mumlar tükendi. Altı saat kâbus. Söylenti doğrulanmadı.")


func expanded() -> Dictionary:
	if not data().has("expanded"):
		data().expanded = {"dream_count":0,"dream_id":"rings","dreams":{},"region":"sanctum","room":0,"evidence":[],"encounters":{},"preparation":{},"rituals":{},"selected":""}
	return data().expanded

func entry(kind: String, id: String) -> Dictionary:
	for row in content.get(kind,[]):
		if row.id==id: return row
	return {}

func dream() -> Dictionary:
	return entry("dreams",str(expanded().dream_id))

func choose_dream(choice: String) -> Dictionary:
	if data().mode!="dream" or game.game_over: return result(false,"Rüya içinde değilsin.")
	if choice not in ["listen","follow","question"] or not near(Vector2(400,100)): return result(false,"Kuzeydeki rüya izine yürü; orada seçimini yap.")
	if data().dream_choice!="": return result(false,"Bu rüyada seçimini yaptın. Uyanabilirsin.")
	var story := dream()
	if story.is_empty(): return result(false,"Rüya içeriği yüklenemedi.")
	data().dream_choice = choice
	var text: String = story.calm if choice=="listen" else (story.shadow if choice=="follow" else story.reason)
	if expanded().dreams.has(story.id): return result(true,text+" Bu rüyanın izi zaten defterinde; yeniden ödül yok.")
	expanded().dreams[story.id] = choice
	if choice=="follow":
		data().fear = mini(100,int(data().fear)+15)
		life.requests.add_status(life.exploration.data().player,"nightmare",30,240)
		life.arcane.hint("mystery:dream:"+story.id,"kara")
	elif choice=="listen":
		data().fear = maxi(0,int(data().fear)-10)
		life.arcane.hint("mystery:dream:"+story.id,story.branch)
		_gain("faith",int(story.reward))
	else:
		data().fear = maxi(0,int(data().fear)-15)
		_gain("magic",int(story.reward))
	return result(true,text+" Kalıcı rüya kaydı işlendi.")

func _gain(subject: String, amount: int) -> void:
	var knowledge: Dictionary = life.lessons.data().knowledge
	knowledge[subject] = mini(100,int(knowledge.get(subject,0))+amount)

func obstacles() -> Array:
	if data().mode!="region": return [Rect2(160,210,90,90),Rect2(550,210,90,90)]
	var boxes: Array = []
	for box in room().get("obstacles",[]): boxes.append(Rect2(box[0],box[1],box[2],box[3]))
	return boxes

func room() -> Dictionary:
	var region := entry("regions",str(expanded().region))
	return region.rooms[int(expanded().room)] if not region.is_empty() else {}

func enter_region(id: String) -> Dictionary:
	var region := entry("regions",id)
	if region.is_empty() or busy() or data().mode!="": return result(false,"Önce mevcut işini bitir; geçerli bir bölge seç.")
	if not life.exploration.near(region.site): return result(false,region.name+" için önce "+str(life.exploration.NAMES.get(region.site,region.site))+" noktasına yürü.")
	if region.clue!="" and region.clue not in life.exploration.data().clues: return result(false,"Bu yolun haritası eksik. Çamlık / Taşlı sırt / mağara mührünü araştır.")
	expanded().region = id
	expanded().room = 0
	expanded().selected = ""
	_enter("region")
	return result(true,str(region.name)+" · "+str(room().name)+". Kuzeyde yazıt, batıda karşılaşma. Yazıtı okuyunca sonraki oda açılır.")

func evidence_key() -> String:
	return str(expanded().region)+":"+str(int(expanded().room))

func travel_room(direction: int) -> Dictionary:
	if data().mode!="region" or direction not in [-1,1] or game.game_over or content.is_empty(): return result(false,"Bölge içinde bir geçit seç.")
	if direction==1:
		if not near(Vector2(400,100)) or evidence_key() not in expanded().evidence: return result(false,"Kuzey yazıtını okuyup geçide yaklaş.")
		if int(expanded().room)>=2: return result(false,"Son odadasın. Güney geçidi geri götürür.")
	else:
		if not near(Vector2(400,430)): return result(false,"Güney geçidine yaklaş.")
		if int(expanded().room)<=0: return leave()
	expanded().room += direction
	expanded().selected = ""
	data().x = 400.0
	data().y = 430.0 if direction==1 else 100.0
	return result(true,str(room().name)+" · "+str(room().text))

func encounter() -> Dictionary:
	for row in content.get("encounters",[]):
		if row.region==expanded().region and int(row.room)==int(expanded().room): return row
	return {}

func region_rituals() -> Array:
	var found: Array = []
	for row in content.get("rituals",[]):
		if row.region==expanded().region: found.append(row)
	return found

func region_action(action: String) -> Dictionary:
	if content.is_empty():
		data().mode = ""
		return result(false,"Gizem kataloğu geçersiz; güvenle dışarı döndün. Önceki seçimlerin korundu.")
	if action=="tablet":
		if not near(Vector2(400,100)): return result(false,"Kuzey yazıtına yaklaş.")
		if evidence_key() not in expanded().evidence: expanded().evidence.append(evidence_key())
		return result(true,str(room().text))
	if action=="next": return travel_room(1)
	if action=="previous": return travel_room(-1)
	if action.begins_with("encounter:"): return choose_encounter(action.get_slice(":",1))
	if action.begins_with("select:"):
		var id := action.get_slice(":",1)
		var ritual := entry("rituals",id)
		if ritual.is_empty() or ritual.region!=expanded().region or int(expanded().room)!=2: return result(false,"Bu ayin bu odada değil.")
		expanded().selected = id
		return result(true,ritual_description(ritual))
	if action=="prepare": return prepare_ritual()
	if action.begins_with("symbol:"): return perform_ritual(action.get_slice(":",1))
	if action=="wait":
		if not near(Vector2(400,430)): return result(false,"Güvenli bekleme için güney geçidine dön.")
		game._advance_time(60)
		return result(true,"Köyde zaman ilerledi; ihtiyaçlar ve hava değişebilir. "+clock_description())
	if action=="calm":
		if not near(Vector2(400,430)): return result(false,"Dinlenmek için güney geçidine dön.")
		var before: float = state.now()
		game._advance_time(20)
		data().fear = maxi(0,int(data().fear)-int((state.now()-before)/2))
		return result(not game.game_over,"Nefesini düzenledin; geçen her iki dakika korkunu bir azaltır. "+clock_description())
	return result(false,"Bir oda eylemi seç.")

func choose_encounter(choice: String) -> Dictionary:
	if data().mode!="region" or game.game_over: return result(false,"Önce karşılaşmanın bulunduğu odaya gir.")
	var event := encounter()
	if event.is_empty() or choice not in ["gentle","investigate","force"] or not near(Vector2(100,150)): return result(false,"Batıdaki karşılaşmaya yaklaş.")
	if expanded().encounters.has(event.id): return result(false,"Bu karşılaşma zaten kaydedildi: "+str(expanded().encounters[event.id]))
	if choice=="gentle":
		if life.economy.count(event.item)<1: return result(false,"Paylaşmak için 1 "+item_name(event.item)+" gerekiyor.")
		game.omens.rules.set_amount(event.item,life.economy.count(event.item)-1)
		data().fear = maxi(0,int(data().fear)-10)
		_gain("faith",2)
	elif choice=="investigate":
		if evidence_key() not in expanded().evidence: return result(false,"Önce bu odanın yazıtını ve izlerini oku.")
		data().fear = maxi(0,int(data().fear)-5)
		_gain("magic",2)
	else:
		if game.mana<10: return result(false,"Zorlamak için 10 mana gerekiyor.")
		game.mana -= 10
		data().fear = mini(100,int(data().fear)+20)
		life.requests.add_status(life.exploration.data().player,"nightmare",35,360)
		life.arcane.hint("mystery:encounter:"+event.id,"kara")
	expanded().encounters[event.id] = choice
	return result(true,str(event[choice])+" Sonuç: "+str({"trick":"insan düzeni","presence":"açıklanamayan varlık","ambiguous":"belirsiz iz"}[event.kind])+". Seçimin kaydedildi.")

func item_name(id: String) -> String:
	return str(life.catalog.entries.get(id,game.omens.catalog.entries.get(id,{})).get("name",id))

func clock_description() -> String:
	return "%02d:%02d · %s · Korku %d" % [int(fposmod(state.now(),1440)/60),int(fposmod(state.now(),60)),game.weather,int(data().fear)]

func ritual_description(ritual: Dictionary) -> String:
	return "%s · %d %s · %02d–%02d · hava %s · en çok %d korku · %d dk kitap hazırlığı. Doğru simgeyi odaların yazıtından çıkar. %s" % [ritual.name,ritual.amount,item_name(ritual.item),ritual.start,ritual.end,{"any":"her koşul","rain":"yağmurlu","clear":"açık"}[ritual.weather],ritual.max_fear,ritual.minutes,clock_description()]

func prepare_ritual() -> Dictionary:
	if data().mode!="region" or game.game_over: return result(false,"Önce ayin odasına gir.")
	var ritual := entry("rituals",str(expanded().selected))
	if ritual.is_empty() or not near(Vector2(700,150)) or int(expanded().room)!=2: return result(false,"Bir ayin seç ve doğudaki masaya yaklaş.")
	if expanded().rituals.has(ritual.id): return result(false,"Bu ayinin sonucu zaten kaydedildi.")
	if evidence_key() not in expanded().evidence or life.library.copies_at("bag").is_empty(): return result(false,"Son odanın yazıtı ve çantanda fiziksel bir kitap gerekli.")
	var remaining: float = float(ritual.minutes)-float(expanded().preparation.get(ritual.id,0))
	if remaining<=0: return result(false,"Bu ayinin hazırlığı tamamlandı; simgeyi seç.")
	var before: float = state.now()
	game._advance_time(remaining)
	expanded().preparation[ritual.id] = minf(float(ritual.minutes),float(expanded().preparation.get(ritual.id,0))+state.now()-before)
	return result(not game.game_over,"Hazırlık %.0f / %d dk. %s" % [float(expanded().preparation[ritual.id]),ritual.minutes,clock_description()])

func perform_ritual(symbol: String) -> Dictionary:
	if data().mode!="region" or game.game_over: return result(false,"Önce ayin odasına gir.")
	var ritual := entry("rituals",str(expanded().selected))
	if ritual.is_empty() or symbol not in CONTENT.SYMBOLS or int(expanded().room)!=2 or not near(Vector2(700,150)): return result(false,"Ayin masasının yanında geçerli bir simge seç.")
	if expanded().rituals.has(ritual.id): return result(false,"Bu ayinin sonucu kalıcı; yeniden ödül veya harcama yok.")
	if life.economy.count(ritual.item)<int(ritual.amount): return result(false,"Ayin malzemesi eksik: "+ritual_description(ritual))
	var hour: int = int(fposmod(state.now(),1440)/60)
	var clock_ok: bool = ritual.start==ritual.end or ((hour>=ritual.start and hour<ritual.end) if ritual.start<ritual.end else (hour>=ritual.start or hour<ritual.end))
	var weather_ok: bool = ritual.weather=="any" or (float(game.climate.rain)>=0.3 if ritual.weather=="rain" else float(game.climate.rain)<0.3 and float(game.climate.snowfall)<0.3)
	var ready: bool = float(expanded().preparation.get(ritual.id,0))>=float(ritual.minutes) and not life.library.copies_at("bag").is_empty() and evidence_key() in expanded().evidence
	var success: bool = ready and clock_ok and weather_ok and int(data().fear)<=int(ritual.max_fear) and symbol==ritual.symbol
	game.omens.rules.set_amount(ritual.item,life.economy.count(ritual.item)-int(ritual.amount))
	expanded().rituals[ritual.id] = "success" if success else "failure"
	if success:
		_gain("faith" if ritual.branch=="ilahi" else "magic",int(ritual.knowledge))
		life.arcane.hint("mystery:ritual:"+ritual.id,ritual.branch)
		data().fear = maxi(0,int(data().fear)-10)
		return result(true,str(ritual.success)+" Bilgi +%d. Kalıcı sonuç kaydedildi." % int(ritual.knowledge))
	var fear_before: int = int(data().fear)
	data().fear = mini(100,fear_before+15)
	life.requests.add_status(life.exploration.data().player,"nightmare",40,360)
	var missing: Array[String] = []
	if not ready: missing.append("kitap/yazıt/hazırlık")
	if not clock_ok: missing.append("saat")
	if not weather_ok: missing.append("hava")
	if fear_before>int(ritual.max_fear): missing.append("korku")
	if symbol!=ritual.symbol: missing.append("simge")
	return result(true,"Ayin bozuldu: "+", ".join(missing)+". Malzemeler tükendi; altı saat kâbus. Bu denemenin sonucu kalıcı.")
