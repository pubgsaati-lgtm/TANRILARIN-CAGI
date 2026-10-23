extends "res://scripts/life/LifeService.gd"
var questions: Dictionary = {}
var sources: Dictionary = {}
var error := ""
var clock := 0.0
var prompted: Dictionary = {}

func setup(system) -> void:
	super.setup(system)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/islam_questions.json"))
	if not parsed is Dictionary or parsed.get("version")!=1:
		error = "Soru paketi okunamadı."
		return
	if not parsed.get("sources") is Dictionary or not parsed.get("questions") is Array:
		error = "Soru paketi biçimi geçersiz."
		return
	for source_id in parsed.sources:
		var source = parsed.sources[source_id]
		if not source is Dictionary: continue
		var source_ok := true
		for key in ["reference","source","url","excerpt","summary"]:
			if not source.get(key) is String or str(source[key]).is_empty(): source_ok = false
		if source_ok and str(source.url).begins_with("https://kuran.diyanet.gov.tr/"): sources[source_id] = source
	for q in parsed.questions:
		if not q is Dictionary or not sources.has(q.get("source_id","")): continue
		var complete := true
		for key in ["id","question","correct","contradiction","followup","motive"]:
			if not q.get(key) is String or str(q[key]).is_empty(): complete = false
		if complete and normalize(q.correct)!=normalize(q.contradiction): questions[q.id] = q
	if questions.size()!=parsed.questions.size(): error = "Geçersiz soru veya kaynak atlandı; paket dosyasını denetle."

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("faith_books"): root.faith_books = {"version":1,"books":{},"editions":[],"members":{},"answers":{},"daily":{},"payments":{}}
	return root.faith_books

func own(book: Dictionary) -> bool:
	return life.first_chapter.authored(book) and (book.has("created_day") or book.get("author","")=="player")

func publish(id: int, kind: String) -> Dictionary:
	var index: int = game._v07_book_index(id)
	if busy() or index<0 or kind not in ["sacred","religious"]: return result(false,"Tamamlanmış kendi eserini seç; devam eden işini bitir.")
	var book: Dictionary = game.books[index]
	if not own(book): return result(false,"Başkasının eserini kendi kitabın olarak ilan edemezsin.")
	if kind=="sacred" and not game.cult_created: return result(false,"Önce B → Tarikat ve Müritler ekranında inancına ad ver.")
	if data().books.has(str(id)) or data().books.size()>=64 or data().editions.size()>=128: return result(false,"Kitap zaten sınıflandırılmış veya arşiv dolu.")
	data().books[str(id)] = {"kind":kind,"title":str(book.title),"pages":book.pages.duplicate(true),"rules":[],"contribution":{},"revision":1}
	archive(id)
	return result(true,"Kutsal kitabın ilan edildi. Emir ve yasakları bu esere bağlayabilirsin." if kind=="sacred" else "Dinî kitap kaydedildi; bu eser tek başına davranış kuralı oluşturmaz.")

func archive(id: int) -> void:
	data().editions.append({"book":id,"snapshot":data().books[str(id)].duplicate(true),"rules":life.doctrine.data().rules.duplicate(true)})

func editable(id: int) -> bool:
	return not busy() and game.cult_created and data().books.has(str(id)) and data().books[str(id)].kind=="sacred" and data().editions.size()<128

func rule_owner(rule_id: String) -> String:
	for id in data().books:
		if rule_id in data().books[id].rules: return id
	return ""

func can_revise_rule(rule_id: String) -> bool:
	return rule_owner(rule_id).is_empty() or data().editions.size()<128

func revised_rule(rule_id: String) -> void:
	var id := rule_owner(rule_id)
	if id.is_empty(): return
	data().books[id].revision += 1
	archive(int(id))

func add_rule(id: int, title: String, kind: String, start: int, finish: int) -> Dictionary:
	if not editable(id): return result(false,"Kendi kutsal kitabını seç; arşivde boş yer ve kurulmuş inanç gerekiyor.")
	var outcome: Dictionary = life.doctrine.rule(title,kind,true,start,finish)
	if not outcome.ok: return outcome
	var book: Dictionary = data().books[str(id)]
	book.rules.append("rule_"+str(life.doctrine.data().serial))
	book.revision += 1
	archive(id)
	return result(true,"Kural kitaba bağlandı. Önceki sürüm korundu." if kind!="custom" else "Metin kaydedildi: özel kuralın otomatik NPC davranışı yok.")

func contribution(id: int, amount: int, days: int) -> Dictionary:
	if not editable(id) or amount<1 or amount>10 or days<1 or days>30: return result(false,"Kutsal kitap, 1–10 altın ve 1–30 günlük aralık seç.")
	var book: Dictionary = data().books[str(id)]
	if book.contribution=={"amount":amount,"days":days}: return result(false,"Katkı emri değişmedi.")
	book.contribution = {"amount":amount,"days":days}
	book.revision += 1
	archive(id)
	return result(true,"Lidere düzenli katkı emri kaydedildi. Yalnız benimseyen, yeterli parası olan mensuplar öder; en az 5 altın kendilerinde kalır.")

func clear_contribution(id: int) -> Dictionary:
	if not editable(id) or data().books[str(id)].contribution.is_empty(): return result(false,"Kaldırılabilir katkı emri yok veya baskı arşivi dolu.")
	data().books[str(id)].contribution.clear()
	data().books[str(id)].revision += 1
	archive(id)
	return result(true,"Katkı emri kaldırıldı; eski baskı korundu.")

func join(identifier: int, id: int) -> Dictionary:
	var person = npc(identifier)
	if not known(person) or not nearby(person) or busy() or not data().books.has(str(id)) or data().books[str(id)].kind!="sacred": return result(false,"Kutsal kitabını okuyan tanıdığın yetişkinle yüz yüze görüş.")
	if int(person.data.get("age",0))<18 or not person.data.get("read_books",{}).has(str(id)): return result(false,"Önce yetişkin kişinin kitabı okuması gerekiyor.")
	if data().members.has(str(person.data.uid)): return result(false,"Zaten bir öğretiye katılımı kayıtlı.")
	if data().members.size()>=256: return result(false,"Mensup kaydı dolu.")
	if int(person.data.trust)<45 or int(person.data.interest)<40 or int(person.data.doubt)>=60: return result(false,"Henüz öğretini benimsemiyorum. Düşünmek ve seni daha iyi tanımak istiyorum.")
	data().members[str(person.data.uid)] = {"book":str(id),"conviction":60,"joined":int(state.now()/1440)}
	return result(true,"Öğretini benimsemeye hazırım; bu sana mürit olduğum anlamına gelmiyor.")

func follows(uid: String, rule_id: String) -> bool:
	var member: Dictionary = data().members.get(uid,{})
	return not member.is_empty() and int(member.conviction)>=45 and rule_id in data().books[member.book].rules

func question_for(person) -> String:
	if person==null or not known(person) or person.data.get("dead",false) or data().answers.size()>=512: return ""
	if not bool(person.data.get("believes_in_creator",false)) and int(person.data.get("curiosity",0))<40 and int(person.data.get("education",{}).get("faith",0))<20: return ""
	var ids: Array = questions.keys()
	for offset in ids.size():
		var id: String = ids[posmod(int(person.data.id)+offset,ids.size())]
		if not data().answers.has(str(person.data.uid)+":"+id): return id
	return ""

static func normalize(value: String) -> String:
	var cleaned := value.replace("İ","i").replace("I","ı").to_lower().strip_edges()
	for mark in [".","!","?",",",";",":","’","'"]: cleaned = cleaned.replace(mark,"")
	return " ".join(cleaned.split(" ",false))

func evaluate(id: String, prose: String) -> String:
	if not questions.has(id) or prose.length()>3000: return "unclear"
	var text := normalize(prose)
	if text==normalize(questions[id].correct): return "explain"
	if text==normalize(questions[id].contradiction): return "contradict"
	return "unclear"

func reply(identifier: int, id: String, intent: String) -> Dictionary:
	var person = npc(identifier)
	if intent not in ["explain","contradict","unknown"] or not questions.has(id) or not known(person) or not nearby(person) or busy(): return result(false,"Konuştuğun kişiye yaklaş; soru ve yanıt geçerli olmalı.")
	var key := str(person.data.uid)+":"+id
	if data().answers.has(key) or data().answers.size()>=512: return result(false,"Bu soru daha önce yanıtlandı; tekrar ödül verilmez.")
	data().answers[key] = intent
	var learned: bool = int(person.data.get("education",{}).get("faith",0))>=20
	var gain := 2 if intent=="explain" else (-2 if intent=="contradict" and learned else 0)
	var day_key := str(person.data.uid)+":"+str(int(state.now()/1440))
	if gain>0:
		gain = mini(gain,4-int(data().daily.get(day_key,0)))
		if data().daily.size()>=512 and not data().daily.has(day_key): data().daily.erase(data().daily.keys()[0])
		data().daily[day_key] = int(data().daily.get(day_key,0))+gain
	person.data.trust = clampi(int(person.data.trust)+gain,0,100)
	var reaction := "Bilmiyorum demene saygı duyuyorum. Birlikte kaynağa bakalım."
	if intent=="explain": reaction = "Ne demek istediğini anladım. Üzerinde düşüneceğim."
	if intent=="contradict": reaction = "Bildiğim kaynakla uyuşmuyor; bu açıklamana güvenemiyorum." if learned else "Bunu değerlendirecek kadar bilgim yok; başka bir kaynaktan da öğrenmek istiyorum."
	return result(true,reaction+"\nGüven değişimi: %d. Bu, inanç değişikliği değildir." % gain)

func tick(delta: float) -> void:
	clock += delta
	if clock<5: return
	clock = 0
	if busy(): return
	var today := int(state.now()/1440)
	for person in game.villagers:
		if person.data.get("dead",false): continue
		var uid := str(person.data.uid)
		var member: Dictionary = data().members.get(uid,{})
		if not member.is_empty():
			var command: Dictionary = data().books[member.book].contribution
			if not command.is_empty() and today-int(data().payments.get(uid,member.joined))>=int(command.days):
				data().payments[uid] = today
				if int(member.conviction)>=60 and int(person.data.money)>=int(command.amount)+5:
					person.data.money -= int(command.amount)
					game.coins += int(command.amount)
					game._event(str(person.data.name)+" katkı emri uyarınca "+str(command.amount)+" altın verdi.")
		if game.inside_home or life.quick.visible or life.panel.visible or game.v07_hub.visible or game.v08_panel.visible or life.village_map.visible or game._dialog_active(): continue
		var id := question_for(person)
		if id.is_empty() or not nearby(person) or prompted.has(uid): continue
		prompted[uid] = true
		if prompted.size()>256: prompted.erase(prompted.keys()[0])
		person.say("İnanç hakkında bir sorum var. Konuşabilir miyiz?",6)
