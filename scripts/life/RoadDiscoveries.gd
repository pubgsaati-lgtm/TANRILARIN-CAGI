extends "res://scripts/life/LifeService.gd"
const PLACES := {"cabin":Vector2(650,400),"old_mill":Vector2(2050,1450),"road_grave":Vector2(3050,1400)}
const NAMES := {"cabin":"Terk edilmiş kulübe","old_mill":"Yıkık değirmen","road_grave":"Eski yol mezarı"}
const TEXT := {
	"cabin":"Rutubetli bir şifacı defteri. 2: Bir mum yakıp incele (30 dk, şifa ipucu). 3: Ayrıl.",
	"old_mill":"Bir gezginin kırılmış erzak sandığı. 2: Sandığı onar (2 tahta, 40 dk); bozulmamış iki ekmek kurtar. 3: Ayrıl.",
	"road_grave":"Unutulmuş bir mezarın taşında silik yazılar. 2: Bir mum yakıp oku (30 dk, kara araştırma ipucu). 3: Ayrıl."
}
func near(id: String) -> bool:
	return PLACES.has(id) and life.journey.data().active and not life.exploration.cave().inside and not game.game_over and Vector2(life.journey.data().x,life.journey.data().y).distance_to(PLACES[id])<=75
func inspect(id: String) -> String:
	if not near(id): return "Önce keşif yerine yaklaş."
	if state.data.receipts.has("road_discovery:"+id): return "Buradaki izleri inceledin. Sonucu tarihçende bulabilirsin."
	return TEXT[id]
func choose(id: String, choice: int) -> Dictionary:
	if not near(id): return result(false,"Keşif yerine yaklaş.")
	if choice==3: return result(true,"İzleri bozmadan yoluna devam ettin.")
	if choice!=2: return result(false,"2 ile incele, 3 ile ayrıl.")
	var key := "road_discovery:"+id
	if state.data.receipts.has(key): return result(false,"Bu keşif zaten tamamlandı.")
	if id=="old_mill":
		if life.economy.count("goods.plank")<2: return result(false,"Sandığı onarmak için çantanda iki tahta gerekiyor.")
		game.omens.rules.set_amount("goods.plank",life.economy.count("goods.plank")-2)
	else:
		if life.economy.count("core.wax")<1: return result(false,"Yazıları incelemek için bir mum gerekiyor.")
		game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-1)
	game._advance_time(40 if id=="old_mill" else 30)
	if game.game_over: return result(false,"Tehlike yüzünden keşif yarıda kaldı; ödül alınmadı.")
	state.data.receipts[key]=int(state.now())
	var message := ""
	if id=="old_mill":
		game.omens.rules.set_amount("food.bread",mini(1000000,life.economy.count("food.bread")+2))
		message="Sandıktan iki sağlam ekmek çıkardın; yol azığına ekledin."
	else:
		var found: bool = life.arcane.hint(key,"ilahi" if id=="cabin" else "kara")
		message="Eski yazılardan bir araştırma ipucu çıkardın; öğrenmek için uygun çalışma alanı ve kitap gerekli." if found else "Yazıları okudun; bildiğin araştırmalara yeni bir ipucu eklenmedi."
	life.history.record(key,NAMES[id],message,"event")
	return result(true,message)
