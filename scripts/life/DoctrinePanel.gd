extends RefCounted

static func render(panel) -> void:
	var life=panel.life
	var doctrine=life.doctrine
	var body=panel.body
	var heading=panel.text(body,"ÖĞRETİ • YASAKLAR • TANIKLIKLAR")
	heading.add_theme_font_size_override("font_size",22)
	panel.text(body,"Kurallar topluluğa aittir. İhlaller yalnız gerçek tanık varsa kaydedilir.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row:=HBoxContainer.new()
	body.add_child(row)
	for tab in [["rules","Kurallar"],["people","Müritler"],["sites","Kutsal mekânlar"],["books","Öğreti arşivi"],["journal","Tanık defteri"]]:
		panel.button(row,tab[1],func(): panel.context.section=tab[0]; panel.render())
	body.add_child(HSeparator.new())
	match str(panel.context.get("section","rules")):
		"rules": rules(panel)
		"people": people(panel)
		"sites":
			panel.text(body,"Birlikte tamamlanan ibadetler ve toplantılar mekânın hatırasını büyütür.")
			if doctrine.data().sites.is_empty(): panel.text(body,"Henüz tanıklık edilmiş ortak bir tören yok.")
			for site in doctrine.data().sites.values():
				panel.text(body,str(site.name)+" · Kutsal anlam "+str(site.meaning)+" / 100")
				for event in site.events: panel.text(body,"  "+str(event.text)+" · "+str(event.witnesses.size())+" tanık")
		"books":
			panel.text(body,"Tamamlanmış kitabını arşivle; eski kurallar ve metinler değişmeden korunur.")
			for book in life.game.books:
				panel.button(body,"Arşivle · "+str(book.title),func(): panel.perform(func(): return doctrine.archive_book(int(book.id))))
			for edition in doctrine.data().editions.values(): panel.text(body,"Arşivde: "+str(edition.title))
			for conflict in doctrine.contradictions(): panel.text(body,"Çelişki: "+str(conflict)).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		"journal":
			for record in doctrine.data().rumors:
				panel.text(body,("Tanık" if record.kind=="witness" else "Duyum")+" · "+person_name(life,record.listener)+" ← "+person_name(life,record.source)+"\n"+str(record.text)).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			body.add_child(HSeparator.new())
			for entry in doctrine.data().history: panel.text(body,"Gün %d · %s" % [int(entry.at/1440)+1,entry.text]).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

static func person_name(life,uid: String) -> String:
	if uid=="player": return "Sen"
	for person in life.game.villagers:
		if str(person.data.uid)==uid: return str(person.data.name) if life.state.data.known_people.get(uid,false) else "Tanımadığın köylü"
	return "Başka köyden biri"

static func rules(panel) -> void:
	var doctrine=panel.life.doctrine
	var body=panel.body
	var title:=LineEdit.new()
	title.placeholder_text="Yeni kuralın adı (ör. Alkol yasak)"
	title.max_length=80
	body.add_child(title)
	var kind:=OptionButton.new()
	for label in ["Alkol tüketimi — tanıklı içme","Sokağa çıkma — saat aralığı","Özel kural — yalnız ilan ve kayıt","Şiddet — gerçekleşen vuruş","Hırsızlık — izinsiz kitap alma","Oruç — saat aralığında yemek"]: kind.add_item(label)
	body.add_child(kind)
	var times:=HBoxContainer.new()
	body.add_child(times)
	panel.text(times,"Başlangıç saati")
	var start:=SpinBox.new()
	start.max_value=23; start.value=21
	times.add_child(start)
	panel.text(times,"Bitiş saati")
	var finish:=SpinBox.new()
	finish.max_value=23; finish.value=6
	times.add_child(finish)
	var food:=OptionButton.new()
	for label in ["Tüm yiyecekler","Yalnız ekmek","Yalnız pişmiş et","Yalnız pişmiş balık"]: food.add_item(label)
	body.add_child(food)
	food.visible=false
	times.visible=false
	kind.item_selected.connect(func(index): times.visible=index in [1,5]; food.visible=index==5)
	panel.button(body,"Kuralı ilan et",func(): panel.perform(func(): return doctrine.rule(title.text,["alcohol","curfew","custom","violence","theft","fasting"][kind.selected],true,int(start.value),int(finish.value),"",["","food.bread","food.cooked_meat","food.cooked_fish"][food.selected] if kind.selected==5 else "")))
	panel.text(body,"Özel metinler yalnız ilandır. Şiddet, kitap hırsızlığı ve tüketim gerçekleşince tanık aranır. Oruç seçilen saatlerde yiyecekleri kapsar; su serbesttir. Başlangıç dahil, bitiş hariçtir.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for identifier in doctrine.data().rules:
		var rule: Dictionary=doctrine.data().rules[identifier]
		body.add_child(HSeparator.new())
		var toggle:=CheckBox.new()
		toggle.text=str(rule.title)+(" · %02d:00–%02d:00" % [rule.start,rule.finish] if rule.kind in ["curfew","fasting"] else "")+doctrine.filter_caption(str(rule.get("item_filter","")))
		toggle.button_pressed=rule.enabled
		body.add_child(toggle)
		toggle.toggled.connect(func(enabled): panel.perform(func(): return doctrine.rule(rule.title,rule.kind,enabled,int(rule.start),int(rule.finish),identifier,str(rule.get("item_filter","")))))
		var edit:=HBoxContainer.new()
		body.add_child(edit)
		var revised:=LineEdit.new(); revised.text=rule.title; revised.max_length=80; revised.size_flags_horizontal=Control.SIZE_EXPAND_FILL; edit.add_child(revised)
		var own_start:=SpinBox.new(); own_start.max_value=23; own_start.value=rule.start; own_start.tooltip_text="Başlangıç saati"; edit.add_child(own_start)
		var own_finish:=SpinBox.new(); own_finish.max_value=23; own_finish.value=rule.finish; own_finish.tooltip_text="Bitiş saati"; edit.add_child(own_finish)
		own_start.visible=rule.kind in ["curfew","fasting"]; own_finish.visible=own_start.visible
		var own_food:=OptionButton.new()
		for label in ["Tüm yiyecekler","Yalnız ekmek","Yalnız pişmiş et","Yalnız pişmiş balık"]: own_food.add_item(label)
		own_food.select(maxi(0,["","food.bread","food.cooked_meat","food.cooked_fish"].find(str(rule.get("item_filter","")))))
		own_food.visible=rule.kind=="fasting"; body.add_child(own_food)
		panel.button(edit,"Güncelle",func(): panel.perform(func(): return doctrine.rule(revised.text,rule.kind,rule.enabled,int(own_start.value),int(own_finish.value),identifier,["","food.bread","food.cooked_meat","food.cooked_fish"][own_food.selected] if rule.kind=="fasting" else "")))
		var people:=OptionButton.new()
		var ids:Array=[]
		for person in panel.life.game.villagers:
			if doctrine.known(person) and not person.data.get("dead",false): people.add_item(str(person.data.name)); ids.append(int(person.data.id))
		body.add_child(people)
		var reason:=LineEdit.new(); reason.placeholder_text="İstisna gerekçesi (ör. gece şifacısı)"; reason.max_length=120; body.add_child(reason)
		panel.button(body,"Gerekçeli istisna tanı",func():
			if not ids.is_empty(): panel.perform(func(): return doctrine.exception(identifier,ids[people.selected],reason.text)))
		for uid in rule.exceptions:
			panel.button(body,person_name(panel.life,uid)+" · "+str(rule.exceptions[uid])+" · İstisnayı kaldır",func(): panel.perform(func(): return doctrine.revoke_exception(identifier,uid)))

static func people(panel) -> void:
	var life=panel.life
	var doctrine=life.doctrine
	var body=panel.body
	var greeting:=LineEdit.new(); greeting.text=doctrine.data().greeting; greeting.max_length=60; body.add_child(greeting)
	panel.button(body,"Topluluk selamını kaydet",func(): panel.perform(func(): return doctrine.set_greeting(greeting.text)))
	panel.button(body,"Kıyafet ve simge tasarımı",func(): panel.open_page("community"))
	panel.button(body,"Diyalog atölyesi",func(): life.close(); life.dialogue.open_editor())
	for person in life.game.villagers:
		if not doctrine.known(person) or person.data.get("dead",false): continue
		body.add_child(HSeparator.new())
		panel.text(body,str(person.data.name)+" · "+str(person.data.job))
		for status in life.requests.status_details(person.data):
			var row:=HBoxContainer.new(); body.add_child(row)
			var icon:=TextureRect.new(); icon.texture=preload("res://scripts/life/StatusEffectsIcons.gd").texture(status.id); icon.custom_minimum_size=Vector2(24,24); icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; row.add_child(icon)
			panel.text(row,"%s · %s · Şiddet %d — %s" % [status.name,status.duration_text,status.severity,status.description]).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var near:bool=doctrine.nearby(person)
		var clue=panel.button(body,"Keşif ipucu sor",func(): panel.perform(func(): return life.exploration.ask_clue(int(person.data.id))))
		clue.disabled=not near; clue.tooltip_text="Yüz yüze ve en az 45 güven gerekir."
		if not person.data.get("follower",false): continue
		var row:=HFlowContainer.new(); body.add_child(row)
		for role in doctrine.ROLES:
			var button=panel.button(row,doctrine.ROLES[role],func(): panel.perform(func(): return doctrine.assign(int(person.data.id),role)))
			button.disabled=not near; button.tooltip_text="Görevi yüz yüze ver."
		panel.button(row,"Aidiyeti gizle / göster",func(): panel.perform(func(): return doctrine.conceal(int(person.data.id),person.data.get("uniform_mode","")!="hidden")))
		var entry:Dictionary=doctrine.data().delegates.get(str(person.data.uid),{})
		if not entry.is_empty(): panel.text(body,"Nüfuz %d · %s" % [entry.influence,entry.report]).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
