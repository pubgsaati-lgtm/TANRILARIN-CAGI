extends "res://scripts/life/LifeService.gd"
var occupied := false

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("library"): root.library = {"serial":0,"copies":{},"pages":{}}
	return root.library

func shelf_id(item: Dictionary) -> String:
	if item.has("studio_id"): return str(item.studio_id)
	if not item.has("shelf_id"):
		data().serial += 1
		item.shelf_id = "shelf_"+str(data().serial)
	return str(item.shelf_id)

func shelf_count(room: String, shelf: String) -> int:
	return copies_at(room,shelf).size()

func copies_at(room: String, shelf: String = "") -> Array:
	var found: Array = []
	for identifier in data().copies:
		var copy: Dictionary = data().copies[identifier]
		if copy.room==room and copy.shelf==shelf: found.append(identifier)
	return found

func nearby_shelf(shelf: String) -> bool:
	if not game.inside_home or busy(): return false
	for item in game.v07_home.furniture:
		if int(item.type)!=6: continue
		if shelf_id(item)==shelf and game.v07_home.actor_position.distance_to(Vector2(item.x,item.y))<=110: return true
	return false

func open_shelf(item: Dictionary) -> void:
	life.open("library",{"shelf":shelf_id(item)})

func mint(book_id: int) -> Dictionary:
	var index: int = game._v07_book_index(book_id)
	if index<0 or int(game.books[index].get("copies",0))<1 or busy(): return result(false,"Basılmış bir nüsha gerekiyor.")
	if data().copies.size()>=1000: return result(false,"Fiziksel kitap sınırına ulaşıldı.")
	var book: Dictionary = game.books[index]
	if not book.get("pages") is Array or book.pages.is_empty(): return result(false,"Kitabın sayfaları eksik.")
	data().serial += 1
	var identifier := "copy_"+str(data().serial)
	data().copies[identifier] = {"book":book_id,"title":str(book.title),"pages":book.pages.duplicate(),"room":"bag","shelf":"","origin_room":"","origin_shelf":"","borrowed":false,"stolen":false}
	book.copies -= 1
	return {"ok":true,"reason":"Bir basılı nüsha çantana alındı.","id":identifier}

func deposit(identifier: String, shelf: String) -> Dictionary:
	var copy: Dictionary = data().copies.get(identifier,{})
	if copy.is_empty() or copy.room!="bag" or not nearby_shelf(shelf): return result(false,"Kitap çantanda olmalı; kitaplığa yaklaş.")
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if copy.borrowed:
		if copy.origin_room!=life.home_id or copy.origin_shelf!=shelf: return result(false,"Ödünç kitabı alındığı kitaplığa iade et.")
	elif -1 not in property.get("owners",[]) and not life.career.rewards.has_key(life.home_id): return result(false,"Bu kitaplığa kitap ekleme iznin yok.")
	if shelf_count(life.home_id,shelf)>=50: return result(false,"Kitaplık dolu: 50 nüsha.")
	copy.room = life.home_id
	copy.shelf = shelf
	copy.borrowed = false
	return result(true,"Nüsha rafa yerleştirildi.")

func take(identifier: String, steal: bool = false) -> Dictionary:
	var copy: Dictionary = data().copies.get(identifier,{})
	if copy.is_empty() or copy.has("loan") or copy.room!=life.home_id or not nearby_shelf(str(copy.shelf)): return result(false,"Kitaplığın yanına gel.")
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	var owned: bool = -1 in property.get("owners",[]) or life.career.rewards.has_key(life.home_id)
	if not owned and not property.get("library_lending",false) and not steal: return result(false,"Ödünç alma izni yok.")
	copy.origin_room = life.home_id
	copy.origin_shelf = copy.shelf
	copy.borrowed = not owned and not steal
	copy.stolen = not owned and steal
	copy.room = "bag"
	copy.shelf = ""
	if copy.stolen:
		life.doctrine.event("steal",null,identifier)
		for person in game.villagers:
			if person.data.get("dead",false): continue
			if int(person.data.id) in property.get("owners",[]) or person.data.get("gathering_venue","")==life.home_id:
				life.community.remember(person.data,"book_theft:"+identifier,"Kitaplıktaki kitabı izinsiz aldı.",-12)
		game.suspicion = mini(100,game.suspicion+5)
	return result(true,"Kitap çantanda."+(" İade etmen bekleniyor." if copy.borrowed else ""))

func safe() -> bool:
	if busy() or game.player_hp<=0: return false
	var property: Dictionary = state.data.properties.get(life.home_id,{}) if game.inside_home else {}
	return not property.has("burn_until") and int(property.get("damage",0))==0

func spend(minutes: int) -> int:
	var elapsed := 0
	occupied = true
	while elapsed<minutes and safe():
		var before: float = state.now()
		game._advance_time(mini(5,minutes-elapsed))
		var step := int(round(state.now()-before))
		if step<=0: break
		elapsed += step
	occupied = false
	return elapsed

func read_page(identifier: String, page: int) -> Dictionary:
	var copy: Dictionary = data().copies.get(identifier,{})
	if copy.is_empty() or copy.room!="bag" or page<0 or page>=copy.pages.size() or not safe(): return result(false,"Okunabilir kitap çantanda olmalı.")
	var elapsed := spend(5)
	if elapsed<5 or not safe(): return result(false,"Okuma tehlike nedeniyle kesildi.")
	data().pages[identifier] = page
	life.arcane.discover_from_book(int(copy.book))
	if life.get("knowledge")!=null: life.knowledge.read_page(int(copy.book),page)
	return result(true,"Sayfa okundu · 5 dakika geçti.")

func rest(minutes: int) -> Dictionary:
	if not game.inside_home or not game.v07_home.seated or minutes<5 or minutes>300 or not safe(): return result(false,"Güvenli bir yerde otur; 5–300 dakika seç.")
	var elapsed := spend(minutes)
	if safe(): game.stamina = mini(100,game.stamina+int(elapsed/5))
	return result(elapsed>0,"%d dakika geçti; köy yaşamı ve ihtiyaçların sürdü." % elapsed)
