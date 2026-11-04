extends RefCounted
static func describe(person) -> String:
	if person.data.get("dead",false): return ""
	var mode: String=person.move_mode
	if mode in ["life_gathering","life_meeting"]: return "Toplantıya gidiyor" if person.walking else "Toplantıyı bekliyor"
	if "worship" in mode: return "İbadet yerine gidiyor" if person.walking else "İbadeti bekliyor"
	if mode=="work": return "İşe gidiyor" if person.walking else "Çalışıyor"
	if mode in ["home","inside"]: return "Evine dönüyor"
	if mode=="shop_visit": return "Dükkânda alışveriş yapıyor"
	if mode=="market":
		if person.data.get("daily_action","")=="leisure": return "Meydana gidiyor" if person.walking else "Köy kahvesinde dinleniyor"
		return "Dükkâna gidiyor" if person.walking else "Dükkân önünde bekliyor"
	if mode=="life_home_visit": return "Ziyarete geliyor"
	if mode=="attack": return "Kavgaya karıştı"
	if mode=="flee": return "Uzaklaşıyor"
	return "Yürüyor" if person.walking else "Dinleniyor"
