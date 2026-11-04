extends "res://scripts/life/LifeService.gd"
## A journal over real gameplay evidence; it never grants followers or skips costs.
var prompt_clock := 0.0
var prompted: Dictionary = {}
const STEPS := [
	["home","Baba yadigârı","M ile evini bul. Kapıda E ile gir; N ile günlüğü açıp babanın mektubunu oku."],
	["meet","Bir komşunu tanı","Bir köylünün yanına git, tıkla ve Selam ver ve tanış seçeneğini kullan."],
	["help","Küçük bir iyilik","Tanıdığın birinin derdini dinle. İhtiyacı varsa yiyecek veya para yardımı yap; diğer köylülerle de görüşebilirsin."],
	["learn","Babanın kitaplığı","Evindeki kitaplığa yaklaş, E ile aç. Bir kitabı al ve bir sayfasını oku."],
	["write","İlk eserini yaz","Evindeki masaya yaklaş. B → Kitap yaz: başlık ve en az 40 kelime yaz. 2 altın ve masada 60 dakika gerekir."],
	["share","İlk nüshanı paylaş","B menüsünde eserini seç. Köyün toplantı/pazar alanında stand kur: 3 odun, bir nüsha ve 30 dakika gerekir. Geçenlerin kitabı almasını bekle."],
	["read","Okuyucuna zaman tanı","Nüsha alan kişi 10.00 veya 18.00'de okumaya başlar; tamamlaması 1–2 gün sürebilir. Bu sırada köyde yaşamaya devam et."],
	["answer","Okuyucunu dinle","Kitabını okuyan tanıdığın kişiye yaklaş. Konuşma penceresinde Kitabım hakkında konuş seçeneği açılır."],
	["sermon","İlk konuşman","Meydandaki kürsüde vaaz başlat. Sözlerini yaz, hazır olduğunda Vaazı bitir. Dinleyicilerin günlük işlerini dikkate al."],
	["follower","İlk gönüllü destekçi","İnsanları tanımaya, yardım etmeye ve konuşmaya devam et. Katılmaları mevcut ilgi, güven ve şüphe koşullarına bağlı; reddedilirsen başka biriyle görüşebilirsin."]
]

func data() -> Dictionary:
	if game.first_chapter_state.is_empty(): game.first_chapter_state = {"letter":false,"done":[],"answers":{}}
	return game.first_chapter_state


func authored(book: Dictionary) -> bool:
	return int(book.get("id",-1))>=0 and not life.knowledge.BOOKS.has(int(book.get("id",-1)))

func sync() -> void:
	var flags := {"home":bool(data().letter),"meet":not state.data.known_people.is_empty(),"help":not game.helped_residents.is_empty(),"learn":not life.knowledge.data().read.is_empty(),"write":false,"share":false,"read":false,"answer":not data().answers.is_empty(),"sermon":game.sermon_count>0,"follower":false}
	var authored_ids: Array = []
	for book in game.books:
		if authored(book):
			flags.write = true
			authored_ids.append(int(book.id))
	for person in game.villagers:
		if int(person.data.get("life_aid",0))>0: flags.help = true
		if bool(person.data.get("follower",false)): flags.follower = true
		for id in authored_ids:
			if id in person.data.get("book_inventory",[]): flags.share = true
			if person.data.get("read_books",{}).has(str(id)):
				flags.share = true
				flags.read = true
	for id in flags:
		if flags[id] and id not in data().done: data().done.append(id)

func objective() -> Dictionary:
	sync()
	for step in STEPS:
		if step[0] not in data().done: return {"kind":"İLK BÖLÜM · %d/%d" % [data().done.size(),STEPS.size()],"title":step[1],"detail":step[2],"ritual":false}
	return {"kind":"İLK BÖLÜM TAMAMLANDI","title":"Köyde bir yerin var","detail":"Evin, ilk eserin ve ilk destekçin var. Şimdi düzenli bir sohbet grubu oluşturabilirsin.","ritual":false}

func read_letter() -> Dictionary:
	if not game.inside_home or not life.visits.active_id.is_empty() or not str(life.home_id).ends_with(".founder_home") or busy(): return result(false,"Mektubu okumak için kendi evine gir ve devam eden işini bitir.")
	data().letter = true
	sync()
	return result(true,"Evladım, bu evle birlikte dergâhımı da sana bırakıyorum. Dergâhın anahtarı anahtarlığında. Kapısını sohbet etmek, dinlemek ve ihtiyacı olana el uzatmak için aç. Köy haritasından evini ve dergâhını bulabilirsin. Kitaplarımı oku; fakat insanları dinlemeden onların hayatına hükmetme. Önce bir komşunun adını, sonra derdini öğren. Söylediğin sözün arkasında dur. — Baban")

func show_journal() -> void:
	var current := objective()
	life.quick.clear("Eve dönüş · İlk bölüm · N")
	life.quick.button("Köy yaşamını ve hazırlıkları takip et",func(): life.quick.hide(); life.open("outlook"))
	life.quick.feedback.text = current.title+"\n"+current.detail
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",6)
	life.quick.content.add_child(grid)
	for step in STEPS:
		var row := Label.new()
		row.text = ("✓ " if step[0] in data().done else "○ ")+str(step[1])
		row.custom_minimum_size.x = 275
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override("font_size",16)
		row.tooltip_text = step[2]
		grid.add_child(row)
	if not data().letter:
		life.quick.button("Babamın mektubunu oku · evde",func():
			var outcome := read_letter()
			life.quick.feedback.text = outcome.reason)
	else:
		life.quick.button("Mektubu tekrar oku",func(): life.quick.feedback.text = read_letter().reason)
	life.quick.button("Köyün yaşam günlüğü · olaylar / söylentiler",func(): life.narrative.journal())
	life.quick.button("Tanıdık komşumu evime davet et",func():
		var response: Dictionary = life.narrative.invite_neighbor()
		life.quick.feedback.text = response.reason)
	life.quick.button("Köy haritası · M",func():
		life.quick.hide()
		life.village_map.show_map())
	life.quick.button("Kapat · Esc",func(): life.quick.hide())

func reader_book(person) -> int:
	if person==null or not known(person) or person.data.get("dead",false) or data().answers.size()>=256: return -1
	for book in game.books:
		var id := int(book.get("id",-1))
		var key := str(person.data.uid)+":"+str(id)
		if authored(book) and person.data.get("read_books",{}).has(str(id)) and not data().answers.has(key): return id
	return -1

func answer(identifier: int, book_id: int, choice: String) -> Dictionary:
	var person = npc(identifier)
	if choice not in ["listen","dismiss"] or not nearby(person) or busy() or reader_book(person)!=book_id: return result(false,"Bu kitabı okuyan tanıdığın kişiyle yüz yüze görüş; yanıtlanmış konuşma tekrarlanamaz.")
	data().answers[str(person.data.uid)+":"+str(book_id)] = choice
	var gain := 2 if choice=="listen" else -2
	person.data.trust = clampi(int(person.data.trust)+gain,0,100)
	life.community.remember(person.data,"first_reader:"+str(book_id),"Kitabı üzerine itirazlarımı dinlemek istedi." if choice=="listen" else "Kitabı üzerine sorumu küçümsedi.",0)
	sync()
	return result(true,"O zaman bir dahaki sohbette sorularımı da dinle. Seni tanımaya devam edeceğim." if choice=="listen" else "Soru sormama bile tahammülün yoksa sana nasıl güveneyim?")

func show_reader(identifier: int) -> void:
	var person = npc(identifier)
	var id := reader_book(person)
	if id<0 or not nearby(person) or busy(): return
	var book: Dictionary = game.books[game._v07_book_index(id)]
	life.quick.clear(str(person.data.name)+" · Okuyucu sohbeti")
	life.quick.focus_actor = person
	life.quick.feedback.text = life.narrative.reader_comment(book,person)
	life.quick.button("Evet, düşüncelerini duymak isterim.",func(): finish_reply(identifier,id,"listen"))
	life.quick.button("İtirazlarını dinlemek istemiyorum.",func(): finish_reply(identifier,id,"dismiss"))
	life.quick.button("Şimdi vaktim yok; sonra konuşalım.",func(): life.quick.hide())

func finish_reply(identifier: int, id: int, choice: String) -> void:
	var outcome := answer(identifier,id,choice)
	life.quick.clear("Okuyucunun yanıtı")
	life.quick.feedback.text = outcome.reason
	life.quick.button("Kapat",func(): life.quick.hide())

func tick(delta: float) -> void:
	prompt_clock += delta
	if prompt_clock<2.0: return
	prompt_clock = 0.0
	if game.inside_home or busy() or game._dialog_active() or life.quick.visible or life.panel.visible or game.v07_hub.visible or game.v08_panel.visible or life.village_map.visible: return
	for person in game.villagers:
		var id := reader_book(person)
		if id<0 or not nearby(person): continue
		var key := str(person.data.uid)+":"+str(id)
		if prompted.has(key): continue
		prompted[key] = true
		if prompted.size()>256: prompted.erase(prompted.keys()[0])
		person.say("Kitabın hakkında bir sorum var. Konuşabilir miyiz?",6.0)
		return
