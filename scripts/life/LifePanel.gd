extends PanelContainer

const SKIN := preload("res://scripts/V08Skin.gd")
var life
var page := "inventory"
var context: Dictionary = {}
var body: VBoxContainer
var notice: Label
var amount: SpinBox
var confirm_key := ""
var target_search := ""
var target_filter := "all"
var selected_target: Dictionary = {}
var selected_actor := ""
var spell_search := ""
var spell_offset := 0
var community_ui = preload("res://scripts/life/CommunityPanel.gd").new()
const GROUPS := {
	"Karakter":[["inventory","Çanta"],["status","Durum"],["people","Tanıdıklar"],["lessons","Dersler / Kitaplık"],["alchemy","Şifacılık / Simya"]],
	"Topluluk":[["community","Kıyafet / Ekipman"],["gatherings","Vaaz / Takvim"],["meetings","Toplantı"],["stories","Sözler / Görevler"],["leadership","Liderlik / Halef"],["politics","Yorumlar / Gruplar"],["consequences","Kararların yankısı"],["history","Tarihçe"]],
	"Mülk":[["properties","Mülk"],["housing","Göç / Yerleşim"],["hauling","Taşıma / Tereke"]],
	"İnanç":[["faith_books","Kutsal / Dinî kitap"],["islam","İslam kaynakları"],["spells","Büyüler"],["doctrine","Öğreti / Yasaklar"],["targets","Hedef rehberi"],["operations","Operasyonlar"],["worship","İbadet / Meslek"]],
	"Dünya":[["seasonal","Sıcaklık / Hazırlık"],["mystery","Gizemler"],["regions","Köyler"],["shops","Alışveriş"],["settlement","İşyerleri"],["zones","Özel bölgeler"]]
}
var categories: VBoxContainer
var subnav: HFlowContainer
var heading: Label
var quantity_row: HBoxContainer
var selected_item := ""
var inventory_view = preload("res://scripts/life/InventoryView.gd").new()
var library_view = preload("res://scripts/life/LibraryPanel.gd").new()

func _ready() -> void:
	community_ui.setup(self)
	var panel_theme := Theme.new()
	panel_theme.default_font = preload("res://assets/fonts/SourceSans3.tres")
	panel_theme.default_font_size = 18
	theme = panel_theme
	position = Vector2(100,85)
	size = Vector2(1080,550)
	z_index = 60
	var style := SKIN.panel()
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel",style)
	var outer := VBoxContainer.new()
	add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	heading = text(header,"ÇANTA")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size",22)
	heading.add_theme_font_override("font",preload("res://assets/fonts/Cinzel.tres"))
	button(header,"Kapat · Esc",life.close)
	outer.add_child(HSeparator.new())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(columns)
	categories = VBoxContainer.new()
	categories.custom_minimum_size.x = 165
	categories.add_theme_constant_override("separation",12)
	columns.add_child(categories)
	for group in GROUPS:
		var category := button(categories,group,func(): open_page(GROUPS[group][0][0]))
		category.custom_minimum_size.y = 48
	columns.add_child(VSeparator.new())
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.custom_minimum_size.x = 720
	columns.add_child(main)
	subnav = HFlowContainer.new()
	subnav.add_theme_constant_override("h_separation",8)
	main.add_child(subnav)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quantity_row = row
	main.add_child(row)
	var amount_label: Label = text(row,"Adet / yardım miktarı:")
	amount_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	amount_label.clip_text = true
	amount_label.custom_minimum_size.x = 225
	amount = SpinBox.new()
	amount.min_value = 1
	amount.max_value = 10000
	amount.step = 1
	amount.value = 1
	amount.custom_minimum_size.x = 165
	row.add_child(amount)
	notice = Label.new()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.add_child(notice)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	main.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size.x = 700
	scroll.add_child(body)
	hide()

func refresh_navigation() -> void:
	var active := "Karakter"
	var title := page.capitalize()
	for group in GROUPS:
		for entry in GROUPS[group]:
			if entry[0]==page or (page=="faith_rule" and entry[0]=="faith_books"):
				active = group
				title = entry[1]
	for child in subnav.get_children():
		subnav.remove_child(child)
		child.queue_free()
	for entry in GROUPS[active]:
		var tab := button(subnav,entry[1],func(): open_page(entry[0]))
		tab.modulate = Color("efca83") if entry[0]==page else Color("a8aca9")
	for category in categories.get_children():
		category.modulate = Color("efca83") if category.text==active else Color("a8aca9")
	heading.text = "%s     ·     %d altın" % [title.to_upper(),life.game.coins]
	quantity_row.visible = page in ["shops","community","hauling","settlement","meetings"] or (page=="inventory" and life.game.inside_home)
	quantity_row.get_child(0).text = "Kaç saat sonra:" if page=="meetings" else "Adet / yardım miktarı:"

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			life.close()
			get_viewport().set_input_as_handled()

func open_page(next_page: String, payload: Dictionary = {}) -> void:
	page = next_page
	amount.max_value = 1000000 if page=="inventory" else 10000
	context = payload.duplicate()
	confirm_key = ""
	notice.text = ""
	show()
	render()

func text(parent: Node, caption: String) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if parent is VBoxContainer else Control.SIZE_SHRINK_BEGIN
	if parent is HBoxContainer:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = true
	label.add_theme_color_override("font_color",SKIN.CREAM)
	parent.add_child(label)
	return label

func button(parent: Node, caption: String, callback: Callable) -> Button:
	var control := Button.new()
	control.text = caption
	control.focus_mode = Control.FOCUS_ALL
	control.custom_minimum_size = Vector2(70,36)
	SKIN.button(control)
	control.add_theme_font_size_override("font_size",18)
	control.pressed.connect(callback)
	parent.add_child(control)
	return control

func perform(callback: Callable) -> void:
	var outcome: Dictionary = callback.call()
	notice.text = str(outcome.get("reason",""))
	call_deferred("render")

func confirmed(key: String, callback: Callable) -> void:
	if confirm_key != key:
		confirm_key = key
		notice.text = "ONAY: "+key+" — aynı düğmeye tekrar basarak onayla."
		return
	confirm_key = ""
	perform(callback)

func render() -> void:
	refresh_navigation()
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	if not life.events.error.is_empty(): text(body,life.events.error)
	match page:
		"seasonal":
			for line in life.seasonal.status_lines(): text(body,line)
			button(body,"Hazırlık ve yardım ekranı",func(): life.close(); life.seasonal.open_panel())
		"mystery":
			button(body,"Rüyalar, eski metinler ve gizemler",func(): life.close(); life.mystery_panel.open_chapter())
		"faith_books": preload("res://scripts/life/FaithBooksPanel.gd").render(self)
		"faith_rule": preload("res://scripts/life/FaithBooksPanel.gd").rules(self)
		"islam": preload("res://scripts/life/FaithBooksPanel.gd").sources(self)
		"leadership": preload("res://scripts/life/LeadershipPanel.gd").render(self)
		"politics": preload("res://scripts/life/BeliefPoliticsPanel.gd").render(self)
		"consequences": preload("res://scripts/life/ConsequencesPanel.gd").render(self)
		"history": preload("res://scripts/life/CommunityHistory.gd").render(self)
		"doctrine": preload("res://scripts/life/DoctrinePanel.gd").render(self)
		"library": library_view.shelf(self)
		"reader": library_view.reader(self)
		"research": library_view.research(self)
		"alchemy": library_view.alchemy(self)
		"inventory": inventory_page()
		"status":
			text(body,"Sağlık  %d     ·     Enerji  %d" % [life.game.player_hp,life.game.stamina])
			text(body,"Cinni  %d / 100     ·     İlahi  %d / 100" % [life.powers.value("cinni"),life.powers.value("ilahi")])
			text(body,"Açlık  %d     ·     Susuzluk  %d" % [life.state.data.needs.player.hunger,life.state.data.needs.player.thirst])
			text(body,"Altın  %d     ·     Odun  %d     ·     Taş  %d" % [life.game.coins,life.game.wood,life.game.stone])
		"sleep": sleep_page()
		"grave": grave_page()
		"lessons": lessons_page()
		"worship": worship_page()
		"zones": zones_page()
		"hauling": hauling_page()
		"stories": stories_page()
		"shops": shops_page()
		"people": people_page()
		"properties": properties_page()
		"spells": spells_page()
		"regions": regions_page()
		"meetings": meetings_page()
		"targets": targets_page()
		"operations": operations_page()
		"community","gatherings","settlement","housing": community_ui.draw(page)

func hauling_page() -> void:
	text(body,"Yakındaki yetişkin müride teklif et. Her iki depoya izin ver; menüyü kapatınca yürüyerek taşır.")
	text(body,"Görevli mürit:")
	var actor := OptionButton.new()
	for person in life.game.villagers:
		if person.data.get("follower",false) and not person.data.get("dead",false):
			actor.add_item(person.data.name,int(person.data.id))
	body.add_child(actor)
	if actor.item_count==0: text(body,"Henüz yaşayan müridin yok; önce bir gönüllü kazan.")
	var source := OptionButton.new()
	var destination := OptionButton.new()
	var property_ids: Array = []
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if property.region!=life.state.data.region_id or not property.built: continue
		property_ids.append(identifier)
		source.add_item(property.name)
		destination.add_item(property.name)
	text(body,"Kaynak depo:")
	body.add_child(source)
	text(body,"Teslim edilecek depo:")
	body.add_child(destination)
	var item := OptionButton.new()
	var items: Array = ["wood","stone"]
	for identifier in life.catalog.entries:
		if life.catalog.entries[identifier].kind=="item": items.append(identifier)
	for identifier in items: item.add_item(str(life.catalog.entries.get(identifier,{}).get("name",{"wood":"Odun","stone":"Taş"}.get(identifier,identifier))))
	text(body,"Malzeme (miktar üstteki alandan):")
	body.add_child(item)
	button(body,"Taşıma teklifini ver",func():
		if actor.item_count==0 or property_ids.size()<2: return
		perform(func(): return life.property_links.order(actor.get_selected_id(),property_ids[source.selected],property_ids[destination.selected],items[item.selected],int(amount.value))))
	for uid in life.property_links.jobs():
		var job: Dictionary = life.property_links.jobs()[uid]
		text(body,"%s · %s → %s · %s × %d · %s" % [uid,job.source,job.destination,job.item,job.quantity,job.stage])
		button(body,"Görevi sonlandır · yük kişide kalır",func(): perform(func(): return life.property_links.cancel(uid)))
	for uid in life.demography.estates():
		var estate: Dictionary = life.demography.estates()[uid]
		if estate.unclaimed: text(body,"Muhtarlıkta korunan tereke · "+uid+" · "+str(estate.coins)+" altın · "+str(estate.get("stock",{})))

func zones_page() -> void:
	text(body,life.zones.error)
	for kind in life.zones.entries(life.state.data.region_id):
		var zone: Dictionary = life.zones.entries(life.state.data.region_id)[kind]
		var row := HBoxContainer.new()
		body.add_child(row)
		text(row,"%s · %s · (%d,%d)" % [life.zones.NAMES[kind],zone.access,zone.x,zone.y])
		if kind in ["water","forest","stone","fish","hunting"]:
			if kind!="water": text(row,"Stok: %d / %d" % [life.zones.remaining(life.state.data.region_id,kind),zone.capacity])
			button(row,"Kullan / Topla",func(): perform(func(): return life.zones.use(kind)))

func inventory_page() -> void:
	if not life.game.inside_home:
		inventory_view.render(self)
		return
	if life.game.inside_home:
		var filters := HBoxContainer.new()
		body.add_child(filters)
		button(filters,"Tüm depo",func(): open_page("inventory"))
		button(filters,"Kiler / gıdalar",func(): open_page("inventory",{"food_only":true}))
		button(filters,"Uyku / alarm",func(): open_page("sleep"))
		text(body,"Ev deposu kapasitesizdir; çanta sınırı ayrıdır. Üretim çantadan, eksik kalanı depodan alır.")
		if not context.get("food_only",false):
			for material in ["wood","stone","coins"]:
				var row := HBoxContainer.new()
				body.add_child(row)
				text(row,"%s: %d · Depo: %d" % [{"wood":"Odun","stone":"Taş","coins":"Altın"}[material],life.economy.count(material),int(life.state.data.depots.get(life.home_id,{}).get(material,0))])
				button(row,"Depoya koy",func(): perform(func(): return life.economy.transfer(life.home_id,material,amount.value,true)))
				button(row,"Depodan al",func(): perform(func(): return life.economy.transfer(life.home_id,material,amount.value,false)))
			var property: Dictionary = life.state.data.properties.get(life.home_id,{})
			if -1 in property.get("owners",[]):
				for member in life.game.villagers:
					if member.data.get("dead",false) or not member.data.get("follower",false): continue
					var permitted: bool = str(member.data.get("uid","")) in property.get("storage_members",[])
					button(body,member.data.name+" · Depo izni: "+("kaldır" if permitted else "ver"),func(): perform(func(): return life.storage.authorize(life.home_id,int(member.data.id),not permitted)))
	inventory_view.render(self)
	if life.game.inside_home:
		for identifier in life.catalog.entries:
			if life.catalog.entries[identifier].kind == "recipe": button(body,life.catalog.entries[identifier].name+" · 30 dk / yanan ocak",func(): perform(func(): return life.needs.cook(identifier,life.home_id)))

func sleep_page() -> void:
	text(body,"Uyku köyü durdurmaz. İyileşme geçen süreye bağlıdır; açlık ve susuzluk devam eder.")
	for problem in life.powers.errors: text(body,"İçerik uyarısı: "+problem+" Son geçerli kurallar kullanılıyor.")
	var hours := SpinBox.new()
	hours.min_value = 1
	hours.max_value = 24
	hours.step = 1
	hours.value = 8
	body.add_child(hours)
	var alarm := CheckBox.new()
	alarm.text = "Bu köydeki toplantıdan 30 dakika önce uyandır"
	alarm.button_pressed = true
	body.add_child(alarm)
	button(body,"Seçili saat kadar uyu",func(): perform(func(): return life.sleeping.hours(hours.value,alarm.button_pressed)))
	var clock := LineEdit.new()
	clock.placeholder_text = "Uyanış saati · HH:MM"
	clock.text = "06:00"
	body.add_child(clock)
	button(body,"Bu saate kadar uyu",func(): perform(func(): return life.sleeping.until_clock(clock.text,alarm.button_pressed)))
	text(body,"Cinni: %d / 100 · İlahi: %d / 100" % [life.powers.value("cinni"),life.powers.value("ilahi")])
	button(body,"Bireysel dua · 15 dakika",func(): perform(life.powers.pray))

func grave_page() -> void:
	var uid: String = context.get("uid","")
	var record: Dictionary = life.powers.data().deaths.get(uid,{})
	if record.is_empty(): return
	text(body,record.name+" · "+record.region)
	if int(record.get("age",-1))>=0: text(body,"Yaş: "+str(int(record.age)))
	text(body,"Ölüm: %d. gün · %s" % [int(record.at/1440)+1,life.burials.CAUSES.get(record.cause,"Bilinmiyor")])
	text(body,"Defin: "+("Tamamlandı" if record.buried else "Hazırlanıyor"))
	button(body,"Mezar başında dua et · 10 dakika",func(): perform(func(): return life.burials.pray(uid)))

func lessons_page() -> void:
	text(body,"Kitaplıkta çalış; öğrendiğin konuyu ayrı bir ders olarak anlat. Katılımcılara ayrıca haber ver.")
	if not life.lessons.error.is_empty(): text(body,life.lessons.error)
	var clock := LineEdit.new()
	clock.text = "18:00"
	clock.placeholder_text = "Yarınki ders saati HH:MM"
	body.add_child(clock)
	for subject in life.lessons.definitions:
		var definition: Dictionary = life.lessons.definitions[subject]
		text(body,"%s · Bilgi %d / gereken %d · %d dk" % [definition.name,int(life.lessons.data().knowledge.get(subject,0)),definition.required,definition.minutes])
		var row := HBoxContainer.new()
		body.add_child(row)
		button(row,"Kitaplıkta çalış · 60 dk",func(): perform(func(): return life.lessons.study(subject)))
		button(row,"Yarın ders ver",func(): perform(func(): return life.lessons.schedule(subject,clock.text,1,life.home_id if life.game.inside_home else "square")))

func worship_page() -> void:
	if not life.tuning.error.is_empty(): text(body,life.tuning.error)
	text(body,"Dinî ilerleme: "+life.career.rank_name())
	text(body,"Takvim oyun içi mevsim saatleridir; gerçek şehir namaz vakti hesabı değildir.")
	var eligible_count: int = 0
	var resident_count: int = 0
	for profile in life.regions.people(str(life.state.data.region_id)):
		if bool(profile.get("dead",false)): continue
		resident_count += 1
		if life.worship.eligible(profile): eligible_count += 1
	text(body,"Bu köyde ibadete uygun kişi: %d / %d · Diğerleri zorla ibadete sokulmaz." % [eligible_count,resident_count])
	button(body,"Burada beş vakit takvimini başlat",func(): perform(func(): return life.worship.enable(life.home_id if life.game.inside_home else "square")))
	text(body,life.personal_prayer.status_text())
	if not life.personal_prayer.data().active.is_empty():
		button(body,"İbadeti iptal et",func(): perform(func(): return life.personal_prayer.cancel()))
	elif life.personal_prayer.available().ok:
		button(body,"İbadet et",func(): perform(func(): return life.personal_prayer.start()))
	var leadership: Dictionary = life.worship.leadership_available()
	text(body,leadership.reason)
	if leadership.ok:
		button(body,"Cemaate imamlık yap",func(): perform(func(): return life.worship.take_position()))
	text(body,"Görev için altın renkli imam konumunda uyanık kal; yalnız evde bulunmak yetmez.")
	var contract: Dictionary = life.career.data().contract
	text(body,"Görev: "+("Yok" if contract.is_empty() else "%s · kazanılan %d altın · ihmal %d / %d" % [contract.venue,contract.paid,contract.missed,int(contract.get("miss_limit",5))]))
	text(body,"Maaşlı görev için köy temsilcisiyle konuş; önce bilgi, ders ve saygınlık koşullarını karşıla.")
	for meeting in life.state.data.meetings.values():
		if meeting.has("worship") and meeting.region==life.state.data.region_id and meeting.status!="finished":
			var clock := int(meeting.starts_at)%1440
			text(body,"%d. gün · %02d:%02d · %s · %s" % [int(meeting.starts_at/1440)+1,int(clock/60),clock%60,meeting.worship,meeting.venue])
			var expected: int = int(meeting.get("notified_ids",[]).size())
			var entered: int = int(meeting.get("attendee_ids",[]).size())
			var waiting: int = 0
			var rejected: int = 0
			for person_id in meeting.get("notified_ids",[]):
				if meeting.get("attendee_ids",[]).has(int(person_id)): continue
				var reason: String = str(meeting.get("decisions",{}).get(str(int(person_id)),""))
				if reason=="Katılıyorum." or reason.is_empty(): waiting += 1
				else: rejected += 1
			text(body,"Cami durumu · çağrılan %d · içeri giren %d · sırada/yolda %d · gelmeyen %d" % [expected,entered,waiting,rejected])
			for person_id in meeting.get("notified_ids",[]):
				if meeting.get("attendee_ids",[]).has(int(person_id)): continue
				var attendee_profile: Dictionary = life.regions.profile(str(meeting.region),int(person_id))
				var reason: String = str(meeting.get("decisions",{}).get(str(int(person_id)),"Yolda veya sıra bekliyor."))
				if reason=="Katılıyorum.": reason = "Sırada / E kapısına yürüyor."
				text(body,"  "+str(attendee_profile.get("name","NPC #"+str(person_id)))+" · "+reason)
			if entered<expected and meeting.get("status","")=="gathering":
				text(body,"Yetişemeyen NPC'ler kayıtlarından silinmez; günlük iş veya ev rotasına döner.")

func shops_page() -> void:
	text(body,"İçeri girip satıcıya yaklaş. Dükkânlar 08.00–19.00 arasında, sahibi iş yerindeyken hizmet verir.")
	for identifier in life.catalog.entries:
		var entry: Dictionary = life.catalog.entries[identifier]
		if entry.kind != "shop" or entry.region != life.state.data.region_id: continue
		if context.has("shop") and context.shop!=identifier: continue
		var access: Dictionary = life.visits.shop_access(identifier)
		var here: bool = life.visits.trade_access(identifier)
		text(body,entry.name+" · "+("Satıcıyla alışveriş" if here else str(access.reason) if not access.ok else "Alışveriş için içeri girip satıcıya yaklaş."))
		for item in entry.goods:
			var goods: Dictionary = entry.goods[item]
			var row := HBoxContainer.new()
			body.add_child(row)
			text(row,"%s · stok %d · alış %d / satış %d" % [life.catalog.entries[item].name,life.state.data.shops[identifier].stock.get(item,0),goods.buy,goods.sell])
			var buy_control = button(row,"Al",func(): perform(func(): return life.economy.buy(identifier,item,amount.value)))
			var sell_control = button(row,"Sat",func(): perform(func(): return life.economy.sell(identifier,item,amount.value)))
			buy_control.disabled = not here
			sell_control.disabled = not here
			if not here:
				var reason: String = str(access.reason) if not access.ok else "İçeri girip satıcıya yaklaş."
				buy_control.tooltip_text = reason
				sell_control.tooltip_text = reason

func stories_page() -> void:
	text(body,"KARAKUYU · TAHILDAN SOFRAYA")
	text(body,"Leyla, İlyas ve Emre'nin hikâyeleri · Han: köyün kuzeydoğusu · Değirmen: güneydoğuda, su kıyısında.")
	for entry in life.chapter.journal():
		text(body,str(entry.title))
		text(body,str(entry.text))
	text(body,"────────────────────────")
	text(body,"TOPLULUĞUN YOLU")
	for milestone in life.progression.milestones():
		text(body,("✓ " if milestone.done else "○ ")+milestone.name+" — "+milestone.hint)
	text(body,"Kurmaca gelenekler: "+", ".join(life.progression.TRADITIONS))
	var title := LineEdit.new()
	title.placeholder_text = "Kendi öğretinin adı"
	title.max_length = 60
	title.text = str(life.progression.faith().name)
	body.add_child(title)
	for doctrine in life.progression.DOCTRINES:
		button(body,"Öğretiyi kaydet: "+life.progression.DOCTRINES[doctrine],func(): perform(func(): return life.progression.define_faith(title.text,doctrine)))
	text(body,"Verdiğin sözler · Tamamlanan işler için görev veren kişiye geri dön.")
	if life.stories.data().is_empty(): text(body,"Henüz söz vermedin. Konuşma ekranında ihtiyaç sahipleri ve muhtarla görüş.")
	for quest in life.stories.data().values():
		var giver: Dictionary = life.operations.profile(quest.giver)
		text(body,"%s · %s · %s" % [giver.get("name",quest.giver),life.stories.TITLES[quest.kind],{"active":"Sürüyor","completed":"Tamamlandı","expired":"Süresi doldu"}.get(quest.status,quest.status)])
		if quest.status=="active": text(body,"Koşul: %s · Kalan %d dakika" % ["Tamam; teslim bekliyor" if int(quest.progress)>0 else "Bekleniyor",maxi(0,int(float(quest.due)-life.state.now()))])
		if quest.region==life.state.data.region_id and not giver.is_empty():
			button(body,"Konuşmayı aç: "+str(giver.name),func(): open_page("people",{"npc":int(giver.id)}))

func people_page() -> void:
	text(body,"Tanıştığın kişiler · Güncel durumlarını öğrenmek için yüz yüze konuş.")
	var shown := 0
	for person in life.game.villagers:
		if person.data.get("dead",false) or not life.requests.known(person): continue
		if context.has("npc") and int(context.npc)!=int(person.data.id): continue
		shown += 1
		var identifier := int(person.data.id)
		text(body,str(person.data.name)+" · "+str(person.data.get("job","Köylü")))
		for uid in person.data.get("bonds",{}):
			if not life.state.data.known_people.get(str(uid),false): continue
			var bond: Dictionary = person.data.bonds[uid]
			var acquaintance: Dictionary = life.operations.profile(str(uid))
			text(body,"Tanıdığın bağlantı: %s · %s" % [acquaintance.get("name","Tanıdık"),{"friend":"Dost","family":"Aile","partner":"Eş / sevgili","enemy":"Aranızda gerilim var","neighbor":"Komşu"}.get(bond.kind,"Tanıdık")])
		if life.requests.nearby(person):
			button(body,"Yanına geldin · "+str(person.data.name)+" ile konuş",func(): life.close(); life.quick.person(identifier))
		else:
			text(body,"Şu anda yüz yüze değilsiniz. Konuşmak veya bir teklifte bulunmak için yanına git.")
		body.add_child(HSeparator.new())
	if shown==0: text(body,"Henüz burada tanıştığın biri yok. Bir köylüye yaklaşıp selam ver.")

func properties_page() -> void:
	preload("res://scripts/life/PropertyView.gd").new().render(self)

func costs_text(costs: Dictionary) -> String:
	var labels: Array[String] = []
	for identifier in costs:
		labels.append("%d %s" % [int(costs[identifier]),preload("res://scripts/content/PlayerWords.gd").resource(identifier,life.catalog.entries)])
	return ", ".join(labels) if not labels.is_empty() else "Malzeme gerekmiyor"

func target_name() -> String:
	if selected_target.is_empty(): return "Seçilmedi"
	if selected_target.has("property"):
		var property: Dictionary = life.state.data.properties.get(selected_target.property,{})
		return preload("res://scripts/life/PropertyView.gd").new().title(life,property)
	var region: String = str(selected_target.get("region",""))
	var person: Dictionary = life.regions.profile(region,int(selected_target.get("npc",-1)))
	var uid: String = str(person.get("uid",region+":"+str(selected_target.get("npc",-1))))
	if not life.state.data.known_people.get(uid,false):
		return "Tanınmayan kişi"
	return str(person.get("name","Seçilmedi"))

func spells_page() -> void:
	button(body,"Keşif ve büyü araştırması",func(): open_page("research"))
	button(body,"Uzaktan büyü / Mürit emri: hedef seç",func(): open_page("targets"))
	text(body,"Hedefe yaklaş. Başarısızlık da malzeme tüketir; kara büyüler ikinci tıklamayla onaylanır.")
	for identifier in life.catalog.entries:
		var entry: Dictionary = life.catalog.entries[identifier]
		if entry.kind != "effect": continue
		if "direct" not in entry.get("methods",["direct"]): continue
		text(body,"%s · %d mana · %s · başarı %%%d" % [entry.name,entry.mana,costs_text(entry.costs),entry.chance])
		if entry.operation == "rain": button(body,"Yağmur çağır",func(): perform(func(): return life.effects.cast(identifier,{},true)))
		elif entry.operation == "fire":
			for property_id in life.state.data.properties:
				var property: Dictionary = life.state.data.properties[property_id]
				if property.region == life.state.data.region_id and property.built and life.properties.at_property(property_id):
					button(body,"Yak: yakındaki yapı",func(): confirmed("Yakındaki yapıda yangın",func(): return life.effects.cast(identifier,{"property":property_id},true)))
		else:
			for person in life.game.villagers:
				if not life.requests.known(person) or not life.requests.nearby(person): continue
				var person_id := int(person.data.id)
				button(body,entry.name+": "+person.data.name,func(): confirmed(entry.name+": "+person.data.name,func(): return life.effects.cast(identifier,{"npc":person_id},true)))

func regions_page() -> void:
	button(body,"Diyar yoluna çık · WASD ile yolculuk",func(): perform(func(): return life.journey.begin()))
	text(body,"Yolculuk: köyün güney çıkışı · 120 dakika · ihtiyaçların artar.")
	for region in life.regions.summary():
		text(body,"%s · %d mürit" % [region.name,region.followers])
		text(body,str(life.blueprint.region(region.id).get("culture","")))
		if region.id != life.state.data.region_id: button(body,"Git: "+region.name,func(): perform(func(): return life.regions.travel(region.id)))

func meetings_page() -> void:
	text(body,"En fazla 6 bekleyen plan, günde 3 toplantı; saatler çakışamaz. Miktar: kaç saat sonra? Haberci 2 altın / 120 dk.")
	button(body,"Bekleyen kişisel planları topluca iptal et",func(): confirmed("Bekleyen kişisel toplantıları iptal et",func(): return life.messages.cancel_pending()))
	for region in life.regions.summary(): button(body,region.name+" için toplantı planla",func(): perform(func(): return life.messages.schedule(region.id,life.state.now()+amount.value*60)))
	for identifier in life.state.data.meetings:
		var meeting: Dictionary = life.state.data.meetings[identifier]
		var stage: String = {"scheduled":"Planlandı","gathering":"Toplanılıyor","finished":"Sona erdi","cancelled":"İptal edildi"}.get(meeting.status,"Toplantı")
		text(body,"%s · %.0f dakika · %s · Katılan %d" % [life.catalog.entries.get(meeting.region,{}).get("name","Köy"),maxf(0,meeting.starts_at-life.state.now()),stage,meeting.attendee_ids.size()])
		button(body,"Haberci gönder · 2 altın",func(): perform(func(): return life.messages.send(identifier)))
		if meeting.status in ["scheduled","gathering"] and not meeting.has("worship"):
			button(body,"Toplantıyı iptal et",func(): perform(func(): return life.messages.cancel(identifier)))

func targets_page() -> void:
	text(body,"Özel bilgiler tanışınca açılır. Mürit görevi: hedef köydeki mürit seçilir.")
	var search_row := HBoxContainer.new()
	body.add_child(search_row)
	var search := LineEdit.new()
	search.custom_minimum_size.x = 230
	search.placeholder_text = "İsim veya köy"
	search.text = target_search
	search_row.add_child(search)
	button(search_row,"Ara",func(): target_search = search.text; render())
	for filter in [["all","Tümü"],["follower","Mürit"],["friendly","Dost"],["hostile","Düşman"],["unknown","Tanınmayan"]]:
		button(search_row,filter[1],func(): target_filter = filter[0]; render())
	for entry in life.operations.directory(target_search,target_filter):
		var row := HBoxContainer.new()
		body.add_child(row)
		text(row,entry.name+" · "+life.catalog.entries[entry.region].name+" · "+{"unknown":"İlişki bilinmiyor","friendly":"Dost","hostile":"Düşman","neutral":"Tarafsız","follower":"Mürit"}[entry.relation])
		button(row,"Hedef seç",func(): selected_target = {"region":entry.region,"npc":entry.id}; render())
		if entry.relation == "follower": button(row,"Görevli seç",func(): selected_actor = entry.uid; render())
	var actor_name: String = str(life.operations.profile(selected_actor).get("name","Seçilmedi")) if life.state.data.known_people.get(selected_actor,false) else "Seçilmedi"
	text(body,"Hedef: "+target_name()+" · Görevli: "+actor_name)
	if selected_target.is_empty(): return
	var region: String = selected_target.region
	for property_id in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[property_id]
		if property.region != region or not property.built: continue
		if selected_target.has("npc") and int(selected_target.npc) not in property.owners: continue
		button(body,"Mülkü hedefle: "+preload("res://scripts/life/PropertyView.gd").new().title(life,property),func(): selected_target = {"region":region,"property":property_id}; render())
	var spell_row := HBoxContainer.new()
	body.add_child(spell_row)
	var spell_input := LineEdit.new()
	spell_input.custom_minimum_size.x = 230
	spell_input.placeholder_text = "Büyü / emir ara"
	spell_input.text = spell_search
	spell_row.add_child(spell_input)
	button(spell_row,"Büyü ara",func(): spell_search = spell_input.text; spell_offset = 0; render())
	button(spell_row,"Önceki",func(): spell_offset = maxi(0,spell_offset-10); render())
	button(spell_row,"Sonraki",func(): spell_offset += 10; render())
	text(spell_row,"Sayfa %d" % (spell_offset/10+1))
	for entry in life.catalog.query("effect",spell_search,spell_offset,10):
		var identifier: String = entry.id
		if entry.operation == "fire" and not selected_target.has("property"): continue
		if entry.operation in ["heal","nightmare","assault"] and not selected_target.has("npc"): continue
		text(body,"%s · %d mana · %s · başarı %%%d · hazırlık %d dk / gecikme %d dk" % [entry.name,entry.mana,costs_text(entry.costs),entry.chance,entry.get("preparation",20),entry.get("delay",180)])
		var row := HBoxContainer.new()
		body.add_child(row)
		for method in entry.get("methods",["direct"]):
			var caption: String = {"direct":"Doğrudan","ritual":"Uzaktan ayin","delayed":"Gecikmeli","follower":"Müride emret"}[method]
			button(row,caption,func(): confirmed(entry.name+" / "+caption+" / "+target_name(),func(): return launch_operation(identifier,method)))

func launch_operation(identifier: String, method: String) -> Dictionary:
	var outcome: Dictionary = life.operations.start(identifier,selected_target,method,true,selected_actor)
	if outcome.ok:
		life.close()
		life.game._toast(outcome.reason)
	return outcome

func operations_page() -> void:
	text(body,"Menüler açıkken zaman durur. Sonuçlar dönüş/rapor aşamasından sonra açıklanır.")
	for identifier in life.state.data.operations:
		var job: Dictionary = life.state.data.operations[identifier]
		var stage: String = {"delivery":"Emir iletiliyor","preparation":"Hazırlık","travel":"Yolda","effect":"Etki bekleniyor","return":"Rapor bekleniyor","finished":"Tamamlandı","cancelled":"İptal / Ret","quarantine":"Tanım hatası"}.get(job.stage,job.stage)
		text(body,job.definition.name+" · "+str(life.catalog.entries.get(job.region,{}).get("name","Köy"))+" · "+stage)
		if job.stage in ["finished","cancelled","quarantine"]: text(body,job.reason)
		else:
			text(body,"Sonraki aşama: %.0f oyun dakikası" % maxf(0,float(job.due)-life.state.now()))
			if not job.applied: button(body,"İptal et (kaynak iadesiz)",func(): perform(func(): return life.operations.cancel(identifier)))
