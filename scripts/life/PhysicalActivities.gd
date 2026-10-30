extends "res://scripts/life/LifeService.gd"
const KINDS := ["finish_book","copy_book","stand","council","debate","rival_peace"]
var completing := false

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("activity"): root.activity = {}
	return root.activity

func active() -> bool:
	return not data().is_empty()

func at_desk() -> bool:
	if not game.inside_home: return false
	if not life.visits.active_id.is_empty(): return false
	if game.v07_home.seated: return true
	for item in game.v07_home.furniture:
		if game.v07_home.is_writing_desk(item) and game.v07_home.item_distance(item)<52.0: return true
	return false

func representative(kind: String):
	if kind=="council":
		life.civic_links.initialize()
		var uid: String = life.civic_links.officials().get(str(state.data.region_id)+":central","")
		for person in game.villagers:
			if str(person.data.get("uid",""))==uid: return person
		return null
	var chosen = null
	for person in game.villagers:
		if person.data.get("dead",false) or person.data.get("follower",false) or int(person.data.get("age",0))<18: continue
		if chosen==null or int(person.data.get("doubt",0))>int(chosen.data.get("doubt",0)): chosen = person
	return chosen

func start(kind: String, payload: Dictionary) -> Dictionary:
	if kind not in KINDS or active() or busy(): return result(false,"Önce devam eden işini bitir.")
	var minutes := 30
	var target := ""
	if kind in ["finish_book","copy_book"]:
		if not at_desk(): return result(false,"Evde otur veya yazı masasına yaklaş.")
		if kind=="finish_book":
			if payload.get("faith_kind","general")=="sacred" and not game.cult_created: return result(false,"Kutsal kitap yazmadan önce B → Tarikat ve Müritler ekranında inancına ad ver.")
			var pages = payload.get("pages",[])
			if not pages is Array or pages.is_empty() or pages.size()>100: return result(false,"Geçerli sayfalar gerekiyor.")
			var words := 0
			for passage in pages:
				if not passage is String or passage.length()>7000: return result(false,"Sayfa geçersiz.")
				words += passage.replace("\n"," ").split(" ",false).size()
			if words<40 or str(payload.get("title","")).strip_edges().length()<2: return result(false,"Kitap için ad ve en az 40 kelime gerekiyor; dört kelime kitap sayılmaz.")
			if game.coins<2: return result(false,"Kâğıt ve mürekkep için 2 altın gerekiyor.")
			minutes = 60
		else:
			var amount := int(payload.get("amount",1))
			if amount<1 or amount>100 or game._v07_book_index(int(payload.get("book_id",-1)))<0 or game.coins<amount: return result(false,"Geçerli eser, 1–100 kopya ve her kopyaya 1 altın gerekiyor.")
			minutes = amount*30
	elif kind=="stand":
		if game.stand_active and (game.stand_region!=state.data.region_id or game.player.position.distance_to(game.stand_pos)>85): return result(false,"Mevcut standın yanına giderek topla.")
		if game.inside_home or game.player.position.distance_to(life.zones.center(state.data.region_id,"meeting"))>170: return result(false,"Standı köyün toplantı / pazar alanında kur veya topla.")
		if not game.stand_active and (game.wood<3 or game._v07_book_index(int(payload.get("book_id",-1)))<0): return result(false,"Kurulum için 3 odun ve seçilmiş bir kitap gerekiyor.")
		if not game.stand_active and int(game.books[game._v07_book_index(int(payload.get("book_id",-1)))].copies)<1: return result(false,"Stand için en az bir kitap nüshası gerekiyor.")
		minutes = 10 if game.stand_active else 30
	else:
		var person = representative(kind)
		if not nearby(person) or game.inside_home: return result(false,"Önce "+(str(person.data.name) if person!=null else "köy temsilcisi")+" ile yüz yüze görüş.")
		if kind=="council" and (game.minute<540 or game.minute>=1020 or game.player.position.distance_to(life.civic_links.workplace(state.data.region_id,"central"))>110): return result(false,"Konsey başvurusu muhtarlıkta 09:00–17:00 arasında alınır.")
		if (kind=="council" and game.society.last_council==game.day) or (kind=="debate" and game.society.last_debate==game.day) or (kind=="rival_peace" and game.society.last_rival_peace==game.day): return result(false,"Bugünkü görüşme zaten yapıldı.")
		target = str(person.data.uid)
		person.go_to(person.position,"life_call")
		minutes = 30 if kind=="council" else 60
	data().merge({"kind":kind,"payload":payload.duplicate(true),"remaining":minutes,"region":state.data.region_id,"home":life.home_id if game.inside_home else "","x":game.player.position.x,"y":game.player.position.y,"target":target},true)
	if kind=="stand": data().collect = game.stand_active
	if game.inside_home:
		data().seat = game.v07_home.seats.player_seat if game.v07_home.seated else ""
		data().actor_x = game.v07_home.actor_position.x
		data().actor_y = game.v07_home.actor_position.y
	game._close_v07()
	game._v08_action("close",{})
	life.close()
	return result(true,"İş başladı · %d oyun dakikası. Yerinden ayrılırsan iptal olur; sonuç henüz verilmedi." % minutes)

func restore_context() -> void:
	if not active(): return
	var job: Dictionary = data()
	if not str(job.home).is_empty():
		var property: Dictionary = state.data.properties.get(job.home,{})
		if property.is_empty() or not life.properties.can_enter(job.home): cancel(); return
		game.player.position = Vector2(property.x,property.y)
		if not life.enter(job.home).ok: cancel(); return
		game.v07_home.actor_position = Vector2(job.get("actor_x",640),job.get("actor_y",565))
		game.v07_home._ensure_free_position()
		game.v07_home.actor_visual = game.v07_home.actor_position
		var seat: String = str(job.get("seat",""))
		if not seat.is_empty():
			for index in range(game.v07_home.furniture.size()):
				if str(game.v07_home.furniture[index].get("seat_id","")) == seat and game.v07_home.seats.claim_player(index):
					game.v07_home.seated = true
					break
	for person in game.villagers:
		if str(person.data.get("uid",""))==job.target and nearby(person): person.go_to(person.position,"life_call")

func cancel() -> void:
	var uid: String = data().get("target","")
	for person in game.villagers:
		if str(person.data.get("uid",""))==uid and person.move_mode=="life_call": person.go_to(person.position,"routine")
	data().clear()

func advance(from: float, to: float) -> void:
	if not active(): return
	var job: Dictionary = data()
	var valid: bool = job.region==state.data.region_id and not game.game_over and not game.conflict.active()
	if job.kind in ["finish_book","copy_book"]:
		valid = valid and life.home_id==job.home and at_desk()
	else:
		valid = valid and not game.inside_home and game.player.position.distance_to(Vector2(job.x,job.y))<=85
		if not str(job.target).is_empty():
			var person = null
			for candidate in game.villagers:
				if str(candidate.data.get("uid",""))==job.target: person = candidate
			valid = valid and nearby(person)
	if not valid:
		cancel()
		game._toast("Yer / katılımcı koşulları değişti; iş iptal edildi. Malzeme harcanmadı.")
		return
	job.remaining = maxf(0,float(job.remaining)-(to-from)*life.requests.work_multiplier(life.exploration.data().player))
	if job.remaining>0: return
	var finished := job.duplicate(true)
	cancel()
	completing = true
	if finished.kind=="finish_book":
		if game.coins>=2:
			game.coins -= 2
			game._v07_action("finish_book",finished.payload)
		else: game._toast("Kâğıt ve mürekkep parası kalmadı; kitap tamamlanamadı.")
	elif finished.kind=="stand":
		if finished.get("collect",false):
			if game.stand_active: game._v07_action("stand",finished.payload)
		else:
			var index: int = game._v07_book_index(int(finished.payload.get("book_id",-1)))
			if not game.stand_active and game.wood>=3 and index>=0 and int(game.books[index].copies)>0:
				game.wood -= 3
				game._v07_action("stand",finished.payload)
			else: game._toast("Kurulum için odun veya kitap nüshası kalmadı.")
	elif finished.kind=="copy_book": game._v07_action("copy_book",finished.payload)
	else:
		var person = null
		for candidate in game.villagers:
			if str(candidate.data.get("uid",""))==finished.target: person = candidate
		if finished.kind=="rival_peace" and (person==null or int(person.data.trust)<40):
			game.society.last_rival_peace = game.day
			game._toast("Temsilci seni yeterince güvenilir bulmadı; barış bildirisi reddedildi.")
		else: game.society.action(finished.kind,{})
	completing = false
