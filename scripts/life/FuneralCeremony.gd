extends PanelContainer
var service
var caption: Label
var accept: Button
var decline: Button
var current := ""
var action := ""
var decision_uid := ""
var decision_seconds := 0.0
func _ready() -> void:
	z_index = 85
	position = Vector2(330,110)
	custom_minimum_size = Vector2(470,110)
	var box := VBoxContainer.new()
	add_child(box)
	caption = Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.x = 460
	box.add_child(caption)
	var row := HBoxContainer.new()
	box.add_child(row)
	accept = Button.new()
	accept.custom_minimum_size = Vector2(220,42)
	row.add_child(accept)
	decline = Button.new()
	decline.custom_minimum_size = Vector2(220,42)
	row.add_child(decline)
	accept.pressed.connect(_accept)
	decline.pressed.connect(_decline)
	hide()
func _accept() -> void:
	var reply: Dictionary
	match action:
		"invite": reply = service.respond(current,true)
		"start": reply = service.start(current)
		"amin": reply = service.amin(current)
		_: return
	service.game._event(reply.reason)
func _decline() -> void:
	if action=="invite": service.respond(current,false)
	elif action=="amin":
		var record: Dictionary = service.active_record()
		record.invitation = "substitute"
		service.advance(service.state.now())
func _process(_delta: float) -> void:
	if service.state==null: return
	service.advance(service.state.now())
	var record: Dictionary = service.invitation()
	action = "invite"
	if record.is_empty():
		record = service.active_record()
		action = "stage"
	if record.is_empty():
		for candidate in service.life.powers.data().deaths.values():
			if candidate.region==service.state.data.region_id and candidate.get("invitation","")=="accepted" and not candidate.buried:
				record = candidate
				action = "start"
				break
	visible = not record.is_empty() and not service.game.game_over and not service.life.panel.visible and not service.game._dialog_active()
	if not visible: return
	current = str(record.uid)
	if action=="stage" and record.funeral_stage=="amin" and record.invitation=="accepted": action = "amin"
	if action=="amin":
		if decision_uid!=current:
			decision_uid = current
			decision_seconds = 0
		decision_seconds += _delta
		if decision_seconds>=45:
			record.invitation = "substitute"
			service.advance(service.state.now())
			return
	else:
		decision_uid = ""
		decision_seconds = 0
	var nearby: bool = not service.game.inside_home and service.game.player.position.distance_to(service.life.burials.position_for(record))<=110
	caption.text = str(record.name)+" · "+str({"queued":"Cenaze çağrısı — mezarlıkta buluşma","carry":"Kefenli cenaze mezarlığa taşınıyor","dig":"Mezar kazılıyor","lower":"Beyaz kefen mezara indiriliyor","cover":"Toprak örtülüyor","prayer":"Cenaze duası · 10 oyun dakikası","amin":"Dua tamamlandı · Amin","done":"Defin tamamlandı"}.get(record.funeral_stage,""))
	accept.visible = action!="stage"
	decline.visible = action in ["invite","amin"]
	accept.disabled = action in ["start","amin"] and not nearby
	accept.text = {"invite":"Cenazeyi yöneteceğim","start":"Defin başlasın","amin":"Amin"}.get(action,"")
	decline.text = "Vekil imam yönetsin" if action=="invite" else "Vekil imam tamamlasın"
	if action in ["start","amin"] and not nearby: caption.text += "\nMezarlığa yaklaş."
	if action=="amin": caption.text += "\nYanıt gelmezse vekil imam %d saniye sonra tamamlar." % maxi(0,45-int(decision_seconds))
