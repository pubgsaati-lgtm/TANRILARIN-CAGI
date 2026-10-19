extends RefCounted
## An intentionally small first-20-minutes story arc: actions, not menu-only progression.
const STEPS: Array[Dictionary] = [
	{"id":"tanis","title":"Karakuyu'yu Tanı","desc":"İki farklı köylüyle E tuşuna basarak konuş.","target":2},
	{"id":"yardim","title":"Birine Yardım Et","desc":"Ahmet'e 3 odun veya Leyla'ya 5 altın götür. Yakınında E'ye bas.","target":1},
	{"id":"vaaz","title":"İlk Sözü Söyle","desc":"V ile vaaz ver; hazır söz veya kendi cümleni kullan.","target":1},
	{"id":"toplanti","title":"Topluluğun Temeli","desc":"6 odun ve 2 taşla küçük toplantı yerini inşa et.","target":1},
	{"id":"murat","title":"İlk Gönüllü","desc":"Vaazlarla güven kazan; ilk mürit kendi kararıyla katılsın.","target":1},
	{"id":"konsey","title":"Eski Düzenin Gölgesi","desc":"Bir vaaz daha ver; köy konseyinin tepkisini gör.","target":1}
]
static func current(index: int) -> Dictionary:
	if index >= 0 and index < STEPS.size():
		return STEPS[index]
	return {"id":"serbest","title":"Karakuyu'nun Geleceği","desc":"Topluluğunu büyüt ve köylülerin sorunlarıyla ilgilen.","target":0}
