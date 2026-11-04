extends "res://scripts/life/LifeService.gd"
## Optional authored chapter layered on existing villagers, visits, inventory and saves.
const INN_DOOR := Vector2(1605,524)
const MILL_DOOR := Vector2(2100,1265)
const TITLES := {1:"Leyla · Kayıp değil, bekleyen tahıl",2:"İlyas · Bir çarkın hatırı",8:"Emre · Aynı sofrada"}
const SCHEMA = preload("res://scripts/life/VillageChapterSchema.gd")

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("village_chapter"): root.village_chapter = SCHEMA.defaults()
	return root.village_chapter

func inn_door() -> Vector2:
	return preload("res://scripts/life/WorldEditor.gd").native_point("karakuyu","legacy_2",INN_DOOR)

func configure() -> void:
	if state.data.region_id!="karakuyu": return
	life.visits.register_door("karakuyu.inn",{"kind":"venue","venue":"inn","name":"Karakuyu Hanı","region":"karakuyu","position":inn_door()})
	life.visits.register_door("karakuyu.mill",{"kind":"venue","venue":"mill","name":"Eski Su Değirmeni","region":"karakuyu","position":MILL_DOOR})

func access(identifier: String) -> Dictionary:
	if state.data.region_id!="karakuyu": return result(false,"Bu mekân Karakuyu'da.")
	var hour := int(game.minute/60)%24
	if identifier=="karakuyu.inn":
		return result(hour>=8 and hour<20,"Han 08.00–20.00 arasında açık. Ortak sofra 17.00–20.00.")
	if identifier=="karakuyu.mill":
		return result(hour>=8 and hour<19,"Değirmen 08.00–19.00 arasında gezilebilir.")
	return result(false,"Mekân bulunamadı.")

func can_speak(identifier: int) -> bool:
	var person = npc(identifier)
	return state.data.region_id=="karakuyu" and known(person) and nearby(person) and not busy()

func present(person, at: Vector2) -> bool:
	return person!=null and not person.data.get("dead",false) and not person.data.get("inside",false) and person.move_mode not in ["attack","down","flee","defend","dead"] and person.position.distance_to(at)<=100

func room_people() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if life.visits.active_id!="karakuyu.inn": return found
	var host = npc(8)
	if present(host,inn_door()): found.append({"person":host,"position":Vector2(875,350),"seated":false})
	var index := 0
	for identifier in [1,2,0,3]:
		var person = npc(identifier)
		if not present(person,inn_door()): continue
		found.append({"person":person,"position":Vector2(490+150*index,445),"seated":true})
		index+=1
		if index>=3: break
	return found

func room_near(person) -> bool:
	for entry in room_people():
		if entry.person==person: return life.visits.room.actor_position.distance_to(entry.position)<=105
	return false

func room_points() -> Array[Dictionary]:
	if life.visits.active_id=="karakuyu.inn":
		return [{"id":"board","position":Vector2(320,380),"label":"Köy duyuruları"},{"id":"supper","position":Vector2(640,480),"label":"Ortak sofra"}]
	if life.visits.active_id=="karakuyu.mill":
		return [{"id":"ledger","position":Vector2(440,380),"label":"Teslim defteri"},{"id":"wheel","position":Vector2(850,380),"label":"Değirmen çarkı"}]
	return []

func at_point(identifier: String) -> bool:
	for entry in room_points():
		if entry.id==identifier: return life.visits.room.actor_position.distance_to(entry.position)<=105
	return false

func nearest_use() -> void:
	var best := 106.0
	var selected := ""
	var person_id := -1
	for entry in room_points():
		var distance: float = life.visits.room.actor_position.distance_to(entry.position)
		if distance<best: best=distance; selected=entry.id
	for entry in room_people():
		var distance: float = life.visits.room.actor_position.distance_to(entry.position)
		if distance<best: best=distance; person_id=int(entry.person.data.id); selected=""
	if person_id>=0: room_person(person_id)
	elif not selected.is_empty(): room_use(selected)
	else: life.visits.room.message="Konuşmak veya incelemek için kişiye / eşyaya yaklaş."

func room_person(identifier: int) -> void:
	if room_near(npc(identifier)): life.quick.person(identifier)
	else: life.visits.room.message="Konuşmak için kişiye yaklaş."

func room_use(identifier: String) -> void:
	if not at_point(identifier):
		life.visits.room.message="İncelemek için biraz daha yaklaş."
		return
	if identifier=="board":
		life.quick.clear("Karakuyu · Köy yaşamı")
		life.quick.feedback.text="Leyla tahılını bekliyor; İlyas eski çarkı tanıyor. Emre akşam hanın sofrasını herkese açmak istiyor.\nHan: 08.00–20.00 · Sofra: 17.00–20.00 · Değirmen: köyün güneydoğusunda, su kıyısında."
		life.quick.button("Hikâye günlüğü",func(): life.quick.hide(); life.open("stories"))
	elif identifier=="supper":
		life.quick.clear("Ortak sofra")
		life.quick.feedback.text=feast_hint()+"\n"+life.village_calendar.summary()
		life.quick.button("Mevsim sofrasında ekmek paylaş",func(): life.quick.feedback.text=life.village_calendar.share().reason)
		action_button("Sofrayı paylaş", "serve_feast")
		life.quick.button("Menüyü kapatıp handa bekle",life.quick.hide)
	elif identifier=="ledger":
		life.quick.clear("Değirmenin teslim defteri")
		life.quick.feedback.text="Sayfanın kenarı ıslanmış. Leyla'nın mühürlü çuvalları teslim alınmış; öğütme sütunu boş. Çarkın dişlisi kırık. Hırsızlığa dair bir iz yok."
		action_button("Defteri ve çuvalları incele","inspect_ledger")
	elif identifier=="wheel":
		life.quick.clear("Eski değirmen çarkı")
		life.quick.feedback.text="Çark yeniden dönüyor; tahıl öğütülebilir." if data().mill_repaired else "Kırık dişli yüzünden çark dönmüyor. İlyas'ın hazırladığı parçayı buraya takabilirsin."
		action_button("Hazırlanan dişliyi tak · 20 dakika","repair_mill")
	life.quick.button("Kapat · Esc",life.quick.hide)

func action_button(label: String, action: String, identifier: int = -1) -> void:
	life.quick.button(label,func():
		var outcome := act(action,identifier)
		if identifier>=0: show_person(identifier)
		life.quick.feedback.text=outcome.reason
		life.visits.room.queue_redraw())

func show_person(identifier: int) -> void:
	if not TITLES.has(identifier) or not can_speak(identifier): return
	life.quick.clear(TITLES[identifier])
	var chapter := data()
	match identifier:
		1:
			life.quick.feedback.text="Tarladan çıkan tahılı değirmene gönderdim; ne un geldi ne haber. Birini suçlamadan önce ne olduğunu öğrenmek istiyorum."
			match int(chapter.grain_stage):
				0: action_button("Değirmene gidip durumu öğreneyim.","accept_grain",1)
				1:
					life.quick.feedback.text="Değirmenin teslim defterine bak. Mühürlü çuvallarım orada mı? Güneydoğuda, su kıyısındaki çarklı yapı."
					if chapter.evidence: action_button("Defteri gördüm: tahıl duruyor, çark kırık.","report_grain",1)
				2:
					life.quick.feedback.text="Demek kimse çalmamış. İlyas çarkı onarırsa tahıl öğütülebilir. Köyde söylentiyi büyütmediğin için sağ ol."
					if chapter.mill_repaired: action_button("Değirmen yeniden çalışıyor.","finish_grain",1)
				3: life.quick.feedback.text="Tahıl yeniden öğütülüyor. İlk undan çıkan iki ekmek senin; kalanından Emre'nin sofrasına da ayıracağım."
		2:
			life.quick.feedback.text="O çarkı yıllar önce babamla onarmıştık. Acele bir yama yeniden kırılır. Bu kez düzgün bir dişli hazırlamak gerekiyor."
			match int(chapter.repair_stage):
				0:
					if chapter.grain_stage>=2: action_button("Leyla'nın tahılı için değirmeni onaralım.","ask_repair",2)
					else: life.quick.feedback.text+=" Önce değirmende ne olduğunu öğrenip Leyla'yla konuş."
				1:
					action_button("3 odun ve 2 taş vereyim.","supply_repair",2)
					action_button("Malzemeleri sen al · 8 altın.","fund_repair",2)
				2:
					life.quick.feedback.text="Dişliyi hazırlıyorum. Kalan süre: %d oyun dakikası. Menüyü kapatınca zaman ilerler; hazır olduğunda gelip al." % maxi(0,int(ceil(chapter.ready_at-state.now())))
					action_button("Hazırlanan dişliyi al.","collect_gear",2)
				3: life.quick.feedback.text="Parça sende. Değirmene götürüp çarka tak; montaj yaklaşık 20 dakika sürer."
				4: action_button("Dişli yerine oturdu, çark dönüyor.","finish_repair",2)
				5: life.quick.feedback.text="Birlikte düzgün bir iş çıkardık. Akşam handa karşılaşırsak eski ustaları da anlatırım."
		8:
			life.quick.feedback.text="Herkes ayrı ayrı dertleniyor. Bir akşam aynı sofraya otursak belki birbirimizi duyarız. Leyla'nın unu ve İlyas'ın emeği de bu sofrada olsun."
			match int(chapter.feast_stage):
				0: action_button("Ortak sofrayı birlikte hazırlayalım.","accept_feast",8)
				1:
					life.quick.feedback.text=feast_hint()
					action_button("Sofraya 3 ekmek koy.","supply_feast",8)
					action_button("Yemeğe katkı yap · 6 altın.","fund_feast",8)
				2:
					life.quick.feedback.text=feast_hint()
					life.quick.button("Menüyü kapatıp handa bekle",life.quick.hide)
				3: life.quick.feedback.text="O akşam herkesin bir sözü vardı. Han artık sadece uğrayıp çıktığımız bir yer değil; akşam soframız burada."
	life.quick.button("Günlüğe bak",func(): life.quick.hide(); life.open("stories"))
	life.quick.button("Konuşmaya dön",func(): life.quick.person(identifier))

func feast_hint() -> String:
	if data().feast_stage==0: return "Önce Emre'yle tanışıp ortak sofra fikrini konuş."
	if data().feast_stage==3: return "İlk ortak sofra tamamlandı. Köylüler uygun oldukları akşamlarda hana gelmeye devam eder."
	if not data().mill_repaired: return "Önce değirmen onarılmalı. Leyla ve İlyas'la konuş."
	if data().feast_stage==1: return "Emre'ye 3 ekmek veya 6 altın götür. Ardından 17.00–20.00 arasında handa buluşun."
	return "Sofra hazır. 17.00–20.00 arasında Emre ve en az iki köylü gerekli. Menüyü kapatıp handa bekle; menü açıkken zaman durur. İlyas dükkânını 19.00'da kapatır."

func act(action: String, identifier: int = -1) -> Dictionary:
	if state.data.region_id!="karakuyu" or busy(): return result(false,"Karakuyu'da, mevcut işini bitirince devam edebilirsin.")
	var expected: int = {"accept_grain":1,"report_grain":1,"finish_grain":1,"ask_repair":2,"supply_repair":2,"fund_repair":2,"collect_gear":2,"finish_repair":2,"accept_feast":8,"supply_feast":8,"fund_feast":8}.get(action,-1)
	if expected>=0 and (identifier!=expected or not can_speak(identifier)): return result(false,"Önce ilgili kişiyle tanışıp yüz yüze konuşmalısın.")
	var chapter := data()
	match action:
		"accept_grain":
			if chapter.grain_stage!=0: return result(false,"Leyla'nın hikâyesi zaten günlüğünde.")
			chapter.grain_stage=1
			return result(true,"Leyla'nın hikâyesi başladı. Doğudaki değirmende teslim defterini incele.")
		"inspect_ledger":
			if not at_point("ledger"): return result(false,"Değirmenin içindeki teslim defterine yaklaş.")
			if chapter.grain_stage==0: return result(false,"Defterde Leyla'nın adı var. Önce onunla tahılını konuş.")
			chapter.evidence=true
			return result(true,"Çuvallar yerinde, öğütme kaydı boş. Sorun kırık dişli; Leyla'ya gördüklerini anlat.")
		"report_grain":
			if chapter.grain_stage!=1 or not chapter.evidence: return result(false,"Önce değirmenin defterini incele.")
			chapter.grain_stage=2
			return result(true,"Leyla rahatladı. Çarkı onarmak için İlyas'la konuş.")
		"ask_repair":
			if chapter.grain_stage<2 or chapter.repair_stage!=0: return result(false,"Leyla'nın bulgularını konuşmalısın; açılan iş günlüğünde kalır.")
			chapter.repair_stage=1
			return result(true,"İlyas sağlam bir dişli hazırlayacak: 3 odun + 2 taş veya 8 altın.")
		"supply_repair","fund_repair":
			if chapter.repair_stage!=1: return result(false,"Malzeme anlaşması beklenmiyor; katkı ikinci kez alınmaz.")
			if action=="fund_repair":
				if game.coins<8: return result(false,"8 altın gerekiyor.")
				game.coins-=8
			else:
				if game.wood<3 or game.stone<2: return result(false,"3 odun ve 2 taş gerekiyor; eksik malzeme varsa hiçbir şey alınmaz.")
				game.wood-=3
				game.stone-=2
			chapter.repair_stage=2
			chapter.ready_at=state.now()+120
			return result(true,"Malzemeler teslim edildi. İlyas 120 oyun dakikası sonra parçayı verebilir.")
		"collect_gear":
			if chapter.repair_stage!=2: return result(false,"Teslim alınacak bir dişli yok.")
			if state.now()<chapter.ready_at: return result(false,"Dişli henüz hazır değil: %d oyun dakikası kaldı." % int(ceil(chapter.ready_at-state.now())))
			chapter.repair_stage=3
			return result(true,"Görev dişlisini aldın. Değirmenin çarkına götür; görev eşyası satılamaz.")
		"repair_mill":
			if not at_point("wheel"): return result(false,"Değirmenin içindeki çarka yaklaş.")
			if chapter.repair_stage!=3 or chapter.mill_repaired: return result(false,"Önce İlyas'ın hazırladığı dişliyi teslim almalısın.")
			chapter.mill_repaired=true
			chapter.repair_stage=4
			game._advance_time(20)
			return result(true,"Çark yeniden dönüyor. Leyla ve İlyas'a haber ver; tahıl yeniden öğütülebilir.")
		"finish_grain":
			if chapter.grain_stage!=2 or not chapter.mill_repaired: return result(false,"Önce değirmen onarılmalı; tamamlanan ödül tekrar alınamaz.")
			chapter.grain_stage=3
			game.omens.rules.set_amount("food.bread",life.economy.count("food.bread")+2)
			remember(1,"grain","Tahılın neden beklediğini araştırıp değirmeni yeniden çalıştırdı.")
			return result(true,"Leyla ilk undan iki ekmek verdi. Güven +3.")
		"finish_repair":
			if chapter.repair_stage!=4: return result(false,"Onarımı tamamlayıp İlyas'a bir kez haber ver.")
			chapter.repair_stage=5
			remember(2,"wheel","Eski değirmeni birlikte onardık.")
			return result(true,"İlyas emeğine ortak olduğunu hatırlayacak. Güven +3.")
		"accept_feast":
			if chapter.feast_stage!=0: return result(false,"Sofra hikâyesi zaten günlüğünde.")
			chapter.feast_stage=1
			return result(true,feast_hint())
		"supply_feast","fund_feast":
			if chapter.feast_stage!=1 or not chapter.mill_repaired: return result(false,"Önce Emre'yle anlaş ve değirmeni onar. Katkı yalnız bir kez alınır.")
			if action=="fund_feast":
				if game.coins<6: return result(false,"Sofra için 6 altın gerekiyor.")
				game.coins-=6
			else:
				var bread: int = life.economy.count("food.bread")
				if bread<3: return result(false,"Sofra için 3 ekmek gerekiyor.")
				game.omens.rules.set_amount("food.bread",bread-3)
			chapter.feast_stage=2
			game._update_routines()
			return result(true,feast_hint())
		"serve_feast":
			if not at_point("supper"): return result(false,"Handaki ortak sofraya yaklaş.")
			if chapter.feast_stage!=2: return result(false,feast_hint())
			var hour := int(game.minute/60)%24
			if hour<17 or hour>=20: return result(false,"Sofra saati 17.00–20.00. Bugün kaçırırsan başka akşam gelebilirsin.")
			if not present(npc(8),inn_door()): return result(false,"Emre henüz handa değil; o gelmeden sofrayı başlatamazsın.")
			var guests: Array = []
			for entry in room_people():
				if int(entry.person.data.id)!=8: guests.append(entry.person)
			if guests.size()<2: return result(false,"Menüyü kapatıp en az iki köylünün hana gelmesini bekle. İşte veya başka görevde olanlar hemen gelemez.")
			chapter.feast_stage=3
			chapter.feast_day=int(state.now()/1440)
			remember(8,"table","Köyün ortak sofrasını birlikte kurduk.")
			for person in guests:
				person.data.life_hunger=maxi(0,int(person.data.get("life_hunger",0))-25)
				life.community.remember(person.data,"village_chapter:table","Handaki ortak sofrada birlikte yemek yedik.",1)
			var need: Dictionary = state.data.needs.get("player",{})
			if not need.is_empty(): need.hunger=maxi(0,int(need.hunger)-25)
			game.respect=mini(100,game.respect+2)
			return result(true,"Sofra paylaşıldı. Köylüler yemek yedi; saygınlık +2. Leyla: 'Tahılımız sonunda hepimize yetti.' İlyas: 'Çarkın sesi geri geldi.'")
	return result(false,"Bu hikâye seçeneği bulunamadı.")

func remember(identifier: int, suffix: String, text: String) -> void:
	life.community.remember(npc(identifier).data,"quest:village_chapter:"+suffix,text,3)

func route(person) -> bool:
	if state.data.region_id!="karakuyu" or person.data.get("dead",false) or person.data.has("business_id"): return false
	var hour := int(game.minute/60)%24
	var identifier := int(person.data.id)
	if identifier==8 and hour>=8 and hour<20:
		person.go_to(inn_door(),"work" if hour<17 else "market")
		return true
	if data().feast_stage<2 or hour<17 or hour>=20 or identifier not in [1,2,0,3]: return false
	var shop: Dictionary = life.visits.owner_shop(person)
	if not shop.is_empty() and hour<int(shop.get("closes",19)): return false
	person.go_to(inn_door()+Vector2((identifier%3-1)*18,20),"market")
	return true

func journal() -> Array[Dictionary]:
	var chapter := data()
	var grain: String = ["Leyla'yla tanışıp bekleyen tahılı konuş.","Doğudaki değirmende teslim defterini incele; sonra Leyla'ya dön.","İlyas'la çarkı onar; sonra Leyla'ya haber ver.","Tamamlandı · Tahıl öğütüldü, iki ekmek alındı."][int(chapter.grain_stage)]
	var repair: String = ["Leyla'nın bulgularından sonra İlyas'la konuş.","İlyas'a 3 odun + 2 taş veya 8 altın ver.","İlyas parçayı hazırlıyor · kalan %d dakika." % maxi(0,int(ceil(chapter.ready_at-state.now()))),"Dişli sende · değirmenin içindeki çarka tak.","Çark çalışıyor · İlyas'a haber ver.","Tamamlandı · Değirmen yeniden çalışıyor."][int(chapter.repair_stage)]
	var listing: Array[Dictionary] = []
	for pair in [[1,grain],[2,repair],[8,feast_hint()]]:
		var person = npc(int(pair[0]))
		var note: String = pair[1]
		if person==null or person.data.get("dead",false): note+=" Bu kişi artık köyde değil; onunla gereken konuşma yapılamıyor."
		listing.append({"title":TITLES[int(pair[0])],"text":note})
	return listing
