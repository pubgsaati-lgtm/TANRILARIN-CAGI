extends VBoxContainer

const OMENS = preload("res://scripts/Omens.gd")
signal action_requested(action_name: String, payload: Dictionary)
var forecast: OptionButton
var days: SpinBox
var place: OptionButton
var hour: SpinBox
var offering: OptionButton
var participants: ItemList
var summary: Label
var history: Label

func _label(message: String) -> Label:
	var result: Label = Label.new()
	result.text = message
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(result)
	return result

func _option(values: Dictionary) -> OptionButton:
	var option: OptionButton = OptionButton.new()
	for key in values:
		option.add_item(values[key])
		option.set_item_metadata(option.item_count-1,key)
	add_child(option)
	return option

func _number(minimum: int, maximum: int, initial: int) -> SpinBox:
	var control: SpinBox = SpinBox.new()
	control.min_value = minimum
	control.max_value = maximum
	control.value = initial
	add_child(control)
	return control

func _button(message: String, callback: Callable) -> void:
	var control: Button = Button.new()
	control.text = message
	control.custom_minimum_size.y = 36
	control.pressed.connect(callback)
	add_child(control)

func _ready() -> void:
	add_theme_constant_override("separation",8)
	summary = _label("")
	_label("KEHANET · Hangi olay kaç gün içinde gerçekleşecek? Zaten yağan yağmur/kar ilan edilemez.")
	forecast = _option(OMENS.EVENTS)
	days = _number(1,3,3)
	_button("KEHANETİ İLAN ET",func(): action_requested.emit("proclaim",{"kind":forecast.get_item_metadata(forecast.selected),"days":int(days.value)}))
	_button("KEHANET TUTMADI: YANILDIĞINI KABUL ET",func(): action_requested.emit("explain",{"choice":"admit"}))
	_button("KEHANET TUTMADI: MECAZ OLDUĞUNU SÖYLE",func(): action_requested.emit("explain",{"choice":"reinterpret"}))
	_label("RİTÜEL · Mekân, saat (0–23) ve adak seç. Saat geçtiyse yarına planlanır. Adak hemen ayrılır; başarısızlıkta geri gelmez.")
	place = _option(OMENS.PLACES)
	hour = _number(0,23,20)
	offering = _option(OMENS.OFFERINGS)
	_label("Katılımcılar · 1–5 mürit seç; Ctrl ile çoklu seçim. En az 30 sadakat gerekir.")
	participants = ItemList.new()
	participants.select_mode = ItemList.SELECT_MULTI
	participants.custom_minimum_size.y = 110
	add_child(participants)
	_button("RİTÜELİ PLANLA",_schedule)
	_label("Müritler bir oyun saati önce yürümeye başlar. Başlangıçta işaretli alanda ol ve 20 oyun dakikası kal. Zaman atlamak kimseyi ışınlamaz.")
	history = _label("")

func _schedule() -> void:
	var ids: Array = []
	for index in participants.get_selected_items():
		ids.append(participants.get_item_metadata(index))
	action_requested.emit("ritual",{"place":place.get_item_metadata(place.selected),"hour":int(hour.value),"offering":offering.get_item_metadata(offering.selected),"participants":ids})

func sync(omens) -> void:
	var chosen: Array = []
	for index in participants.get_selected_items():
		chosen.append(participants.get_item_metadata(index))
	participants.clear()
	for npc in omens.game.villagers:
		if bool(npc.data.get("follower",false)) and not bool(npc.data.get("dead",false)) and int(npc.data.get("loyalty",0)) >= 30:
			participants.add_item("%s · Sadakat %d" % [npc.data["name"],npc.data["loyalty"]])
			participants.set_item_metadata(participants.item_count-1,int(npc.data["id"]))
			if chosen.has(int(npc.data["id"])):
				participants.select(participants.item_count-1,false)
	var states: Dictionary = {"pending":"Gerçekleşmesi bekleniyor","fulfilled":"Gerçekleşti","explanation":"Açıklama bekleniyor","resolved":"Açıklandı","scheduled":"Planlandı","gathering":"Toplanılıyor","performing":"Tören sürüyor","succeeded":"Başarılı","failed":"Başarısız"}
	summary.text = "Kehanet: %s · Ritüel: %s" % [states.get(omens.prophecy.get("status",""),"Yok"),states.get(omens.ritual.get("status",""),"Yok")]
	if not omens.prophecy.is_empty():
		var deadline: float = float(omens.prophecy["deadline"])
		summary.text += "\n%s için son zaman: %d. gün %02d:%02d" % [OMENS.EVENTS[omens.prophecy["kind"]],int(deadline/1440.0)+1,int(deadline/60.0)%24,int(deadline)%60]
	if not omens.ritual.is_empty():
		var due: float = float(omens.ritual["due"])
		summary.text += "\n%s: %d. gün %02d:00" % [OMENS.PLACES[omens.ritual["place"]],int(due/1440.0)+1,int(due/60.0)%24]
	history.text = "SONUÇLAR\n"+"\n".join(omens.journal)
