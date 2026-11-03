extends "res://scripts/life/LifeService.gd"
## Read-only view over existing world systems: no rewards or omniscient NPC needs.
func reputation() -> String:
	var groups := {"Köylüler":[],"Esnaf":[],"Topluluk üyeleri":[]}
	for person in life.regions.people(state.data.region_id):
		if person.get("dead",false) or not state.data.known_people.get(str(person.get("uid","")),false): continue
		var merchant: bool = not life.workplace_staff.contract(person).is_empty()
		for shop in life.workplace_staff.data().shops.values():
			if shop.get("region")==state.data.region_id and int(shop.get("owner",-1))==int(person.get("id",-2)): merchant=true
		var group: String = "Topluluk üyeleri" if person.get("follower",false) else ("Esnaf" if merchant else "Köylüler")
		groups[group].append(int(person.get("trust",0)))
	var rows: Array[String] = []
	for group in groups:
		var total := 0
		for value in groups[group]: total+=int(value)
		rows.append(group+": "+("henüz tanışıklık yok" if groups[group].is_empty() else "%d tanıdıkta ortalama güven %d/100" % [groups[group].size(),total/groups[group].size()]))
	return "\n".join(rows)
func growth() -> String:
	var members := 0
	var roles: Dictionary = {}
	for region in ["karakuyu","sile"]:
		for person in life.regions.people(region):
			if person.get("dead",false) or not person.get("follower",false): continue
			members+=1
			var role: String = str(person.get("community_role",""))
			if not role.is_empty(): roles[role]=true
	var missing: Array[String] = []
	if members>=5 and not roles.has("host"): missing.append("toplantı sorumlusu")
	if members>=10 and not roles.has("cook"): missing.append("aşçı")
	if members>=20 and not roles.has("steward"): missing.append("erzak sorumlusu")
	return "%d üye · Herkese bir öğün ikram için %d porsiyon gerekir. %s" % [members,members,"Görev paylaşımı: "+", ".join(missing) if not missing.is_empty() else "Sorumlulukları ve yerel grupları takip et."]
func cards() -> Array:
	var shops := 0
	for id in catalog.entries:
		var entry: Dictionary = catalog.entries[id]
		if entry.get("kind")=="shop" and entry.get("region")==state.data.region_id and life.visits.shop_access(id).ok: shops+=1
	var pending := 0
	for quest in life.stories.data().values():
		if quest.get("status")=="active": pending+=1
	var clue_text := "Çamlıkta iz ara veya güvendiğin bir tanıdığına yolu sor."
	if "cave_map" in life.exploration.data().clues: clue_text="Mağaranın yolunu biliyorsun; güney çıkışından Çamlığa ilerle."
	if "treasure_map" in life.exploration.data().clues: clue_text="Höyükteki haritayı ve mağara ardındaki geçidi araştır."
	var season: String = game._season()
	var seasonal_text: String = {"İlkbahar":"Ekim ve hazırlık dönemi; tarlaları ve köyün üretimini takip et.","Yaz":"Su hazırlığı önem kazanır; sıcaklık su ihtiyacını artırır.","Sonbahar":"Kış erzağı ve yakacak hazırla; hastalıkları takip et.","Kış":"Isınma ve ailelerin erzak ihtiyacı öncelikli."}.get(season,"Mevsim hazırlığını takip et.")
	return [
		{"title":"Köyün günlük hayatı","text":"%d dükkân şu anda alışverişe açık. Köylülerin işi, öğünleri ve alışveriş saatleri var; alışveriş için satıcıya git." % shops,"page":"shops"},
		{"title":"Keşif ve sırlar","text":clue_text+" Yolda terk edilmiş kulübe, yıkık değirmen ve eski mezarın izlerini de inceleyebilirsin.","page":"mystery"},
		{"title":"Köydeki itibarın","text":reputation()+"\n"+life.visit_reputation.summary(),"page":"politics"},
		{"title":"Sözler ve küçük hikâyeler","text":"%d aktif söz. Tahıl teslimi, değirmen ve ortak sofra hikâyesi için Karakuyu Hanı'ndaki panoyu incele; sonuçları görev verenle yüz yüze konuş." % pending,"page":"stories"},
		{"title":"Yol hazırlığı","text":"\n".join(life.travel_conditions.lines()),"page":"regions"},
		{"title":"Evde yaşam","text":"Yemek için ocak, yakacak ve tarif malzemeleri gerekir. Kendi evinde dinlen, kitap oku ve misafir ağırlamadan önce erzak hazırla.","page":"inventory"},
		{"title":"Gönüllü sorumluluklar","text":"Görevler güven, sağlık ve aile durumuna bağlı. Öğretici için inanç bilgisi gerekir; herkese her görev verilemez.","page":"doctrine"},
		{"title":"Büyü araştırması","text":"%d keşfedilmiş ipucu, %d öğrenilmiş büyü. Kitap, ayin masası, mum ve çalışma zamanı gerekir; keşfedilmemiş isimler gizli kalır." % [life.arcane.data().hints.size(),life.arcane.data().learned.size()],"page":"research"},
		{"title":"Mevsimin ihtiyaçları · "+season,"text":seasonal_text+"\n"+life.village_calendar.summary(),"page":"seasonal"},
		{"title":"Büyüyen topluluk","text":growth(),"page":"leadership"}
	]
static func render(panel) -> void:
	panel.text(panel.body,"KÖY YAŞAMI · Bilgi ve hazırlık")
	panel.text(panel.body,"Burada işleri takip edersin. Konuşma, alışveriş ve keşif için dünyadaki yerine gitmelisin.")
	panel.button(panel.body,"Gelen mektuplar",func(): panel.life.village_letters.show_letters())
	for card in panel.life.outlook.cards():
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation",8)
		panel.body.add_child(box)
		panel.text(box,str(card.title))
		panel.text(box,str(card.text))
		var target: String = str(card.page)
		panel.button(box,"Ayrıntılar",func(): panel.open_page(target))
