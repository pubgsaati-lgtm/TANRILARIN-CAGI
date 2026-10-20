extends "res://scripts/life/LifeService.gd"
const DOCTRINES := {"aid":"Dayanışma","knowledge":"Sorgulama ve öğrenme","tradition":"Gelenek ve düzen"}
const TRADITIONS := ["Ocak Yolu","Taşın Hafızası","Ufuk Öğretisi"]

func faith() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("faith"): root.faith = {"name":"","doctrine":"aid"}
	return root.faith

func define_faith(title: String, doctrine: String) -> Dictionary:
	title = title.strip_edges()
	if not game.cult_created: return result(false,"Önce topluluğunu kur.")
	if busy() or title.length()<3 or title.length()>60 or doctrine not in DOCTRINES: return result(false,"3–60 karakterlik ad ve geçerli öğreti seç.")
	faith().name = title
	faith().doctrine = doctrine
	return result(true,"Topluluğun öğretisi kaydedildi. NPC'ler otomatik olarak bu inanca geçmez.")

func tradition(profile: Dictionary) -> String:
	return TRADITIONS[posmod(str(profile.get("uid","")).hash(),TRADITIONS.size())]

func affinity(profile: Dictionary) -> int:
	if faith().name.is_empty(): return 0
	var stance: String = profile.get("belief_stance","")
	if faith().doctrine=="knowledge": return 1 if stance in ["kuşkucu","araştırmacı"] else 0
	if faith().doctrine=="tradition": return 1 if stance=="geleneksel" else (-1 if stance=="bağımsız" else 0)
	return 1 if not latest_help(profile).is_empty() else 0

func latest_help(profile: Dictionary) -> String:
	for memory in profile.get("community_memories",[]):
		if str(memory.key).begins_with("aid_"): return str(memory.key)
	return ""

func milestones() -> Array:
	var shelter := false
	var temple := false
	for property in state.data.properties.values():
		if -1 not in property.owners or not property.built or int(property.damage)>0: continue
		shelter = true
		if property.get("building_kind","house") in ["mescit","dergah","tekke"]: temple = true
	var followers := 0
	var other_followers := 0
	for region in ["karakuyu","sile"]:
		for profile in life.regions.people(region):
			if not profile.get("dead",false) and profile.get("follower",false):
				followers += 1
				if region=="sile": other_followers += 1
	var gatherings := 0
	for meeting in state.data.meetings.values():
		if meeting.get("custom",false) and meeting.get("status")=="finished" and meeting.get("leader_present",false) and not meeting.get("attendee_ids",[]).is_empty(): gatherings += 1
	return [
		{"name":"Güvenli barınak","done":shelter,"hint":"Sağlam bir ev edin; ocak ve erzak hazırlığını yap."},
		{"name":"İlk gönüllüler","done":followers>=3,"hint":"Güven kazanarak üç gönüllüye ulaş."},
		{"name":"Düzenli buluşmalar","done":gatherings>=3,"hint":"Katılımcılı üç toplantıyı yeterli lider katılımıyla tamamla."},
		{"name":"İbadethane","done":temple,"hint":"Kendi binanı ibadethaneye dönüştür; takvim ve sorumluluklarını yönet."},
		{"name":"Köyün ötesi","done":other_followers>=2,"hint":"Şile'de iki gönüllü kazan; yeni köyün güvenini ayrıca edin."}
	]
