extends RefCounted

static func resource(identifier: String, entries: Dictionary) -> String:
	var basic := {"coins":"Altın","wood":"Odun","stone":"Taş","mana":"Mana","food":"Erzak","water":"Su"}
	return str(entries.get(identifier,{}).get("name",basic.get(identifier,"Malzeme")))

static func condition(value: Dictionary) -> String:
	match value.get("type",""):
		"season": return "Mevsim: "+str({"spring":"İlkbahar","summer":"Yaz","autumn":"Sonbahar","winter":"Kış"}.get(value.get("value",""),value.get("value","")))
		"place": return "Mekân: "+str({"meeting":"Toplantı alanı","shrine":"Sunak","forest":"Orman açıklığı"}.get(value.get("value",""),"Uygun tören alanı"))
		"participants": return "En az %d katılımcı" % int(value.get("min",1))
		"hour": return "Saat: %02d:00–%02d:00" % [int(value.get("min",0)),int(value.get("max",23))]
		"weather": return "Hava koşulu: "+str({"rain":"Yağmur","snow":"Kar","wind":"Rüzgâr","cold":"Soğuk","heat":"Sıcak"}.get(value.get("axis",""),"Uygun hava"))
	return "Özel hazırlık gerekiyor"
