extends RefCounted

var panel
var life
var selections: Dictionary = {}

func setup(owner_panel) -> void:
	panel = owner_panel
	life = panel.life

func row() -> HBoxContainer:
	var container := HBoxContainer.new()
	panel.body.add_child(container)
	return container

func choice(parent: Node, key: String, options: Dictionary) -> OptionButton:
	var control := OptionButton.new()
	var keys := options.keys()
	for identifier in keys: control.add_item(str(options[identifier]))
	if not selections.has(key) or selections[key] not in keys: selections[key] = keys[0]
	control.select(keys.find(selections[key]))
	control.item_selected.connect(func(index): selections[key] = keys[index])
	parent.add_child(control)
	return control

func draw(page: String) -> void:
	life.community.initialize()
	match page:
		"community": equipment()
		"gatherings": gatherings()
		"settlement": settlement()
		"housing": housing()

func equipment() -> void:
	panel.text(panel.body,"Ekipman kendi evinde kurulur. Kıyafet için önce tarikatını kur.")
	for kind in life.community.EQUIPMENT:
		panel.button(panel.body,{"megaphone":"Megafon","microphone":"Mikrofon standı","speaker":"Kapı hoparlörü / amfi","workshop":"Terzi tezgâhı"}[kind]+" · %d altın" % life.community.EQUIPMENT[kind],func(): panel.perform(func(): return life.community.install(kind)))
	for slot in ["door","courtyard","street"]:
		panel.button(panel.body,"Ek hoparlör · "+{"door":"Kapı","courtyard":"Avlu","street":"Sokak"}[slot]+" · 20 altın",func(): panel.perform(func(): return life.broadcast_network.install(slot)))
	var design_row := row()
	choice(design_row,"style",{"robe":"Cübbe","robe_trousers":"Cübbe / şalvar"})
	choice(design_row,"primary",{"bordeaux":"Bordo","green":"Yeşil","blue":"Mavi","black":"Siyah","cream":"Krem"})
	choice(design_row,"secondary",{"gold":"Altın kuşak","cream":"Krem kuşak","black":"Siyah kuşak"})
	choice(design_row,"emblem",{"star":"Yıldız","circle":"Halka","sun":"Güneş"})
	panel.button(panel.body,"Kıyafet tasarımını kaydet",func(): panel.perform(func(): return life.community.design(selections.style,selections.primary,selections.secondary,selections.emblem)))
	var hats := row()
	choice(hats,"headwear",{"none":"Başlıksız","cap":"Takke","hood":"Kapüşon"})
	panel.button(hats,"Başlığı kaydet",func(): panel.perform(func(): return life.tailoring.headwear(selections.headwear)))
	panel.text(panel.body,"Hazır kıyafet: %d · Mevcut kıyafetleri müritlerine verebilirsin." % life.community.data().uniform_stock)
	for person in life.game.villagers:
		if not person.data.get("follower",false) or person.data.get("dead",false): continue
		var identifier := int(person.data.id)
		var member_row := row()
		panel.text(member_row,person.data.name)
		panel.button(member_row,"Kıyafet ver",func(): panel.perform(func(): return life.community.distribute(identifier)))

func gatherings() -> void:
	panel.text(panel.body,"VAAZ / SOHBET · Şimdi konuşmak için aşağıdaki metin ve ses seçimini kullan. İleri bir saat için toplantı planla.")
	panel.text(panel.body,"Plan kimseye otomatik duyurulmaz. Haberci ya da seni gerçekten duyan dinleyiciler üzerinden haber yayılır.")
	var venues := {"square":"Köy meydanı"}
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if life.gatherings.venue_valid(identifier): venues[identifier] = property.name
	var options := row()
	choice(options,"venue",venues)
	choice(options,"kind",{"sohbet":"Sohbet","vaaz":"Vaaz","zikir":"Zikir","ayin":"Ayin toplantısı"})
	var time := LineEdit.new()
	time.text = "21:00"
	time.custom_minimum_size.x = 85
	options.add_child(time)
	var days := SpinBox.new()
	days.max_value = 7
	days.value = 1
	options.add_child(days)
	panel.text(options,"gün sonra")
	var repeat := CheckBox.new()
	repeat.text = "Tekrarla"
	options.add_child(repeat)
	choice(row(),"cadence",{"daily":"Her gün","weekdays":"Hafta içi","weekend":"Hafta sonu","friday":"Cuma"})
	panel.button(panel.body,"Toplantıyı planla",func(): panel.perform(func(): return schedule(time.text,int(days.value),repeat.button_pressed)))
	for identifier in life.state.data.meetings:
		var meeting: Dictionary = life.state.data.meetings[identifier]
		if not meeting.get("custom",false) or meeting.has("worship") or meeting.status not in ["scheduled","gathering"]: continue
		var venue_name: String = "Köy meydanı" if meeting.venue=="square" else str(life.state.data.properties.get(meeting.venue,{}).get("name","Toplantı yeri"))
		var when: int = int(meeting.starts_at)
		panel.text(panel.body,"%s · %s · Gün %d / %02d:%02d · %s" % [str(meeting.kind).capitalize(),venue_name,int(when/1440)+1,int(when%1440/60),when%60,"Planlandı" if meeting.status=="scheduled" else "Toplanılıyor"])
		panel.text(panel.body,"Haber ulaştı: %d kişi · Gelen: %d kişi" % [meeting.notified_ids.size(),meeting.attendee_ids.size()])
		if meeting.status == "scheduled":
			var actions := row()
			panel.button(actions,"Dinleyicilere duyur",func(): panel.perform(func(): return life.gatherings.announce_audience(identifier)))
			panel.button(actions,"Haberci · 2 altın",func(): panel.perform(func(): return life.messages.send(identifier)))
			panel.button(actions,"Seçili mekâna al / 1 saat ertele",func(): panel.perform(func(): return life.broadcast_network.update_meeting(identifier,selections.venue,maxf(life.state.now()+60,float(meeting.starts_at)+60))))
			panel.button(actions,"İptal et",func(): panel.perform(func(): return life.messages.cancel(identifier)))

	panel.text(panel.body,"Evde oturarak yayın: cihaz kur, metni yaz, yayın türünü seç.")
	var sermon := TextEdit.new()
	sermon.custom_minimum_size = Vector2(700,85)
	sermon.placeholder_text = "Vaaz metni (en fazla 450 karakter)"
	panel.body.add_child(sermon)
	var audio := row()
	choice(audio,"audio",{"normal":"Normal ses","megaphone":"Megafon","speaker":"Mikrofon / kapı hoparlörü"})
	var volume := SpinBox.new()
	volume.max_value = 100
	volume.value = 50
	audio.add_child(volume)
	panel.button(audio,"Vaazı yayınla",func():
		var outcome: Dictionary = life.community.broadcast(sermon.text,selections.audio,int(volume.value))
		panel.notice.text = outcome.reason
		if outcome.ok: life.close(); life.game._toast(outcome.reason))
	for index in range(life.community.data().complaints.size()):
		var complaint: Dictionary = life.community.data().complaints[index]
		if complaint.resolved: continue
		panel.text(panel.body,complaint.text)
		var response := row()
		for entry in [["lower","Sesi kıs"],["stop","Kapat"],["apologize","Özür dile"],["ignore","Devam et"]]:
			panel.button(response,entry[1],func(): panel.perform(func(): return life.community.respond(index,entry[0])))

func settlement() -> void:
	panel.button(panel.body,"Yerleşim ekonomisini etkinleştir",func(): panel.perform(life.community.enable))
	life.settlement.load_config()
	panel.text(panel.body,"Kaynaklar: "+str(life.settlement.config.get("resources",{}).get(life.state.data.region_id,[])))
	panel.button(panel.body,"Gezgin kumaşçıyı göster (1510,1045)",func(): life.settlement.supply_shop(); panel.open_page("shops"))
	var kinds := {}
	for kind in life.settlement.config.get("businesses",{}): kinds[kind] = life.settlement.config.businesses[kind].name
	if kinds.is_empty(): return
	for shop_id in life.workplace_staff.data().shops:
		var staff_record: Dictionary = life.workplace_staff.data().shops[shop_id]
		if str(staff_record.region)!=str(life.state.data.region_id): continue
		panel.text(panel.body,str(life.catalog.entries.get(shop_id,{}).get("name",shop_id)))
		panel.text(panel.body,life.workplace_staff.describe(shop_id))
	choice(row(),"business",kinds)
	for person in life.game.villagers:
		if person.data.get("dead",false) or not life.requests.known(person): continue
		var identifier := int(person.data.id)
		panel.text(panel.body,"%s · %s · %d altın" % [person.data.name,person.data.get("employment",""),person.data.money])
		var actions := row()
		panel.button(actions,"Sermaye yardımı (üstteki miktar)",func(): panel.perform(func(): return life.settlement.fund(identifier,int(panel.amount.value))))
		panel.button(actions,"İş kurmayı teklif et",func(): panel.perform(func(): return life.settlement.propose(life.state.data.region_id,identifier,selections.business)))
		for memory in person.data.get("community_memories",[]): panel.text(panel.body,"  "+memory.text)
	for business in life.state.data.businesses.values():
		if str(business.get("region",""))!=str(life.state.data.region_id): continue
		var owner: Dictionary = life.regions.profile(str(business.region),int(business.get("owner",-1)))
		var uid: String = str(owner.get("uid",""))
		var knows_owner: bool = not uid.is_empty() and life.state.data.known_people.get(uid,false)
		var label: String = str(business.definition.name) if knows_owner else "Tanımadığın işletmecinin dükkânı"
		panel.text(panel.body,label+" · "+str(business.status))

func housing() -> void:
	panel.text(panel.body,"GÖÇ / YERLEŞİM · Köye gelen ziyaretçilere boş kiralık konut bulma ekranı. Dergâh ve ibadethaneler konut değildir.")
	panel.text(panel.body,"Ziyaretçi davet et; yerleşebilmesi için köyde boş, yaşanabilir ve kiraya açık bir ev gerekir. Kira ilanı yalnız sahip olduğun mülklerde açılır.")
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if property.region != life.state.data.region_id or -1 not in property.owners or property.get("building_kind","house") != "house": continue
		panel.text(panel.body,property.name+" · inşaat: "+("tamamlandı" if property.built else str(property.get("build_stage","başlamadı"))))
		var actions := row()
		panel.button(actions,"Temel eşya · 9 altın",func(): panel.perform(func(): return life.housing.furnish(identifier)))
		panel.button(actions,"Kiraya aç / kapat",func(): property.for_rent = not property.get("for_rent",false); panel.render())
		panel.text(panel.body,"Kira ilanı: "+("açık" if property.get("for_rent",false) else "kapalı"))
		if not property.built:
			panel.button(actions,"Şantiye başlat · 8 altın işçilik",func(): panel.perform(func(): return life.construction.start(identifier,-1)))
			panel.button(actions,"Odun / taş teslim et",func(): panel.perform(func(): return life.construction.deliver(identifier)))
		if property.has("construction"): panel.text(panel.body,str(property.construction.status))
	panel.button(panel.body,"İş arayan ziyaretçi davet et",func(): panel.perform(func(): return life.population.invite("Terzi")))
	panel.button(panel.body,"İki kişilik aile davet et",func(): panel.perform(func(): return life.population.invite("Marangoz",2)))
	for identifier in life.population.data().visitors:
		var visitor: Dictionary = life.population.data().visitors[identifier]
		var status: String = {"visiting":"Ziyaretçi","resident":"Yerleşti","settled":"Yerleşti","departed":"Ayrıldı"}.get(str(visitor.status),"Bekliyor")
		if not str(visitor.get("building_site","")).is_empty():
			var site: Dictionary = life.state.data.properties.get(str(visitor.building_site),{})
			status += " · Ev: "+("tamamlandı" if site.get("built",false) else "aşama %d/4 · %s" % [int(site.get("build_stage",0)),str(site.get("construction",{}).get("status","şantiye bekliyor"))])
			if site.has("construction") and not site.get("built",false):
				var job: Dictionary = site.construction
				status += " · Depo %d odun / %d taş · Göçmen bütçesi %d altın" % [int(job.get("wood",0)),int(job.get("stone",0)),int(visitor.get("money",0))]
		panel.text(panel.body,str(visitor.name)+" · "+status+" · "+str(visitor.get("reason","")))
		if visitor.status != "visiting": continue
		for home in life.state.data.properties:
			var property: Dictionary = life.state.data.properties[home]
			if property.region == life.state.data.region_id and property.built and property.residents.is_empty() and property.get("building_kind","house")=="house" and property.get("for_rent",false):
				panel.button(panel.body,"Yerleştir: "+property.name,func(): panel.perform(func(): return life.population.admit(identifier,home)))
	panel.text(panel.body,"Aile göçü: iş/görev sürüyorsa reddedilir. Hedefte boş ev ve kira gerekir.")
	var shown: Array = []
	for person in life.game.villagers:
		var family: String = person.data.get("household_id","")
		if family.is_empty() or family in shown or person.data.get("dead",false) or not life.requests.known(person): continue
		shown.append(family)
		var source: String = life.state.data.region_id
		var destination := "sile" if source == "karakuyu" else "karakuyu"
		panel.button(panel.body,str(person.data.name)+" ailesi → "+destination,func(): panel.perform(func(): return life.households.migrate(family,source,destination)))
	for group in life.community.data().get("groups",{}).values():
		var familiar: bool = false
		for uid in group.get("members",[]):
			if life.state.data.known_people.get(str(uid),false):
				familiar = true
				break
		if familiar:
			panel.text(panel.body,str(group.name)+" · "+str(group.members.size())+" üye · "+str(group.priority))

func schedule(clock: String, days: int, repeat: bool) -> Dictionary:
	var outcome: Dictionary = life.community.schedule(clock,days,selections.kind,selections.venue,repeat)
	if outcome.ok and repeat:
		var choices := {"daily":[0,1,2,3,4,5,6],"weekdays":[0,1,2,3,4],"weekend":[5,6],"friday":[4]}
		life.broadcast_network.weekdays(outcome.id,choices.get(selections.get("cadence","daily"),[0,1,2,3,4,5,6]))
	return outcome
