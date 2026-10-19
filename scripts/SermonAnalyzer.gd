extends RefCounted
## Claude'un vaaz fikrinden uyarlanmis, Karakuyu'ya ozgu ve baglam/olumsuzluk destekli sistem.
## Tamamen cevrimdisi calisir. Kelime eslestirmesi bir yapay zeka degildir.

const ROOTS := {
	"yardim": ["yardim", "paylas", "merhamet", "ac", "yoksul", "sifa", "iyiles", "dayanis", "kardes"],
	"bilgi": ["bilgi", "soru", "arastir", "akil", "dusun", "ogren", "kanit", "kitap", "gercek"],
	"umut": ["umut", "isig", "isik", "birlik", "yarin", "gelecek", "baris", "huzur"],
	"gizem": ["sihir", "buyu", "mucize", "ruh", "alem", "alamet", "kehanet", "kader", "kul"],
	"korku": ["lanet", "ceza", "azap", "gazap", "yok ol", "tehdit", "mahvol", "karanlik"],
	"bagis": ["bagis", "altin", "servet", "zengin", "para", "adak", "vergi"],
	"gelenek": ["ata", "gelenek", "kadim", "eski", "tore", "tapinak"],
	"ozgurluk": ["ozgur", "secim", "irade", "vicdan", "hosgoru", "zorlam", "herkes"]
}
const NEGATION := ["degil", "hayir", "asla", "yapma", "etme", "istemiyor", "yasak", "hic", "verme", "istemem"]

static func fold(value: String) -> String:
	var result: String = value.replace("İ", "i").replace("I", "ı").to_lower()
	var table: Dictionary = {"ç":"c", "ğ":"g", "ı":"i", "ö":"o", "ş":"s", "ü":"u", "â":"a", "î":"i", "û":"u"}
	for k in table.keys():
		result = result.replace(str(k), str(table[k]))
	return result

static func analyze(text: String) -> Dictionary:
	var normalized: String = fold(text)
	var matcher: RegEx = RegEx.new()
	matcher.compile("[a-z0-9]+")
	var tokens: Array[String] = []
	for match_result in matcher.search_all(normalized):
		tokens.append(match_result.get_string())
	var tags: Dictionary = {}
	for tag in ROOTS.keys():
		var value: int = 0
		for i in range(tokens.size()):
			var matched: bool = false
			for root in ROOTS[tag]:
				if _matches(tokens, i, str(root)):
					matched = true
					break
			if not matched:
				continue
			var negated: bool = false
			for j in range(maxi(0, i - 3), mini(tokens.size(), i + 3)):
				for negative_root in NEGATION:
					if _negative(tokens[j],str(negative_root)):
						negated = true
						break
				if negated:
					break
			value += -1 if negated else 1
		if value != 0:
			tags[tag] = clampi(value, -4, 5)
	var words: int = tokens.size()
	var power: float = clampf(float(words) / 15.0, 0.25, 1.5)
	if words < 5:
		power = 0.0
	return {"tags":tags, "words":words, "power":power}

static func _negative(token: String, root: String) -> bool:
	if root in ["etme", "verme", "yapma"]:
		if not token.begins_with(root):
			return false
		return token.substr(root.length()) in ["", "yin", "yiniz", "sin", "sinlar", "yalim", "m", "z", "zsin", "den"]
	return token.begins_with(root)

static func _matches(tokens: Array[String], index: int, root: String) -> bool:
	var parts: PackedStringArray = root.split(" ")
	if index + parts.size() > tokens.size():
		return false
	for offset in range(parts.size()):
		var token: String = tokens[index + offset]
		var stem: String = parts[offset]
		if stem in ["ac", "ata", "kul"]:
			var endings: Array = ["", "lar", "lari", "lara", "lik", "ligi", "ligin", "iz", "im"]
			if not token.begins_with(stem) or not endings.has(token.substr(stem.length())):
				return false
		elif not token.begins_with(stem):
			return false
	return true

static func reaction(analysis: Dictionary, profile: Dictionary, seed_value: int) -> Dictionary:
	var tags: Dictionary = analysis.get("tags", {})
	var trait_name: String = str(profile.get("trait", ""))
	var profession: String = str(profile.get("job", ""))
	var benefit: int = 0
	var doubt: int = 0
	for tag in tags.keys():
		var strength: int = int(tags[tag])
		var appeal: int = 0
		match str(tag):
			"yardim":
				appeal = 3 if trait_name in ["yardımsever", "cömert", "pragmatik"] else 1
				if profession == "Şifacı": appeal += 1
			"bilgi":
				appeal = 3 if trait_name in ["meraklı", "şüpheci"] else 1
			"umut":
				appeal = 2 if trait_name in ["utangaç", "yardımsever"] else 1
			"gizem":
				appeal = 2 if trait_name in ["meraklı", "cesur"] else -1
				if trait_name == "şüpheci": doubt += maxi(0, strength * 2)
			"korku":
				appeal = -2 if trait_name in ["cesur", "şüpheci"] else 0
				doubt += maxi(0, strength * 2)
			"bagis":
				appeal = -2 if profession in ["Tüccar", "Çiftçi"] else 0
				doubt += maxi(0, strength)
			"gelenek":
				appeal = 3 if trait_name == "gelenekçi" else 0
			"ozgurluk":
				appeal = 3 if trait_name in ["meraklı", "cesur", "şüpheci"] else 1
		benefit += strength * appeal
	var variance: int = (seed_value * 19 + int(profile.get("id", 0)) * 11) % 7 - 3
	var gain: int = int(round(float(benefit + variance) * float(analysis.get("power", 0.0))))
	if int(analysis.get("words", 0)) < 5:
		gain = 0
	return {"gain":clampi(gain, -14, 16), "doubt":clampi(doubt, 0, 12)}
