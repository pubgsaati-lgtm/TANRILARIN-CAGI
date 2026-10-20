extends RefCounted

func inventory(panel) -> void:
	var life = panel.life
	panel.text(panel.body,"FİZİKSEL KİTAPLAR")
	for book in life.game.books:
		if int(book.get("copies",0))>0:
			panel.button(panel.body,"Nüshayı çantaya al: "+str(book.title),func(): panel.perform(func(): return life.library.mint(int(book.id))))
	for identifier in life.library.copies_at("bag"):
		var copy: Dictionary = life.library.data().copies[identifier]
		panel.button(panel.body,"Oku: "+str(copy.title)+(" · Ödünç" if copy.borrowed else ""),func(): panel.open_page("reader",{"copy":identifier}))
	if life.game.inside_home and life.game.v07_home.seated:
		panel.button(panel.body,"Oturarak dinlen · 30 dk",func(): panel.perform(func(): return life.library.rest(30)))

func shelf(panel) -> void:
	var life = panel.life
	var shelf: String = str(panel.context.get("shelf",""))
	if not life.library.nearby_shelf(shelf):
		panel.text(panel.body,"Kitaplığa yaklaş.")
		return
	panel.text(panel.body,"Bu kitaplık · %d / 50 nüsha" % life.library.shelf_count(life.home_id,shelf))
	for identifier in life.library.copies_at(life.home_id,shelf):
		var copy: Dictionary = life.library.data().copies[identifier]
		panel.text(panel.body,str(copy.title))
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
		panel.text(panel.body,"Odayı bilen kişi sayısı: %d · Yetkili mürit: %d" % [room.known_by.size(),room.secret_access.size()])
		for person in life.game.villagers:
			if not life.requests.known(person) or not person.data.get("follower",false): continue
			var allowed: bool = person.data.uid in room.secret_access
			panel.button(panel.body,str(person.data.name)+(" · İzni kaldır" if allowed else " · Erişim ver"),func(): panel.perform(func(): return life.hidden_rooms.authorize(int(person.data.id),not allowed)))

func reader(panel) -> void:
	var life = panel.life
	var identifier: String = panel.context.get("copy","")
	var copy: Dictionary = life.library.data().copies.get(identifier,{})
	if copy.is_empty() or copy.room!="bag":
		panel.text(panel.body,"Kitap çantanda değil.")
		return
	var page := clampi(int(life.library.data().pages.get(identifier,0)),0,maxi(0,copy.pages.size()-1))
	panel.text(panel.body,str(copy.title)+" · Sayfa %d / %d" % [page+1,copy.pages.size()])
	var text := RichTextLabel.new()
	text.bbcode_enabled = false
	text.text = str(copy.pages[page]) if not copy.pages.is_empty() else ""
	text.custom_minimum_size = Vector2(600,280)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.body.add_child(text)
	panel.button(panel.body,"Bu sayfayı oku · 5 dk",func(): panel.perform(func(): return life.library.read_page(identifier,page)))
	if page>0: panel.button(panel.body,"Önceki sayfa",func(): life.library.data().pages[identifier] = page-1; panel.render())
	if page+1<copy.pages.size(): panel.button(panel.body,"Sonraki sayfa",func(): life.library.data().pages[identifier] = page+1; panel.render())

func research(panel) -> void:
	var life = panel.life
	panel.text(panel.body,"Araştırma · Kitap çantanda, ayin masası yakında olmalı. Her çalışma en fazla 5 saat.")
	panel.button(panel.body,"Kitaplardan yeni ipucu ara · 60 dk",func(): panel.perform(func(): return life.arcane.experiment()))
	for identifier in life.arcane.data().hints:
		if not life.arcane.definitions.has(identifier): continue
		var entry: Dictionary = life.arcane.definitions[identifier]
		var learned: bool = identifier in life.arcane.data().learned
		panel.text(panel.body,"%s · %s · %d / %d dk" % [entry.name,"Öğrenildi" if learned else "Araştırılıyor",int(life.arcane.data().progress.get(identifier,0)),int(entry.minutes)])
		panel.text(panel.body,"Çalışma: 2 mum · Gerekli bilgi: %d · Kullanım: %d mana, %d mum · En fazla %d hedef" % [entry.required,entry.mana,entry.wax,entry.limit])
		if not learned: panel.button(panel.body,"Çalış · 5 saat: "+str(entry.name),func(): panel.perform(func(): return life.arcane.study(identifier,300)))
		else:
			for person in life.game.villagers:
				if life.requests.known(person) and life.requests.nearby(person):
					panel.button(panel.body,str(entry.name)+" → "+str(person.data.name),func(): panel.confirmed(str(entry.name)+" uygula",func(): return life.arcane.cast(identifier,int(person.data.id))))
