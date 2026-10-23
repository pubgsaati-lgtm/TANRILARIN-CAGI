extends CanvasLayer
const CAVE = preload("res://assets/visual/exploration/cave_interior.png")
const FLOOR = preload("res://assets/visual/materials/stone.png")
const WALL = preload("res://assets/visual/materials/wall.png")
const ALTAR = preload("res://assets/packs/room-kit/altar.png")
const BOOKS = preload("res://assets/packs/dergah-kit/bookshelf.png")
const DOOR = preload("res://assets/packs/dergah-kit/door.png")
const CANDLE = preload("res://assets/packs/room-kit/candle.png")
const ROCKS = preload("res://assets/visual/props/quarry.png")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
var life
var screen: Control
var board: Control
var message: Label
var portrait: TextureRect
var actions: HFlowContainer
var title: Label
var backgrounds: Dictionary = {}
var was_paused := false
var opened := false
var facing := 0
var walk_frame := 0.0
var moving := false

func setup(system) -> void:
	life = system
	life.mystery.panel = self
	for key in ["dream_courtyard","ruined_shrine","underground_crypt","abandoned_monastery"]:
		var texture = load("res://assets/visual/mystery/"+key+".png")
		if texture is Texture2D: backgrounds[key] = texture
	layer = 160
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var shade := ColorRect.new()
	shade.color = Color(0.025,0.035,0.06,0.98)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 24
	column.offset_right = -24
	column.offset_top = 16
	column.offset_bottom = -16
	screen.add_child(column)
	title = Label.new()
	title.text = "GİZLİ GEÇİT / RÜYA  ·  Ok tuşları veya WASD ile yürü  ·  F5 kaydet"
	column.add_child(title)
	board = Control.new()
	board.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	board.custom_minimum_size = Vector2(0,220)
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.draw.connect(_draw_room)
	column.add_child(board)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.y = 70
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dialogue := HBoxContainer.new()
	column.add_child(dialogue)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(96,112)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.hide()
	dialogue.add_child(portrait)
	dialogue.add_child(message)
	actions = HFlowContainer.new()
	column.add_child(actions)
	screen.hide()

func open_chapter() -> void:
	if life.game.game_over: return
	var missing_catalog: bool = life.mystery.content.is_empty()
	if missing_catalog and life.mystery.data().mode in ["region","dream"]: life.mystery.data().mode = ""
	if not opened:
		was_paused = get_tree().paused
		get_tree().paused = true
		opened = true
	screen.show()
	_refresh()
	if missing_catalog: message.text = "Gizem kataloğu yüklenemedi. Odadan güvenle çıkarıldın; önceki seçimlerin korundu. mystery_chapter.json dosyasını Toolkit ile doğrula."

func _refresh() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	var mode: String = life.mystery.data().mode
	portrait.hide()
	if mode=="dream":
		var story: Dictionary = life.mystery.dream()
		message.text = str(story.get("name","Rüya"))+" · "+str(story.get("text",""))+" Kuzeydeki ize yürü; istediğinde uyan."
		for choice in ["listen","follow","question"]: _button(str(story.get(choice,choice)),_act.bind(choice))
	elif mode=="tomb":
		message.text = "Eski tapınak · Kuzey: kitabe; doğu: ayin taşı; güney: dönüş. Korku: %d" % int(life.mystery.data().fear)
		_button("Kitabeyi oku",func(): _act("tablet"))
		_button("Kitapla hazırla",func(): _act("prepare"))
		_button("Ayin / dinle",func(): _act("ritual"))
		_button("Düzeneği araştır",func(): _act("expose"))
	elif mode=="region":
		_region_buttons()
	else:
		message.text = "Evinde en az bir saat uyuyunca rüyaya girebilirsin. Gizli tapınak: Çamlık haritası → Fısıltı Mağarası → çözülmüş kuzey mührü. Kitap ve mum götür."
		_button("Gizli geçide gir",func():
			var response: Dictionary = life.mystery.enter_tomb()
			if response.ok: _refresh()
			message.text = response.reason)
	if mode=="":
		for region in life.mystery.content.get("regions",[]): _button(str(region.name),_enter_region.bind(str(region.id)))
	_button("Uyan" if mode=="dream" else "Dışarı dön",_leave)
	_button("Kaydet",func(): life.game._save_game(); message.text = "Konum ve seçimler kaydedildi.")
	board.queue_redraw()

func _button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	actions.add_child(button)

func _act(action: String) -> void:
	var response: Dictionary = life.mystery.act(action)
	_refresh()
	message.text = response.reason
	board.queue_redraw()

func _leave() -> void:
	var response: Dictionary = life.mystery.leave()
	message.text = response.reason
	if not response.ok: return
	screen.hide()
	opened = false
	get_tree().paused = was_paused

func _process(delta: float) -> void:
	if life==null: return
	if not opened and life.mystery.data().mode!="": open_chapter()
	if not opened: return
	title.text = "GİZEMLER · WASD / oklar: yürü · E: incele · F5: kaydet · "+life.mystery.clock_description()
	if life.game.game_over:
		life.mystery.data().mode = ""
		_leave()
		return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	moving = direction.length_squared()>0
	if moving:
		facing = (2 if direction.x>0 else 1) if absf(direction.x)>absf(direction.y) else (0 if direction.y>0 else 3)
		walk_frame += delta*8
	life.mystery.step(direction,delta)
	board.queue_redraw()

func _input(event: InputEvent) -> void:
	if not opened or not event is InputEventKey or not event.pressed: return
	if event.keycode==KEY_F5: life.game._save_game(); message.text = "Kaydedildi."
	if event.keycode==KEY_ESCAPE: _leave()
	if event.keycode==KEY_E: _act("tablet" if life.mystery.data().mode!="dream" else "listen")
	get_viewport().set_input_as_handled()

func _draw_room() -> void:
	var scale: float = minf(board.size.x/800,board.size.y/500)
	board.draw_set_transform(Vector2((board.size.x-800*scale)/2,0),0,Vector2.ONE*scale)
	var dream: bool = life.mystery.data().mode=="dream"
	var region: bool = life.mystery.data().mode=="region"
	var background := "dream_courtyard" if dream else "ruined_shrine"
	var tint := Color.WHITE
	if region:
		background = {"sanctum":"ruined_shrine","barrow":"underground_crypt","spring":"dream_courtyard","observatory":"abandoned_monastery"}.get(life.mystery.expanded().region,"ruined_shrine")
		tint = Color.from_string(str(life.mystery.entry("regions",life.mystery.expanded().region).get("color","ffffff")),Color.WHITE).lerp(Color.WHITE,0.7)
		tint = tint.darkened(float(life.mystery.expanded().room)*0.055)
	elif dream:
		tint = [Color(0.8,0.8,1),Color(0.6,0.85,1),Color(1,0.7,0.5),Color(0.8,0.65,1),Color(0.7,0.8,0.85),Color(0.6,0.65,1)][int(life.mystery.expanded().dream_count+5)%6]
	board.draw_texture_rect(backgrounds.get(background,CAVE),Rect2(30,50,740,430),false,tint)
	for column in life.mystery.obstacles():
		board.draw_texture_rect(ROCKS,column,false,Color("b8b0c5") if dream else Color("b9b6a8"))
	var font := ThemeDB.fallback_font
	board.draw_circle(Vector2(400,100),36,Color("b4b8ea"))
	if not dream: board.draw_texture_rect(BOOKS,Rect2(345,65,110,95),false)
	board.draw_string(font,Vector2(345,62),"IŞIK" if dream else "ESKİ KİTABE",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color.WHITE)
	if not dream:
		board.draw_texture_rect(ALTAR,Rect2(650,125,100,90),false)
		board.draw_texture_rect(CANDLE,Rect2(637,120,24,40),false)
		board.draw_texture_rect(CANDLE,Rect2(737,120,24,40),false)
		board.draw_string(font,Vector2(638,105),"AYİN TAŞI",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
	if region and not life.mystery.encounter().is_empty():
		board.draw_texture_rect(CANDLE,Rect2(80,120,40,70),false,Color(0.7,0.8,1))
		board.draw_circle(Vector2(100,150),32,Color(0.5,0.65,1,0.18))
		board.draw_string(font,Vector2(50,105),"KARŞILAŞMA",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	board.draw_texture_rect(DOOR,Rect2(365,395,70,80),false,Color(0.7,0.85,0.8))
	board.draw_string(font,Vector2(363,490),"DÖNÜŞ",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
	if life.mystery.data().mode!="":
		var at := Vector2(life.mystery.data().x,life.mystery.data().y)
		CHARACTER.paint(board,at,CHARACTER.PLAYER_PROFILE,0,facing,int(walk_frame)%4 if moving else 0)
	board.draw_set_transform(Vector2.ZERO)


func _enter_region(id: String) -> void:
	var response: Dictionary = life.mystery.enter_region(id)
	_refresh()
	message.text = response.reason

func _region_buttons() -> void:
	var record: Dictionary = life.mystery.expanded()
	var current: Dictionary = life.mystery.room()
	message.text = str(current.name)+" · Oda %d / 3 · Kuzey: yazıt ve ileri geçit. Batı: karşılaşma. Doğu: ayin. Güney: geri geçit." % (int(record.room)+1)
	_button("Yazıtı oku",_act.bind("tablet"))
	if int(record.room)<2: _button("Sonraki oda ↑",_act.bind("next"))
	if int(record.room)>0: _button("Önceki oda ↓",_act.bind("previous"))
	var event: Dictionary = life.mystery.encounter()
	if not event.is_empty():
		message.text += "\n"+str(event.name)+": "+str(event.text)
		var archetype: String = {"whisper":"cin","scribe":"cin","mourner":"ruh","keeper":"ruh","reed":"peri","double":"peri","bell":"melek","watcher":"melek"}.get(event.id,"")
		var path := "res://assets/visual/mystery/encounter_"+archetype+".png"
		if ResourceLoader.exists(path):
			portrait.texture = load(path)
			portrait.show()
		if record.encounters.has(event.id): message.text += " [Kaydedildi: "+str(record.encounters[event.id])+"]"
		else:
			_button("Paylaş (1 "+life.mystery.item_name(event.item)+")",_act.bind("encounter:gentle"))
			_button("İzleri araştır",_act.bind("encounter:investigate"))
			_button("Zorla (10 mana)",_act.bind("encounter:force"))
	if int(record.room)==2:
		for ritual in life.mystery.region_rituals():
			var label: String = str(ritual.name)
			if record.rituals.has(ritual.id): label += " ["+("tamamlandı" if record.rituals[ritual.id]=="success" else "başarısız")+"]"
			elif record.selected==ritual.id: label = "● "+label
			_button(label,_act.bind("select:"+str(ritual.id)))
		if record.selected!="":
			_button("Kitapla hazırla",_act.bind("prepare"))
			for symbol in {"ring":"Halka","sun":"Güneş","wave":"Dalga","leaf":"Yaprak","star":"Yıldız"}:
				_button({"ring":"Halka","sun":"Güneş","wave":"Dalga","leaf":"Yaprak","star":"Yıldız"}[symbol],_act.bind("symbol:"+symbol))
	_button("Geçitte 1 saat bekle",_act.bind("wait"))
	_button("Geçitte sakinleş (20 dk)",_act.bind("calm"))
