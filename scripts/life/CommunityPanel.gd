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
	panel.button(panel.body,"Takım üret · üstteki adet · 2 kumaş + 1 boya/takım",func(): panel.perform(func(): return life.community.produce(int(panel.amount.value))))
	panel.text(panel.body,"Hazır takım: %d · Üretim: %s" % [life.community.data().uniform_stock,str(life.community.data().production)])
	var roles := row()
	choice(roles,"role",{"tailor":"Terzi sorumlusu","cook":"Aşçı sorumlusu","messenger":"Haberci","host":"Toplantı sorumlusu","":"Görevsiz"})
	for person in life.game.villagers:
		if not person.data.get("follower",false) or person.data.get("dead",false): continue
		var identifier := int(person.data.id)
		var member_row := row()
		panel.text(member_row,person.data.name)
		panel.button(member_row,"Kıyafet ver",func(): panel.perform(func(): return life.community.distribute(identifier)))
		panel.button(member_row,"Görev ata",func(): panel.perform(func(): return life.community.assign(identifier,selections.role)))

func gatherings() -> void:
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
		if not meeting.get("custom",false): continue
		panel.text(panel.body,"%s · %s · %s · %d katılımcı" % [meeting.kind,meeting.venue,meeting.status,meeting.attendee_ids.size()])
		if meeting.status == "scheduled":
			var actions := row()
			panel.button(actions,"Dinleyicilere duyur",func(): panel.perform(func(): return life.gatherings.announce_audience(identifier)))
			panel.button(actions,"Haberci · 2 altın",func(): panel.perform(func(): return life.messages.send(identifier)))
			panel.button(actions,"Seçili mekâna al / 1 saat ertele",func(): panel.perform(func(): return life.broadcast_network.update_meeting(identifier,selections.venue,maxf(life.state.now()+60,float(meeting.starts_at)+60))))
			panel.button(actions,"İptal et",func(): panel.perform(func(): return life.messages.cancel(identifier)))
		for person_id in meeting.decisions: panel.text(panel.body,"Kişi "+person_id+": "+meeting.decisions[person_id])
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
	var region: String = str(life.state.data.region_id)
	var resident_count: int = life.game.villagers.size()
	var capacity: Dictionary = life.population.living_capacity(region)
	var living: int = int(capacity.zones)
	panel.text(panel.body,"KÖY GÖÇ TESTİ · %d / 32 sakin · %d Living alanı · %d geçerli boş ev arsası · %d bekleyen aile" % [resident_count,living,int(capacity.free_plots),life.population.active_visitors()])
	var job_openings: Dictionary = life.population.open_job_slots(region)
	panel.text(panel.body,"İŞ KADROLARI · Marangoz %d · Çiftçi %d · Terzi %d · Tüccar %d" % [int(job_openings.get("Marangoz",0)),int(job_openings.get("Çiftçi",0)),int(job_openings.get("Terzi",0)),int(job_openings.get("Tüccar",0))])
	var available_workers: int = 0
	for worker in life.regions.people(region):
		if not bool(worker.get("dead",false)) and (worker.get("job","")=="Marangoz" or worker.get("employment","")=="unemployed"):
			available_workers += 1
	panel.text(panel.body,"İNŞAAT · %d uygun işçi · Kaynak deposunda %d odun / %d taş · Göçmen evi: 8 altın işçilik + aşamalarda 12 altın malzeme ve 4×6 oyun saati." % [available_workers,life.supply.available(region,"forest"),life.supply.available(region,"stone")])
	panel.text(panel.body,"Yerleşen NPC ancak boş meslek kadrosu varsa çalışır; kadro doluysa iş arar, boşaldığında günlük simülasyonda başvurur.")
	panel.text(panel.body,"Göç takvimi: ilk ziyaretçi oyun zamanı ilerleyince gelir; otomatik yeni davet en fazla günde 1. Ev arama otomatik olarak hemen yapılmaz. İnşaat 4 aşama × en az 6 oyun saati; işçi ve malzeme gerek.")
	if living==0:
		panel.text(panel.body,"Yeni ev için: Harita Studio → LIVING BÖLGESİ ÇİZ → LIVING KAYDET. Living yoksa yeni ev inşa edilmez; uygun boş ev varsa göçmen kiralayabilir.")
	elif int(capacity.free_plots)==0:
		panel.text(panel.body,"Living kutuları kayıtlı; fakat yol, bina, mezarlık, bölge veya küçük boyut nedeniyle inşaat için uygun arsa yok.")
	else:
		var candidate: Vector2 = life.population._find_residential_plot(region)
		panel.text(panel.body,"Yeni ev için arsa: "+("ŞU AN UYGUN DEĞİL. Living alanını genişlet veya yol ve evlerden uzaklaştır." if candidate.x<0 else "UYGUN · (%d, %d)" % [int(candidate.x),int(candidate.y)]))
	panel.button(panel.body,"TEST · Bir göçmen aile çağır",func(): panel.perform(func(): return life.population.invite("Marangoz",2)))
	panel.button(panel.body,"Dış mahalle parsellerini aç · 30 altın",func(): panel.perform(life.housing.expand))
	var kinds := {}
	for kind in life.housing.TYPES: kinds[kind] = life.housing.TYPES[kind].name
	choice(row(),"building",kinds)
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if property.region != life.state.data.region_id or -1 not in property.owners: continue
		panel.text(panel.body,property.name+" · inşaat: "+("tamamlandı" if property.built else str(property.get("build_stage","başlamadı"))))
		var actions := row()
		panel.button(actions,"Tür değiştir",func(): panel.perform(func(): return life.housing.convert(identifier,selections.building)))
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
		var status: String = str(visitor.status)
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
			if property.region == life.state.data.region_id and property.built and property.residents.is_empty():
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
