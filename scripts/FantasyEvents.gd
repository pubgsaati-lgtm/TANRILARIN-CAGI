extends RefCounted
## Dark fantasy koye ozel, secimli olaylar. Otomatik murit kazandirma yoktur.
const EVENTS := [
	{"title":"Aç Köylüler","body":"Karakuyu'nun disinda bir aile açliktan bitkin dusmus. Yardim isteyerek yolunu kesiyor.","choices":[
		{"label":"Yiyecek için 8 altın ver","cost":8,"effects":{"coins":-8,"trust":5,"doubt":-2},"outcome":"Aile doydu. Köy halkı yardimini konusuyor."},
		{"label":"Köylüleri yardima davet et","effects":{"trust":2,"doubt":1},"outcome":"Bazi komsular erzak getirdi, bazilari sözle karin doymaz dedi."},
		{"label":"Yoluna devam et","effects":{"doubt":3},"outcome":"Aile köye senin kayitsizligini anlatti."}
	]},
	{"title":"Lanetli Kuyu","body":"Köy kuyusundan gece boyunca mor bir isik siziyor. Cocuklar korkuyla bekliyor.","choices":[
		{"label":"Kuyuyu arastir","effects":{"trust":3,"stone":2,"suspicion":3},"outcome":"Eski bir rune buldun. Bilgelerin ilgisini çektin."},
		{"label":"Halka sakin olmasini söyle","effects":{"trust":1,"doubt":1},"outcome":"Kalabalik bir süre sonra dagildi."},
		{"label":"Kuyudan uzak dur","effects":{"doubt":2},"outcome":"Söylentiler büyümeye devam etti."}
	]},
	{"title":"Firtinada Barinak","body":"Soguk rüzgâr köyü vuruyor. Oduncular yollarda kalmis.","winter":true,"choices":[
		{"label":"6 odun yakarak barinak kur","wood_cost":6,"effects":{"wood":-6,"trust":6},"outcome":"Donmak üzere olanlar sicakliga kavustu."},
		{"label":"Köylülere barinak teklif et","effects":{"trust":2},"outcome":"Birkaç aile kapilarini açti."},
		{"label":"Bekle","effects":{"doubt":3},"outcome":"Sogukta yardim gecikti."}
	]},
	{"title":"Gezgin Büyücü","body":"Kara pelerinli bir büyücü, halkin önünde ufak bir isik küresi olusturuyor.","choices":[
		{"label":"Büyünün sirrini sor","effects":{"trust":2,"suspicion":2},"outcome":"Büyücü sana eski yazilardan söz etti."},
		{"label":"Göz boyamaya kanma, halki uyar","effects":{"trust":1,"doubt":2},"outcome":"Kimi sana hak verdi, kimi büyücüye yöneldi."},
		{"label":"Gösteriyi izle","effects":{},"outcome":"Büyücü parasini toplayip uzaklasti."}
	]},
	{"title":"Kayip Çocuk","body":"Bir çiftçi çocugunun ormanda kayboldugunu söylüyor.","choices":[
		{"label":"Aramaya katil","effects":{"trust":6,"wood":1},"outcome":"Çocuk sag bulundu, halk seni unutmayacak."},
		{"label":"Müritleri aramaya yönlendir","followers_required":true,"effects":{"trust":4},"outcome":"Toplulugunuz el ele vererek çocugu buldu."},
		{"label":"Köy muhafizlarini çagir","effects":{"trust":1},"outcome":"Muhafizlar arama baslatti."}
	]},
	{"title":"Eski Tapinak Muhafizi","body":"Eski tanrilarin bir muhafizi seni sorguluyor. Köylüler karari izliyor.","choices":[
		{"label":"Sakin bir tartismaya gir","effects":{"trust":2,"doubt":-2,"suspicion":1},"outcome":"Muhafiz karsit görüsünü korudu ama saygili davrandi."},
		{"label":"Kalabaligi korkut","effects":{"trust":-3,"doubt":5,"suspicion":7},"outcome":"Bircok kisi dagildi; muhafiz rapor tutuyor."},
		{"label":"Tartismayi reddet","effects":{"doubt":1},"outcome":"Muhafiz konuyu kapatip gitti."}
	]},
	{"title":"Kervan Pazari","body":"Uzak kralliktan bir kervan geldi. Malzeme fiyatlari bu gece uygun.","choices":[
		{"label":"5 altina 8 odun al","cost":5,"effects":{"coins":-5,"wood":8},"outcome":"Odunlar depoya eklendi."},
		{"label":"5 altina 5 tas al","cost":5,"effects":{"coins":-5,"stone":5},"outcome":"Taslar depoya eklendi."},
		{"label":"Alisveris yapma","effects":{},"outcome":"Kervan sabah yola koyuldu."}
	]},
	{"title":"Ay Isiginda Tören","body":"Ormanin kenarinda yabanci bir topluluk ay isiginda tören düzenliyor.","choices":[
		{"label":"Dinlerini ögren","effects":{"trust":2,"suspicion":1},"outcome":"Farkli geleneklere dair hikayeler dinledin."},
		{"label":"Köylülere haber ver","effects":{"doubt":1},"outcome":"Köylüler nöbet tutmaya basladi."},
		{"label":"Törene karisma","effects":{},"outcome":"Tören gece yarisi sona erdi."}
	]}
]

static func event_for(day: int, is_winter: bool) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for entry in EVENTS:
		if bool(entry.get("winter", false)) and not is_winter:
			continue
		candidates.append(entry)
	if candidates.is_empty():
		return {}
	var index: int = posmod(day * 17 + int(day / 3) * 7, candidates.size())
	return candidates[index].duplicate(true)
