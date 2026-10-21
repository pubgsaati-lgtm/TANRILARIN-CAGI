extends Control

const SOCIETY = preload("res://scripts/Society.gd")
const SKIN = preload("res://scripts/V08Skin.gd")
const OMENS_PANEL = preload("res://scripts/OmensPanel.gd")
signal action_requested(action_name: String, payload: Dictionary)
var status: Label
var journal: Label
var report: Label
var quest_text: Label
var npc_choice: OptionButton
var role_choice: OptionButton
var doctrine_choices: Array[OptionButton] = []
var npc_report: Label
var npc_data: Array = []
var quest_buttons: Array[Button] = []
var tabs: TabContainer
var notice: Label
var omen_view
var content_view
var current_society
var person_buttons: Dictionary = {}
var rival_buttons: Dictionary = {}
var platinum_view: Control

func label(parent: Node, message: String) -> Label:
	var result: Label = Label.new()
	result.text = message
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size",16)
	parent.add_child(result)
	return result

func button(parent: Node, caption: String, action_name: String, payload: Dictionary = {}) -> Button:
	var result: Button = Button.new()
	result.text = caption
	result.custom_minimum_size.y = 36
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color("233136")
	normal.border_color = Color("58635b")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	result.add_theme_stylebox_override("normal",normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color("3c4948")
	hover.border_color = Color("d2b579")
	result.add_theme_stylebox_override("hover",hover)
	result.pressed.connect(func(): action_requested.emit(action_name,payload))
	parent.add_child(result)
	return result

func page(title: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",10)
	scroll.add_child(column)
	return column

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background: ColorRect = ColorRect.new()
	background.color = Color("0d1014")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 70
	layout.offset_top = 20
	layout.offset_right = -70
	layout.offset_bottom = -20
	layout.add_theme_constant_override("separation",10)
	add_child(layout)
	var heading := label(layout,"KARAKUYU  /  TOPLULUK VE AYİNLER")
	heading.add_theme_font_size_override("font_size",24)
	status = label(layout,"")
	notice = label(layout,"Her karar köylülerin hafızasında yer bırakır.")
	notice.add_theme_color_override("font_color",Color("e9c48a"))
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(tabs)
	var doctrine_page: VBoxContainer = page("ÖĞRETİ")
	label(doctrine_page,"Topluluğunu T menüsünde kur. Sonra üç farklı ilkeyi ilan et. Seçim kalıcıdır; davranışların ilkelerinle karşılaştırılır.")
	for index in range(3):
		var option: OptionButton = OptionButton.new()
		for key in SOCIETY.PRINCIPLES:
			option.add_item(SOCIETY.PRINCIPLES[key])
		option.select(index)
		doctrine_page.add_child(option)
		doctrine_choices.append(option)
	var declare: Button = button(doctrine_page,"ÜÇ İLKEYİ İLAN ET","noop")
	declare.pressed.connect(func():
		var selected: Array = []
		for option in doctrine_choices:
			selected.append(SOCIETY.PRINCIPLES.keys()[option.selected])
		action_requested.emit("doctrine",{"values":selected}))
	var people: VBoxContainer = page("KÖYLÜLER / HİZİPLER")
	npc_choice = OptionButton.new()
	people.add_child(npc_choice)
	npc_choice.item_selected.connect(func(_index): show_npc())
	npc_report = label(people,"")
	role_choice = OptionButton.new()
	for key in SOCIETY.ROLES:
		role_choice.add_item(SOCIETY.ROLES[key])
	people.add_child(role_choice)
	var assign: Button = button(people,"MÜRİDE GÖREV VER","noop")
	person_buttons.role = assign
	assign.pressed.connect(func(): action_requested.emit("role",{"npc":npc_choice.get_selected_id(),"role":SOCIETY.ROLES.keys()[role_choice.selected]}))
	label(people,"Vaiz: günlük +2 nüfuz, zamanla bağımsız fikir. Kâtip: günde 1 altına ilk eserden kopya. Erzak: günde +1 odun ve taş.")
	for spec in [["İKİ GÜN İÇİNDE YARDIM SÖZÜ VER","promise"],["ERZAK YARDIMI · 5 ALTIN","aid"],["İTİRAZI DİNLE / UZLAŞ · 5 ALTIN","reconcile"],["TOPLULUKTAN ÇIKAR","expel"]]:
		var control: Button = button(people,str(spec[0]),"noop")
		person_buttons[str(spec[1])] = control
		control.pressed.connect(_person_action.bind(str(spec[1])))
	var village: VBoxContainer = page("KUYU / KONSEY")
	quest_text = label(village,"")
	for spec in [["KUYUYU ARAŞTIR","investigate"],["BULGULARI DÜRÜSTÇE AÇIKLA","evidence"],["İLAHİ İŞARET İLAN ET","omen"],["KANALI ONAR · 3 ODUN + 2 TAŞ","repair"],["ONARIMI REDDET","ignore"]]:
		quest_buttons.append(button(village,str(spec[0]),"quest",{"choice":str(spec[1])}))
	button(village,"KONSEYDEN TOPLANTI İZNİ İSTE","council")
	rival_buttons["debate"] = button(village,"RAKİP VAİZLE TARTIŞ · GÜNDE BİR","debate")
	rival_buttons["rival_peace"] = button(village,"RAKİP İNANÇLA BARIŞ BİLDİRİSİ · GÜNDE BİR","rival_peace")
	var history: VBoxContainer = page("GÜNLÜK / VAAZ")
	report = label(history,"")
	journal = label(history,"")
	var omens_page: VBoxContainer = page("KEHANET / RİTÜEL")
	omen_view = OMENS_PANEL.new()
	omens_page.add_child(omen_view)
	omen_view.action_requested.connect(func(action_name, payload): action_requested.emit("omen_"+action_name,payload))
	var content_page: VBoxContainer = page("KATALOG / AYİN")
	content_view = preload("res://scripts/content/ContentPanel.gd").new()
	content_page.add_child(content_view)
	content_view.action_requested.connect(func(action_name, payload): action_requested.emit("omen_"+action_name,payload))
	label(layout,"Q: yumruk · G: blok · X: kavgayı yatıştır · J: bu panel · ESC: kapat")
	button(layout,"KAPAT","close")
	SKIN.decorate_tree(self)
	SKIN.tabs(tabs)
	heading.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	status.add_theme_color_override("font_color",SKIN.MUTED)
	notice.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	platinum_view = preload("res://scripts/visual/PlatinumSociety.gd").new()
	add_child(platinum_view)
	platinum_view.setup(self,layout,heading)
	visible = false

func _person_action(action_name: String) -> void:
	action_requested.emit(action_name,{"npc":npc_choice.get_selected_id()})

func privacy_text(society, message: String) -> String:
	var safe: String = message
	if society == null or society.game.life == null:
		return safe
	for npc in society.game.villagers:
		if society.game.life.requests.known(npc):
			continue
		var name_text := str(npc.data.get("name",""))
		if not name_text.is_empty():
			safe = safe.replace(name_text,"Tanımadığın köylü")
	return safe

func sync(society, villagers: Array) -> void:
	current_society = society
	omen_view.sync(society.game.omens)
	content_view.sync(society.game.omens)
	status.text = "Konsey güveni: %d/100 · Rakip nüfuzu: %d/100 · İzin: %s · Vaaz yasağı: %s" % [society.council,society.rival,"var" if society.permit else "yok","%d. güne kadar" % society.ban_until if society.ban_until > society.game.day else "yok"]
	var previous: int = npc_choice.get_selected_id()
	npc_choice.clear()
	npc_data.clear()
	for npc in villagers:
		society.ensure(npc.data)
		if bool(npc.data.get("dead",false)):
			continue
		if society.game.life != null and not society.game.life.requests.known(npc):
			continue
		npc_choice.add_item(str(npc.data["name"]),int(npc.data["id"]))
		npc_data.append(npc.data)
		if int(npc.data["id"]) == previous:
			npc_choice.select(npc_choice.item_count-1)
	show_npc()
	var politics_access: Dictionary = society.game._v08_access("debate")
	for action_name in rival_buttons:
		var action_button: Button = rival_buttons[action_name]
		action_button.disabled = not politics_access.ok
		action_button.tooltip_text = str(politics_access.reason) if not politics_access.ok else "Yüz yüze görüşme ve oyun içi süre koşulları geçerlidir."
	for index in range(doctrine_choices.size()):
		if society.doctrine.size() == 3:
			doctrine_choices[index].select(SOCIETY.PRINCIPLES.keys().find(society.doctrine[index]))
			doctrine_choices[index].disabled = true
		else:
			doctrine_choices[index].disabled = false
	var stage: int = int(society.quest["stage"])
	var descriptions: Array = ["Lanetli Kuyu: mor ışığın kaynağını araştır.","Bulgu: mineral ışığı ve kırık su kanalı. Halka nasıl açıklayacaksın?","Kanal kırık. Onar veya ihmal et; yarın sonuçlarını göreceksin.","Kuyudaki kararın sonucunu bekliyorsun.","Kuyu hikâyesi tamamlandı. Köylülerin hafızasında sonuçları görebilirsin."]
	quest_text.text = descriptions[clampi(stage,0,4)]
	if society.game.life!=null:
		var office = society.game.life.activities.representative("council")
		var rival_person = society.game.life.activities.representative("debate")
		var office_known: bool = office != null and society.game.life.requests.known(office)
		var rival_known: bool = rival_person != null and society.game.life.requests.known(rival_person)
		quest_text.text += "\nKonsey: %s · Muhtarlık 09:00–17:00 · 30 dk\nRakip görüşmesi: %s · Yüz yüze · 60 dk; barış için güven gerekir." % [str(office.data.name) if office_known else "Henüz tanışmadın",str(rival_person.data.name) if rival_known else "Henüz tanışmadın"]
	if int(society.quest["due"]) >= 0:
		quest_text.text += "\nSonuç günü: %d" % society.quest["due"]
	for index in range(quest_buttons.size()):
		quest_buttons[index].visible = (index == 0 and stage == 0 and int(society.quest["due"]) < 0) or (index in [1,2] and stage == 1) or (index in [3,4] and stage == 2)
	report.text = privacy_text(society,"SON VAAZ VE KATILIM\n" + "\n".join(society.feedback))
	journal.text = privacy_text(society,"KÖY GÜNLÜĞÜ\n" + "\n".join(society.civic_log))
	journal.text += privacy_text(society,"\n\nSON OLAYLAR\n" + "\n".join(society.game.event_log))

	if platinum_view != null: platinum_view.refresh()

func show_npc() -> void:
	for control in person_buttons.values(): control.disabled = true
	role_choice.disabled = true
	if npc_choice.selected < 0 or npc_choice.selected >= npc_data.size():
		npc_report.text = "Henüz tanıştığın köylü yok. Yanlarına gidip tanış; görevleri yalnızca müritlerine yüz yüze verebilirsin."
		return
	var profile: Dictionary = npc_data[npc_choice.selected]
	var can_speak: bool = current_society != null and current_society.game.life.requests.nearby(current_society.game.life.requests.npc(int(profile.id)))
	var rank_access: Dictionary = current_society.game._v08_access("role")
	for action_name in person_buttons:
		person_buttons[action_name].disabled = not can_speak or (action_name in ["role","expel","reconcile"] and not profile.get("follower",false)) or (action_name=="role" and not rank_access.ok)
	person_buttons.role.tooltip_text = str(rank_access.reason) if not rank_access.ok else "Müride yüz yüze görev ata."
	role_choice.disabled = person_buttons.role.disabled
	npc_report.text = "%s · Aile %d · %s\nGörev: %s · Sadakat %d · Şüphe %d · İtiraz aşaması %d/3\nHizip: %s" % [profile["name"],int(profile["family_id"])+1,"Mürit" if profile.get("follower",false) else "Bağımsız",SOCIETY.ROLES.get(profile["role"],"Serbest"),int(profile.get("loyalty",0)),int(profile.get("doubt",0)),int(profile["dissent_stage"]),profile["faction"]]
	if int(profile["promise_due"]) >= 0:
		npc_report.text += "\nYardım sözü: %d. gün · %s" % [profile["promise_due"],"yerine getirildi" if profile["promise_kept"] else "bekliyor"]
	for memory in profile["memories"]:
		npc_report.text += "\nGün %d: %s (%+d güven)" % [memory["day"],memory["text"],memory["trust"]]
