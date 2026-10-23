extends "res://scripts/life/LifeService.gd"

const DEFAULTS := {"dream_min_minutes":60,"preparation_minutes":20,"ritual_wax":2,"night_start":20,"night_end":5,"knowledge_reward":3}
var config: Dictionary = DEFAULTS.duplicate()
var panel

func setup(system) -> void:
	super.setup(system)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/mystery.json"))
	if valid_config(parsed): config = parsed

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
	if game.game_over or elapsed<float(config.dream_min_minutes) or int(data().dream_day)>=game.day or data().mode!="": return
	data().dream_day = game.day
	data().dream_choice = ""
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
	for column in [Rect2(160,210,90,90),Rect2(550,210,90,90)]:
		if column.grow(14).has_point(at): return
	data().x = at.x
	data().y = at.y

func near(at: Vector2) -> bool:
	return Vector2(data().x,data().y).distance_to(at)<85

func leave() -> Dictionary:
	if data().mode=="": return result(true,"Köye döndün.")
	if data().mode=="tomb" and not near(Vector2(400,430)): return result(false,"Güneydeki dönüş kapısına yürü.")
	data().mode = ""
	return result(true,"Uyandın; rüyada buldukların yalnızca bir iz." if game.inside_home else "Geçitten mağara mührüne döndün.")

func act(action: String) -> Dictionary:
	if game.game_over: return result(false,"Yolculuk sona erdi.")
	if data().mode=="dream":
		if action not in ["listen","follow"] or not near(Vector2(400,100)): return result(false,"Rüyadaki ışığa yürü; dinlemeyi veya gölgeyi izlemeyi seç.")
		if data().dream_choice!="": return result(false,"Bu rüyanın seçimi yapıldı. Uyanarak dönebilirsin.")
		data().dream_choice = action
		if action=="listen":
			life.arcane.hint("mystery:dream","ilahi")
			data().fear = maxi(0,int(data().fear)-5)
			return result(true,"Ses: ‘Mührün ardındaki kitabede üç halka var.’ Bir araştırma ipucu hatırlıyorsun; bu bir anı mı, çağrı mı?")
		data().fear = mini(100,int(data().fear)+15)
		life.requests.add_status(life.exploration.data().player,"nightmare",30,240)
		life.arcane.hint("mystery:shadow","kara")
		return result(true,"Gölgenin yüzü senin yüzün. Kara araştırma ipucu kazandın; dört saatlik kâbus öğrenmeni zorlaştırıyor.")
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
