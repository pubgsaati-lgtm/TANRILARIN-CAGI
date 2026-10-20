extends "res://scripts/life/LifeService.gd"

const COLORS := {"bordeaux":"8f293c","green":"38664b","blue":"3d577f","black":"303038","cream":"d5c4a1","gold":"c8a251"}

func headwear(kind: String) -> Dictionary:
	if not game.cult_created or kind not in ["none","cap","hood"]: return result(false,"Tarikat ve geçerli başlık seç.")
	life.community.data().uniform.headwear = kind
	return result(true,"Başlık sonraki üretimlere eklendi.")

func design(style: String, primary: String, secondary: String, emblem: String) -> Dictionary:
	if not game.cult_created: return result(false,"Önce tarikatını kur.")
	if style not in ["robe","robe_trousers"] or not COLORS.has(primary) or not COLORS.has(secondary) or emblem not in ["star","circle","sun"]: return result(false,"Kıyafet tanımı geçersiz.")
	life.community.data().uniform = {"style":style,"primary":primary,"secondary":secondary,"emblem":emblem}
	return result(true,"Tarikat kıyafeti tasarlandı.")

func produce(quantity: int) -> Dictionary:
	var data: Dictionary = life.community.data()
	if not game.inside_home or not life.community.installed("workshop") or not game.cult_created or busy(): return result(false,"Kendi evinde terzi tezgâhı ve kurulmuş tarikat gerekiyor.")
	if quantity < 1 or quantity > 20 or not data.production.is_empty(): return result(false,"1–20 takım seç; mevcut üretimin bitmesini bekle.")
	if life.economy.count("goods.cloth") < quantity*2 or life.economy.count("goods.dye") < quantity: return result(false,"Her takım 2 kumaş ve 1 boya ister.")
	game.omens.rules.set_amount("goods.cloth",life.economy.count("goods.cloth")-quantity*2)
	game.omens.rules.set_amount("goods.dye",life.economy.count("goods.dye")-quantity)
	var minutes := 60
	for member in life.regions.people(state.data.region_id):
		if member.get("community_role","") == "tailor" and member.get("follower",false) and not member.get("dead",false): minutes = 40
	data.production = {"due":state.now()+quantity*minutes,"quantity":quantity,"uniform":data.uniform.duplicate(true)}
	return result(true,"Üretim başladı; malzemeler ayrıldı.")

func advance(now: float) -> void:
	var data: Dictionary = life.community.data()
	if data.production.is_empty() or now < float(data.production.due): return
	var batch: Dictionary = data.production.duplicate(true)
	data.production.clear()
	for count in range(int(batch.quantity)): data.garments.append(batch.uniform.duplicate(true))
	data.uniform_stock = data.garments.size()
	game._event("Terzi: %d takım hazır." % batch.quantity)

func distribute(identifier: int) -> Dictionary:
	var person = npc(identifier)
	var data: Dictionary = life.community.data()
	if person == null or not person.data.get("follower",false) or person.data.get("dead",false) or data.garments.is_empty(): return result(false,"Mürit veya hazır kıyafet yok.")
	if person.data.has("uniform"): return result(false,"Bu müride zaten kıyafet verildi.")
	if int(person.data.get("loyalty",0)) < 30: return result(false,"Bu kıyafeti giymeyi istemiyorum.")
	person.data.uniform = data.garments.pop_front()
	person.data.uniform_mode = "daily" if int(person.data.get("loyalty",0)) >= 65 else "meeting"
	data.uniform_stock = data.garments.size()
	life.community.remember(person.data,"uniform","Tarikat kıyafeti aldım.",2)
	return result(true,"Kıyafet verildi: "+("Her gün giyecek." if person.data.uniform_mode == "daily" else "Yalnız toplantıda giyecek."))
