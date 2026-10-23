extends VBoxContainer

const CATEGORY_KEYS := ["prophecy","ritual","spell","offering","material"]
const STEP_NAMES := {"gather":"Toplanmayı tamamla","draw_symbol":"Şekli çiz","light_candles":"Mumları yak","wait":"Beklemeyi başlat","offer":"Adağı sun","sacrifice":"Kurban işlemini onayla"}
const ICONS = preload("res://scripts/HudIcons.gd")
const SKIN = preload("res://scripts/V08Skin.gd")
const WORDS = preload("res://scripts/content/PlayerWords.gd")
signal action_requested(action_name: String, payload: Dictionary)
var omens
var category: OptionButton
var search: LineEdit
var results: ItemList
var detail: Label
var status: Label
var active_status: Label
var use_button: Button
var step_button: Button
var recipe_button: Button
var delete_button: Button
var recipe_name: LineEdit
var place: OptionButton
var hour: SpinBox
var days: SpinBox
var participants: ItemList
var sacrifices: ItemList
var ritual_controls: VBoxContainer
var confirm: ConfirmationDialog
var pending_confirmation: Dictionary = {}
var selected_id: String = ""
var page: int = 0
var previous_button: Button
var next_button: Button
var page_label: Label
var days_label: Label
var cancel_button: Button
var ritual_hint: Label

func label(parent: Node, message: String) -> Label:
	var control: Label = Label.new()
	control.text = message
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if parent is HBoxContainer: control.autowrap_mode = TextServer.AUTOWRAP_OFF
	parent.add_child(control)
	return control

func button(parent: Node, caption: String, callback: Callable) -> Button:
	var control: Button = Button.new()
	control.text = caption
	control.custom_minimum_size.y = 34
	control.pressed.connect(callback)
	parent.add_child(control)
	return control

func number(parent: Node, maximum: int, value: int) -> SpinBox:
	var control: SpinBox = SpinBox.new()
	control.max_value = maximum
	control.value = value
	parent.add_child(control)
	return control

func _ready() -> void:
	add_theme_constant_override("separation",8)
	status = label(self,"")
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation",12)
	add_child(filter_row)
	category = OptionButton.new()
	for caption in ["Kehanetler","Ayin / Ritüel","Büyüler","Adak / Hazırlık","Malzemeler"]:
		category.add_item(caption)
		category.set_item_icon(category.item_count-1,ICONS.texture(CATEGORY_KEYS[category.item_count-1]))
	filter_row.add_child(category)
	search = LineEdit.new()
	search.placeholder_text = "İsme göre ara..."
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_row.add_child(search)
	category.item_selected.connect(func(_index): refresh(true))
	search.text_changed.connect(func(_text): refresh(true))
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation",18)
	add_child(body)
	results = ItemList.new()
	results.custom_minimum_size = Vector2(350,180)
	results.fixed_icon_size = Vector2i(24,24)
	results.add_theme_constant_override("v_separation",10)
	results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	results.item_selected.connect(choose)
	body.add_child(results)
	detail = label(body,"Bir içerik seç.")
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.x = 350
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var detail_style := SKIN.panel(Color("1b2028"),Color("665333"),1)
	for edge in ["left","right","top","bottom"]: detail_style.set("content_margin_"+edge,14)
	detail.add_theme_stylebox_override("normal",detail_style)
	var pagination: HBoxContainer = HBoxContainer.new()
	add_child(pagination)
	previous_button = button(pagination,"←",func(): page = maxi(0,page-1); refresh())
	page_label = label(pagination,"")
	next_button = button(pagination,"→",func(): page += 1; refresh())
	for pager in [previous_button,next_button]: pager.custom_minimum_size.x = 38
	var action_row: HBoxContainer = HBoxContainer.new()
	add_child(action_row)
	days_label = label(action_row,"Gerçekleşme süresi (gün):")
	days = number(action_row,3,3)
	days.min_value = 1
	use_button = button(action_row,"SEÇİLİ İÇERİĞİ KULLAN",use_selected)
	use_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ritual_controls = VBoxContainer.new()
	add_child(ritual_controls)
	var location_row: HBoxContainer = HBoxContainer.new()
	ritual_controls.add_child(location_row)
	label(location_row,"Mekân:")
	place = OptionButton.new()
	for key in ["meeting","shrine","forest"]:
		place.add_item({"meeting":"Toplantı alanı","shrine":"Sunak","forest":"Orman açıklığı"}[key])
		place.set_item_metadata(place.item_count-1,key)
	place.select(2)
	location_row.add_child(place)
	label(location_row,"Saat:")
	hour = number(location_row,23,20)
	label(ritual_controls,"Katılımcılar ve kurbanlar farklı kişiler olmalı. Ctrl ile çoklu seçim; en az 30 sadakat.")
	var roles: HBoxContainer = HBoxContainer.new()
	ritual_controls.add_child(roles)
	for title in ["Töreni sürdürenler (1–5)","Kurban rolü (tarifteki sayı kadar)"]:
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		roles.add_child(column)
		label(column,title)
		var list: ItemList = ItemList.new()
		list.custom_minimum_size.y = 110
		list.select_mode = ItemList.SELECT_MULTI
		column.add_child(list)
		if participants == null: participants = list
		else: sacrifices = list
	participants.multi_selected.connect(func(index,selected): if selected: unselect_id(sacrifices,participants.get_item_metadata(index)))
	sacrifices.multi_selected.connect(func(index,selected): if selected: unselect_id(participants,sacrifices.get_item_metadata(index)))
	var recipe_row: HBoxContainer = HBoxContainer.new()
	ritual_controls.add_child(recipe_row)
	recipe_name = LineEdit.new()
	recipe_name.placeholder_text = "Tarifine isim ver (en fazla 80 karakter)"
	recipe_name.max_length = 80
	recipe_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_row.add_child(recipe_name)
	recipe_button = button(recipe_row,"TARİFİ KAYDET",save_selected_recipe)
	delete_button = button(recipe_row,"TARİFİ SİL",func(): action_requested.emit("delete_recipe",{"id":selected_id}))
	active_status = label(self,"")
	active_status.add_theme_font_size_override("font_size",17)
	step_button = button(self,"SIRADAKİ ADIM",perform_current_step)
	step_button.icon = ICONS.texture("ritual")
	cancel_button = button(self,"AYİNİ İPTAL ET",func(): action_requested.emit("cancel_content",{}))
	ritual_hint = label(self,"Toplanma ve bekleme sırasında paneli kapat. Harcanan malzemeler geri gelmez.")
	confirm = ConfirmationDialog.new()
	confirm.title = "GERİ ALINAMAZ KURBAN İŞLEMİ"
	confirm.ok_button_text = "ONAYLA — YAŞAMLARINI SONLANDIR"
	confirm.cancel_button_text = "VAZGEÇ"
	confirm.confirmed.connect(func(): action_requested.emit("content_step",{"action":"sacrifice","confirmation":pending_confirmation.duplicate(true)}); pending_confirmation.clear())
	add_child(confirm)

func chosen(list: ItemList) -> Array:
	var ids: Array = []
	for index in list.get_selected_items(): ids.append(list.get_item_metadata(index))
	return ids

func unselect_id(list: ItemList, id: int) -> void:
	for index in range(list.item_count):
		if int(list.get_item_metadata(index)) == id: list.deselect(index)

func selection() -> Dictionary:
	return {"place":place.get_item_metadata(place.selected),"hour":int(hour.value),"participants":chosen(participants),"sacrifices":chosen(sacrifices)}

func sync(owner_omens) -> void:
	omens = owner_omens
	for list in [participants,sacrifices]:
		var selected: Array = chosen(list)
		list.clear()
		for npc in omens.game.villagers:
			if not omens.eligible(npc): continue
			list.add_item(str(npc.data.name))
			list.set_item_metadata(list.item_count-1,int(npc.data.id))
			if selected.has(int(npc.data.id)): list.select(list.item_count-1,false)
	refresh()

func refresh(reset: bool = false) -> void:
	if omens == null: return
	if reset:
		page = 0
		selected_id = ""
	var category_key: String = CATEGORY_KEYS[category.selected]
	var matched: Array = []
	var offset: int = 0
	while true:
		var portion: Array = omens.catalog.query(category_key,search.text,offset,100)
		matched.append_array(portion)
		if portion.size() < 100: break
		offset += 100
	if category_key == "ritual":
		for recipe in omens.recipes.values():
			if search.text.is_empty() or (str(recipe.name)+" "+str(recipe.id)).to_lower().contains(search.text.to_lower()): matched.append(recipe)
	page = clampi(page,0,maxi(0,int(ceil(matched.size()/25.0))-1))
	results.clear()
	var retained: bool = false
	for entry in matched.slice(page*25,page*25+25):
		var icon: Texture2D = ICONS.texture(category_key)
		if omens.game.life!=null:
			var custom_icon: Texture2D = omens.game.life.visuals.texture_for(str(entry.id),"icon")
			if custom_icon!=null: icon = custom_icon
		results.add_item(str(entry.name)+(" [KİLİTLİ]" if not omens.rules.available(entry) else ""),icon)
		results.set_item_metadata(results.item_count-1,entry.id)
		if entry.id == selected_id:
			retained = true
			results.select(results.item_count-1)
	if not retained: selected_id = ""
	previous_button.disabled = page == 0
	next_button.disabled = (page+1)*25 >= matched.size()
	page_label.text = "Sayfa %d · %d içerik" % [page+1,matched.size()]
	ritual_controls.visible = category_key == "ritual"
	status.text = "Son görüm: "+omens.rules.vision if not omens.rules.vision.is_empty() else ""
	status.visible = not status.text.is_empty()
	days.visible = category_key=="prophecy"
	days_label.visible = days.visible
	var state: Dictionary = omens.runner.state
	var step: Dictionary = omens.runner.current_step()
	active_status.text = "AYİN · "+str({"scheduled":"Planlandı","gathering":"Toplanılıyor","performing":"Tören sürüyor","completed":"Tamamlandı","failed":"Başarısız","cancelled":"İptal edildi"}.get(state.get("status",""),"Aktif ayin yok"))
	if not state.is_empty():
		var due: float = float(state.due)
		active_status.text += " · %s · %d. gün %02d:00 · adım %d/%d" % [state.definition.name,int(due/1440.0)+1,int(due/60.0)%24,int(state.index)+1,state.definition.steps.size()]
		if state.has("chance"): active_status.text += " · Başarı %%%d" % int(state.chance)
		if state.has("wait_until"): active_status.text += " · Kalan: %d dakika" % maxi(0,int(ceil(float(state.wait_until)-omens.game._absolute_minutes())))
	step_button.text = STEP_NAMES.get(step.get("type",""),"AKTİF ADIM YOK")
	step_button.disabled = step.is_empty() or state.has("wait_until")
	var ongoing: bool = state.get("status","") in ["scheduled","gathering","performing"]
	for control in [active_status,step_button,cancel_button,ritual_hint]: control.visible = ongoing
	show_detail()

func choose(index: int) -> void:
	if index < 0 or index >= results.item_count: return
	selected_id = str(results.get_item_metadata(index))
	var entry: Dictionary = omens.content_entry(selected_id)
	var defaults = entry.get("selection_defaults",{})
	if defaults is Dictionary:
		if defaults.get("place") in ["meeting","shrine","forest"]: place.select(["meeting","shrine","forest"].find(defaults.place))
		if omens.catalog.integer(defaults.get("hour"),0,23): hour.value = defaults.hour
		for pair in [[participants,"participants"],[sacrifices,"sacrifices"]]:
			if not defaults.get(pair[1],[]) is Array: continue
			pair[0].deselect_all()
			for item in range(pair[0].item_count):
				for value in defaults.get(pair[1],[]):
					if omens.catalog.integer(value) and int(pair[0].get_item_metadata(item)) == int(value): pair[0].select(item,false)
	show_detail()

func show_detail() -> void:
	var entry: Dictionary = omens.content_entry(selected_id)
	use_button.disabled = entry.is_empty() or entry.get("category") == "material" or not omens.rules.available(entry)
	recipe_button.disabled = entry.get("category") != "ritual"
	delete_button.disabled = not omens.recipes.has(selected_id)
	detail.text = "Bir içerik seç."
	if entry.is_empty(): return
	use_button.text = {"prophecy":"KEHANETİ İLAN ET","ritual":"AYİNİ PLANLA","spell":"BÜYÜYÜ UYGULA","offering":"ADAĞI HAZIRLA","material":"MALZEME BİLGİSİ"}.get(entry.category,"SEÇ")
	detail.text = "%s\n\n%s" % [entry.name,entry.get("description","")]
	if entry.category == "material": detail.text += "\nStok: %d" % omens.rules.amount(entry.id)
	for cost in entry.get("costs",[]): detail.text += "\nMaliyet: %d %s (stok %d)" % [int(cost.amount),WORDS.resource(cost.resource,omens.catalog.entries),omens.rules.amount(cost.resource)]
	for condition in entry.get("conditions",[]): detail.text += "\n"+WORDS.condition(condition)
	if entry.category == "ritual":
		detail.text += "\nKurban: %d · Temel başarı: %%%d" % [int(entry.get("sacrifices",0)),int(entry.get("base_chance",70))]
		for step in entry.steps:
			detail.text += "\n• "+str(STEP_NAMES.get(step.type,step.type))
			for cost in step.get("costs",[]): detail.text += " (%d %s)" % [int(cost.amount),WORDS.resource(cost.resource,omens.catalog.entries)]

func use_selected() -> void:
	if selected_id.is_empty(): return
	var entry: Dictionary = omens.content_entry(selected_id)
	match entry.get("category"):
		"prophecy": action_requested.emit("proclaim",{"kind":selected_id,"days":int(days.value)})
		"ritual": action_requested.emit("start_content",{"id":selected_id,"selection":selection()})
		"spell","offering": action_requested.emit("use_content",{"id":selected_id,"selection":selection()})

func save_selected_recipe() -> void:
	if selected_id.is_empty(): return
	action_requested.emit("save_recipe",{"id":selected_id,"name":recipe_name.text,"selection":selection()})

func perform_current_step() -> void:
	var step: Dictionary = omens.runner.current_step()
	if step.is_empty(): return
	if step.type != "sacrifice":
		action_requested.emit("content_step",{"action":step.type})
		return
	pending_confirmation = omens.runner.confirmation()
	var names: PackedStringArray = []
	for id in pending_confirmation.sacrifices: names.append(str(omens.game.villagers[int(id)].data.name))
	confirm.dialog_text = "%s yaşamını kalıcı olarak yitirecek.\nKöyün tepkisi ve suç sonuçları uygulanır.\nAyin başarısız olsa da geri gelmezler. Devam edilsin mi?" % ", ".join(names)
	confirm.popup_centered(Vector2i(620,210))
