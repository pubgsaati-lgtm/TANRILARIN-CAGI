extends RefCounted
static func render(panel) -> void:
	var kit = panel.life.faith_books
	var body = panel.body
	panel.text(body,"KUTSAL KİTAP / DİNÎ KİTAP")
	panel.text(body,"Kutsal kitap kendi kurmaca öğretinin emirlerini taşır. Dinî kitap açıklama eseridir. Bunlar İslam kaynak paketinden ayrı tutulur.")
	panel.button(body,"Kitap yaz · B",func(): panel.life.close(); panel.life.game._open_v07(0))
	panel.button(body,"İslam soru ve kaynak paketi",func(): panel.open_page("islam"))
	panel.button(body,"Kuralları düzenle / istisnalar",func(): panel.open_page("doctrine"))
	for book in panel.life.game.books:
		if not kit.own(book): continue
		var id: int = int(book.id)
		var entry: Dictionary = kit.data().books.get(str(id),{})
		panel.text(body,str(book.title))
		if entry.is_empty():
			panel.button(body,"Dinî kitap olarak kaydet",func(): panel.perform(func(): return kit.publish(id,"religious")))
			panel.button(body,"Kutsal kitap olarak ilan et",func(): panel.perform(func(): return kit.publish(id,"sacred")))
		else:
			panel.text(body,("Kutsal kitap" if entry.kind=="sacred" else "Dinî kitap")+" · sürüm "+str(entry.revision))
			if entry.kind=="sacred": panel.button(body,"Emirler ve yasaklar",func(): panel.open_page("faith_rule",{"book":id}))
	panel.text(body,"Mensuplar (müritlikten ayrı)")
	for uid in kit.data().members:
		for person in panel.life.game.villagers:
			if str(person.data.uid)==uid and kit.known(person): panel.text(body,str(person.data.name)+" · "+str(kit.data().books[kit.data().members[uid].book].title))

static func rules(panel) -> void:
	var kit = panel.life.faith_books
	var id := int(panel.context.get("book",-1))
	var entry: Dictionary = kit.data().books.get(str(id),{})
	if entry.is_empty(): panel.text(panel.body,"Kitap bulunamadı."); return
	panel.text(panel.body,str(entry.title)+" · Emirler ve yasaklar")
	panel.text(panel.body,"Yeni düzenleme yeni sürüm oluşturur; eski metin ve kurallar arşivde korunur. Serbest cümle tek başına davranış üretmez.")
	var title := LineEdit.new()
	title.placeholder_text = "Kuralın kitapta görünen adı"
	title.max_length = 80
	panel.body.add_child(title)
	var kind := OptionButton.new()
	for label in ["Gece dışarı çıkma yasağı","Alkol yasağı","Şiddet yasağı","Kitap hırsızlığı yasağı","Saatli oruç","Özel metin (otomatik etkisiz)"]: kind.add_item(label)
	panel.body.add_child(kind)
	var row := HBoxContainer.new()
	panel.body.add_child(row)
	panel.text(row,"Başlangıç / bitiş saati").custom_minimum_size.x = 250
	var start := SpinBox.new(); start.max_value=23; start.value=22; row.add_child(start)
	var finish := SpinBox.new(); finish.max_value=23; finish.value=6; row.add_child(finish)
	panel.button(panel.body,"Yasağı kitaba bağla",func(): panel.perform(func(): return kit.add_rule(id,title.text,["curfew","alcohol","violence","theft","fasting","custom"][kind.selected],int(start.value),int(finish.value))))
	panel.text(panel.body,"Emir: lidere düzenli katkı · yalnız bu kitabı benimseyen mensuplar. Yoksulluk muafiyeti: kişide en az 5 altın kalır.")
	var payments := HBoxContainer.new(); panel.body.add_child(payments)
	panel.text(payments,"Altın / gün aralığı").custom_minimum_size.x = 250
	var amount := SpinBox.new(); amount.min_value=1; amount.max_value=10; payments.add_child(amount)
	var days := SpinBox.new(); days.min_value=1; days.max_value=30; days.value=7; payments.add_child(days)
	panel.button(panel.body,"Katkı emrini kaydet",func(): panel.perform(func(): return kit.contribution(id,int(amount.value),int(days.value))))
	for rule in entry.rules:
		var actual: Dictionary = panel.life.doctrine.data().rules.get(rule,{})
		panel.text(panel.body,str(actual.get("title",rule))+" · "+("Etkin" if actual.get("enabled",false) else "Kapalı"))
	if not entry.contribution.is_empty():
		panel.text(panel.body,"Katkı: %d günde %d altın" % [entry.contribution.days,entry.contribution.amount])
		panel.button(panel.body,"Katkı emrini kaldır",func(): panel.perform(func(): return kit.clear_contribution(id)))
	panel.text(panel.body,"Değişmez baskı arşivi")
	for edition in kit.data().editions:
		if int(edition.book)!=id: continue
		var snapshot: Dictionary = edition.snapshot
		panel.text(panel.body,"Sürüm "+str(snapshot.revision)+" · "+str(snapshot.rules.size())+" kural")
	panel.button(panel.body,"Kitaplara dön",func(): panel.open_page("faith_books"))

static func sources(panel) -> void:
	var kit = panel.life.faith_books
	panel.text(panel.body,"İSLAM · KAYNAKLI SORU PAKETİ")
	panel.text(panel.body,"%d başlangıç sorusu. Alıntılar kısa meal parçalarıdır; cevap örnekleri oyun için yazılmış açıklamalardır. Mezhep/fıkıh uyuşmazlıkları değerlendirilmez." % kit.questions.size())
	if not kit.error.is_empty(): panel.text(panel.body,kit.error)
	for source in kit.sources.values():
		panel.text(panel.body,str(source.reference)+" · "+str(source.source))
		panel.text(panel.body,"Kısa meal alıntısı: “"+str(source.excerpt)+"”\n"+str(source.summary))
		panel.button(panel.body,"Kaynağı aç",func(): OS.shell_open(source.url))
	for q in kit.questions.values():
		panel.text(panel.body,str(q.question)+"\nÖrnek açıklama: "+str(q.correct))
	panel.text(panel.body,"Tanıdığın ve merak eden/inanç bilgisi olan köylüyle yüz yüze konuş: İnanç hakkındaki sorusunu dinle. Anlaşılamayan serbest cevap için puan verilmez veya kesilmez; anlamını sen netleştirirsin.")

static func question(kit, identifier: int) -> void:
	var person = kit.npc(identifier)
	var id: String = kit.question_for(person)
	if id.is_empty() or not kit.nearby(person) or kit.busy(): return
	var q: Dictionary = kit.questions[id]
	var quick = kit.life.quick
	quick.clear(str(person.data.name)+" · İnanç sorusu")
	quick.focus_actor = person
	quick.feedback.text = str(q.question)
	var prose := TextEdit.new()
	prose.placeholder_text = "Kendi cevabını yaz. Sonraki adımda ne kastettiğini doğrula."
	prose.custom_minimum_size = Vector2(560,100)
	prose.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	quick.content.add_child(prose)
	quick.button("Cevabımı açıkla",func(): clarify(kit,identifier,id,prose.text))
	quick.button("Bilmiyorum; birlikte kaynağa bakalım",func(): finish(kit,identifier,id,"unknown"))
	quick.button("Kaynağı incele · konuşmayı sürdür",func():
		var source: Dictionary = kit.sources[q.source_id]
		quick.feedback.text = str(q.question)+"\n"+str(source.reference)+" · "+str(source.source)+"\n“"+str(source.excerpt)+"”\n"+str(source.summary))
	quick.button("Sonra konuşalım",func(): quick.hide())

static func clarify(kit, identifier: int, id: String, prose: String) -> void:
	if not kit.nearby(kit.npc(identifier)) or kit.busy(): kit.life.quick.feedback.text="Kişi artık konuşma mesafesinde değil."; return
	if prose.strip_edges().is_empty() or prose.length()>3000: kit.life.quick.feedback.text="1–3000 karakterlik bir cevap yaz."; return
	var q: Dictionary = kit.questions[id]
	var quick = kit.life.quick
	quick.clear("Ne demek istediğini netleştir")
	var assessment: String = kit.evaluate(id,prose)
	quick.feedback.text = "Cevabın: "+prose.left(400)+"\n"+("Bu anlatımı otomatik değerlendiremiyorum; hangi anlamı kastediyorsun?" if assessment=="unclear" else "Anlamı uygulamadan önce doğrula; kelime sayısıyla puan verilmez.")
	quick.button(str(q.correct),func(): finish(kit,identifier,id,"explain"))
	quick.button(str(q.contradiction),func(): finish(kit,identifier,id,"contradict"))
	quick.button("İkisi de değil; yeniden anlatayım",func(): question(kit,identifier))
	quick.button("Şimdilik emin değilim",func(): finish(kit,identifier,id,"unknown"))

static func finish(kit, identifier: int, id: String, intent: String) -> void:
	var outcome: Dictionary = kit.reply(identifier,id,intent)
	kit.life.quick.clear("Konuşmanın karşılığı")
	kit.life.quick.feedback.text = outcome.reason
	if outcome.ok:
		var source: Dictionary = kit.sources[kit.questions[id].source_id]
		kit.life.quick.feedback.text += "\nKaynak: "+str(source.reference)+" · "+str(source.source)+"\nAçıklama: "+str(kit.questions[id].correct)
	kit.life.quick.button("Kapat",func(): kit.life.quick.hide())
