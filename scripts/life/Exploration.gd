extends "res://scripts/life/LifeService.gd"

const SITES := {"cave":Vector2(1400,400),"dig":Vector2(2650,1250),"fairy":Vector2(800,1350),"angel":Vector2(2900,400)}
const NAMES := {"cave":"Fısıltı Mağarası · cin", "dig":"Eski höyük · kazı", "fairy":"Peri pınarı", "angel":"Melek taşı"}
const ROOM = preload("res://scripts/life/CaveInterior.gd")

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("exploration"): root.exploration = {"clues":[],"stages":{},"resolved":[],"excavations":0,"player":{"life_statuses":{}}}
	return root.exploration

func near(site: String) -> bool:
	if cave().inside:
		return site=="cave" and life.journey.data().active and not game.game_over and Vector2(cave().x,cave().y).distance_to(ROOM.SEAL)<=65
	if site=="cave": return false
	return SITES.has(site) and life.journey.data().active and Vector2(life.journey.data().x,life.journey.data().y).distance_to(SITES[site])<=75 and not game.game_over

func cave() -> Dictionary:
	if not data().has("cave"): data().cave = {"inside":false,"x":ROOM.ENTRY.x,"y":ROOM.ENTRY.y}
	return data().cave

func enter_cave() -> Dictionary:
	if game.game_over or not life.journey.data().active or cave().inside or Vector2(life.journey.data().x,life.journey.data().y).distance_to(SITES.cave)>75: return result(false,"Önce mağara girişine yürü.")
	if "cave_map" not in data().clues: return result(false,"Giriş yolunu bilmiyorsun. Çamlıkta ipucu ara.")
	cave().merge({"inside":true,"x":ROOM.ENTRY.x,"y":ROOM.ENTRY.y},true)
	return result(true,"Fısıltı Mağarası. İçerideki mor mühre yaklaş; E ile incele. Çıkış güneyde.")

func exit_cave() -> Dictionary:
	if not cave().inside or not life.journey.data().active or game.game_over or Vector2(cave().x,cave().y).distance_to(ROOM.ENTRY)>65: return result(false,"Mağaradan çıkmak için güneydeki girişe ulaş.")
	cave().inside = false
	return result(true,"Mağaradan çıktın. Yolculuğa devam edebilirsin.")

func clue(identifier: String) -> bool:
	if identifier in data().clues: return false
	data().clues.append(identifier)
	return true

func ask_clue(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or not known(person) or busy(): return result(false,"İpucu için tanıdığın kişiyle yüz yüze konuş.")
	if int(person.data.get("trust",0))<45: return result(false,"Yol sırrını anlatmak için 45 güven gerekiyor.")
	if not clue("cave_map"): return result(false,"Mağara haritasını zaten biliyorsun.")
	person.say("Çamlığın kuzeydoğusunda fısıltılı bir mağara var. İçerideki mührü incele.",6)
	life.community.remember(person.data,"exploration:map","Mağaranın yolunu anlattım.",1)
	return result(true,"Özel harita: Fısıltı Mağarası (1400,400). Güney çıkışından yola çık.")

func discover(place: String) -> String:
	if cave().inside: return "Önce mağaradan çık."
	if place not in ["forest","ridge"] or not life.journey.data().active: return "Önce yol üzerindeki ipucuna ulaş."
	if Vector2(life.journey.data().x,life.journey.data().y).distance_to(life.journey.PLACES[place])>75: return "İpucunu incelemek için yaklaş."
	if place=="forest" and clue("cave_map"): return "Ağaç kovuğunda mağara haritası buldun: kuzeydoğu, (1400,400)."
	if place=="ridge" and clue("angel_mark"): return "Taşta işaret buldun: Melek taşı (2900,400). 10 altınlık adak ya da sessiz tanıklık."
	return "Buradaki izleri zaten inceledin."

func inspect(site: String) -> Dictionary:
	if not near(site): return result(false,"Önce keşif noktasına yürü.")
	if site in data().resolved: return result(false,"Mührün ardında eski tapınağa geçit var. Gizemler düğmesi → Gizli geçide gir." if site=="cave" else "Bu karşılaşma tamamlandı; ödül yeniden alınamaz.")
	match site:
		"cave":
			if "cave_map" not in data().clues: return result(false,"Giriş mührünün yolunu bilmiyorsun. Çamlıkta ipucu ara veya bir tanıdığına sor.")
			return result(true,"Cin: 2 mührü çöz (1 mum, 20 mana; harita) · 3 pazarlık (15 altın; harita) · 4 zorla aç (Çarpılmış)")
		"dig":
			if "treasure_map" not in data().clues: return result(false,"Kazı yeri belirsiz. Mağaradaki define haritasını bul.")
			return result(true,"İşaretli höyük: 2 kazıya başla (30 dk, 10 mana); ikinci kazı sandığı açar · 3 ayrıl")
		"fairy": return result(true,"Peri: 2 ekmeğini paylaş (1 ekmek; mana +15) · 3 suyu zorla al (mana +25; kâbus) · 4 ayrıl")
		"angel":
			if "angel_mark" not in data().clues: return result(false,"Taştaki dili çözmek için Taşlı sırtı incele.")
			return result(true,"Melek: 2 adak ver (10 altın; şifa araştırması) · 3 sessizce dinle (20 dk; mana +10) · 4 ayrıl")
	return result(false,"Bilinmeyen nokta.")

func choose(site: String, choice: int) -> Dictionary:
	var access := inspect(site)
	if not access.ok: return access
	if choice not in [2,3,4]: return result(false,"Geçerli seçenek seç.")
	var message := ""
	match site:
		"cave":
			if choice==2:
				if game.mana<20 or life.economy.count("core.wax")<1: return result(false,"20 mana ve 1 mum gerekiyor.")
				game.mana -= 20
				game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")-1)
			elif choice==3:
				if game.coins<15: return result(false,"Pazarlık için 15 altın gerekiyor.")
				game.coins -= 15
			else:
				life.requests.add_status(data().player,"struck",55,720)
				game.suspicion = mini(100,game.suspicion+5)
			clue("treasure_map")
			life.arcane.hint("exploration:cave","kara")
			message = "Cin çekildi. Define haritası: höyük (2650,1250). Kara araştırma ipucu kazandın. Mührün ardında bir geçit açıldı: Gizemler → Gizli geçide gir."
		"dig":
			if choice!=2: return result(true,"Kazıdan uzaklaştın; ilerleme korunuyor.")
			if game.mana<10: return result(false,"Kazı için 10 mana gerekiyor.")
			game.mana -= 10
			game._advance_time(30)
			if game.game_over: return result(false,"Kazı hayati tehlike nedeniyle yarıda kaldı.")
			data().stages.dig = int(data().stages.get("dig",0))+1
			if int(data().stages.dig)<2: return result(true,"Üst taşları kaldırdın. Sandık için bir kazı daha gerekiyor.")
			data().excavations += 1
			game.coins += 45
			game.omens.rules.set_amount("core.wax",life.economy.count("core.wax")+3)
			message = "Sandık açıldı: 45 altın, 3 mum. Define tükenmiş durumda."
		"fairy":
			if choice==4: return result(true,"Pınarı huzur içinde bıraktın.")
			if choice==2:
				if life.economy.count("food.bread")<1: return result(false,"Paylaşmak için 1 ekmek gerekiyor.")
				game.omens.rules.set_amount("food.bread",life.economy.count("food.bread")-1)
				game.mana = mini(100,game.mana+15)
			else:
				game.mana = mini(100,game.mana+25)
				life.requests.add_status(data().player,"nightmare",40,480)
			message = "Peri pınardan kayboldu. Seçiminin etkisi seninle kalacak."
		"angel":
			if choice==4: return result(true,"Taştan uzaklaştın.")
			if choice==2:
				if game.coins<10: return result(false,"Adak için 10 altın gerekiyor.")
				game.coins -= 10
				life.arcane.hint("exploration:angel","ilahi")
				data().player.get("life_statuses",{}).erase("struck")
			else:
				game._advance_time(20)
				if game.game_over: return result(false,"Dinleme yarıda kaldı.")
				game.mana = mini(100,game.mana+10)
			message = "Meleğin ışığı söndü; taş sessizleşti."
	data().resolved.append(site)
	game._event(message)
	return result(true,message)
