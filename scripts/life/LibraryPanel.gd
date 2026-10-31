extends RefCounted

func paragraph(panel, caption: String) -> Label:
	var label: Label = panel.text(panel.body,caption)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font",preload("res://assets/fonts/SourceSans3.tres"))
	label.add_theme_font_size_override("font_size",18)
	return label

func inventory(panel) -> void:
	var life = panel.life
	if life.get("alchemy")!=null: panel.button(panel.body,"Şifacılık · İlaç hazırla / uygula",func(): panel.open_page("alchemy"))
	paragraph(panel,"FİZİKSEL KİTAPLAR")
	for book in life.game.books:
		if int(book.get("copies",0))>0:
			panel.button(panel.body,"Nüshayı çantaya al: "+str(book.title),func(): panel.perform(func(): return life.library.mint(int(book.id))))
	for identifier in life.library.copies_at("bag"):
		var copy: Dictionary = life.library.data().copies[identifier]
		panel.button(panel.body,"Oku: "+str(copy.title)+(" · Ödünç" if copy.borrowed else ""),func(): panel.open_page("reader",{"copy":identifier}))
	if life.game.inside_home and life.game.v07_home.seated:
		panel.button(panel.body,"Kitap yaz · B",func(): life.close(); life.game._open_v07(0))
		panel.button(panel.body,"Oturarak dinlen · 30 dk",func(): panel.perform(func(): return life.library.rest(30)))

func shelf(panel) -> void:
	var life = panel.life
	var shelf: String = str(panel.context.get("shelf",""))
	if not life.library.nearby_shelf(shelf):
		paragraph(panel,"Kitaplığa yaklaş.")
		return
	paragraph(panel,"Bu kitaplık · %d / 50 nüsha" % life.library.shelf_count(life.home_id,shelf))
	for identifier in life.library.copies_at(life.home_id,shelf):
		var copy: Dictionary = life.library.data().copies[identifier]
		paragraph(panel,str(copy.title))
		if copy.has("loan"):
			paragraph(panel,"Bir ziyaretçi için ayrıldı; raftan almaya geliyor.")
			continue
		panel.button(panel.body,"Al / ödünç al",func(): panel.perform(func(): return life.library.take(identifier)))
		if -1 not in life.state.data.properties[life.home_id].owners:
			panel.button(panel.body,"İzinsiz al",func(): panel.confirmed("Kitabı izinsiz al",func(): return life.library.take(identifier,true)))
	for identifier in life.library.copies_at("bag"):
		var copy: Dictionary = life.library.data().copies[identifier]
		panel.button(panel.body,"Rafa koy / iade et: "+str(copy.title),func(): panel.perform(func(): return life.library.deposit(identifier,shelf)))
	inventory(panel)
	panel.button(panel.body,"Gizli ayin odası inşa et · 40 altın / 12 odun / 8 taş / 3 saat",func(): panel.confirmed("Gizli oda inşası",func(): return life.hidden_rooms.build(shelf)))
	panel.button(panel.body,"Kitaplık arkasındaki geçidi aç",func():
		var outcome: Dictionary = life.hidden_rooms.traverse(shelf)
		if not outcome.ok: panel.notice.text = outcome.reason)
	var room: Dictionary = life.state.data.properties.get(life.hidden_rooms.parent()+".ritual",{})
	if not room.is_empty():
		paragraph(panel,"Odayı bilen kişi sayısı: %d · Yetkili mürit: %d" % [room.known_by.size(),room.secret_access.size()])
		for person in life.game.villagers:
			if not life.requests.known(person) or not person.data.get("follower",false): continue
			var allowed: bool = person.data.uid in room.secret_access
			panel.button(panel.body,str(person.data.name)+(" · İzni kaldır" if allowed else " · Erişim ver"),func(): panel.perform(func(): return life.hidden_rooms.authorize(int(person.data.id),not allowed)))

func reader(panel) -> void:
	var life = panel.life
	var identifier: String = panel.context.get("copy","")
	var copy: Dictionary = life.library.data().copies.get(identifier,{})
	if copy.is_empty() or copy.room!="bag":
		paragraph(panel,"Kitap çantanda değil.")
		return
	var page := clampi(int(life.library.data().pages.get(identifier,0)),0,maxi(0,copy.pages.size()-1))
	paragraph(panel,str(copy.title)+" · Sayfa %d / %d" % [page+1,copy.pages.size()])
	var text := RichTextLabel.new()
	text.bbcode_enabled = false
	text.add_theme_font_override("normal_font",preload("res://assets/fonts/SourceSans3.tres"))
	text.add_theme_font_size_override("normal_font_size",20)
	text.text = str(copy.pages[page]) if not copy.pages.is_empty() else ""
	text.custom_minimum_size = Vector2(600,280)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.body.add_child(text)
	panel.button(panel.body,"Bu sayfayı oku · 5 dk",func(): panel.perform(func(): return life.library.read_page(identifier,page)))
	if page>0: panel.button(panel.body,"Önceki sayfa",func(): life.library.data().pages[identifier] = page-1; panel.render())
	if page+1<copy.pages.size(): panel.button(panel.body,"Sonraki sayfa",func(): life.library.data().pages[identifier] = page+1; panel.render())

func research(panel) -> void:
	var life = panel.life
	if life.get("knowledge")!=null:
		paragraph(panel,"ÖĞRENME · Babandan kalan Şifa Notları temel uygulamayı; Otlar ve Merhemler ilaç hazırlamayı öğretir.")
		paragraph(panel,"İleri çalışma: temel şifa + öğretici + konu bilgisi + çantada kitap + evde çalışma masası + 1 mum.")
		for person in life.game.villagers:
			if not life.requests.known(person) or not life.requests.nearby(person): continue
			for subject in ["faith","magic"]:
				if int(person.data.get("education",{}).get(subject,0))>=20:
					panel.button(panel.body,str(person.data.name)+" · "+("İnanç" if subject=="faith" else "Gizli ilimler")+" rehberliği · 30 dk",func(): panel.perform(func(): return life.knowledge.teacher(int(person.data.id),subject)))
		for identifier in life.knowledge.STUDIES:
			var study: Dictionary = life.knowledge.STUDIES[identifier]
			if life.knowledge.knows(identifier): continue
			if not life.knowledge.data().teachers.has(study.subject): continue
			paragraph(panel,"%s · Bilgi %d · %d / %d dk" % [study.name,study.required,int(life.knowledge.data().progress.get(identifier,0)),study.minutes])
			panel.button(panel.body,"Çalış: "+str(study.name)+" · 60 dk / 1 mum",func(): panel.perform(func(): return life.knowledge.study(identifier,60)))
	paragraph(panel,"Araştırma · Kitap çantanda, ayin masası yakında olmalı. Her çalışma en fazla 5 saat.")
	panel.button(panel.body,"Kitaplardan yeni ipucu ara · 60 dk",func(): panel.perform(func(): return life.arcane.experiment()))
	for identifier in life.arcane.data().hints:
		if not life.arcane.definitions.has(identifier): continue
		var entry: Dictionary = life.arcane.definitions[identifier]
		var learned: bool = identifier in life.arcane.data().learned
		paragraph(panel,"%s · %s · %d / %d dk" % [entry.name,"Öğrenildi" if learned else "Araştırılıyor",int(life.arcane.data().progress.get(identifier,0)),int(entry.minutes)])
		paragraph(panel,"Çalışma: 2 mum · Gerekli bilgi: %d · Kullanım: %d mana, %d mum · En fazla %d hedef" % [entry.required,entry.mana,entry.wax,entry.limit])
		if not learned: panel.button(panel.body,"Çalış · 5 saat: "+str(entry.name),func(): panel.perform(func(): return life.arcane.study(identifier,300)))
		else:
			for person in life.game.villagers:
				if life.requests.known(person) and life.requests.nearby(person):
					panel.button(panel.body,str(entry.name)+" → "+str(person.data.name),func(): panel.confirmed(str(entry.name)+" uygula",func(): return life.arcane.cast(identifier,int(person.data.id))))

func alchemy(panel) -> void:
	var life = panel.life
	paragraph(panel,"ŞİFACILIK · Doğaüstü güç gerektirmeyen bakım")
	paragraph(panel,"Otları ormanda topla veya aktardan al. Evde masaya yaklaş; malzemeler ve hazırlık süresi tüketilir.")
	if life.alchemy.data().recipes.is_empty():
		paragraph(panel,"Önce babandan kalan Otlar ve Merhemler kitabının bütün sayfalarını oku.")
		return
	for identifier in life.alchemy.data().recipes:
		var recipe: Dictionary = life.alchemy.RECIPES[identifier]
		paragraph(panel,"%s · Çantada %d · %d ot + 1 su · %d dakika" % [recipe.name,life.alchemy.count(identifier),recipe.costs["core.herb"],recipe.minutes])
		paragraph(panel,"%s şiddetini %d azaltır; her bakım bir ilaç tüketir." % ["Hastalık" if recipe.status=="illness" else "Yara",recipe.relief])
		panel.button(panel.body,"Hazırla: "+str(recipe.name),func(): panel.perform(func(): return life.alchemy.craft(identifier)))
		if life.alchemy.count(identifier)<1: continue
		if life.requests.has_status(life.exploration.data().player,recipe.status): panel.button(panel.body,"Kendine uygula",func(): panel.perform(func(): return life.alchemy.apply(identifier,-1)))
		for person in life.game.villagers:
			if not life.requests.known(person) or not life.requests.nearby(person) or not life.requests.has_status(person.data,recipe.status): continue
			panel.button(panel.body,str(recipe.name)+" → "+str(person.data.name),func(): panel.perform(func(): return life.alchemy.apply(identifier,int(person.data.id))))
