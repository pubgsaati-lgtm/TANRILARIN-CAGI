extends Node
## One loop and one private bus per home, reused indoors and outdoors.
const SETTINGS_PATH := "user://interior_atmosphere.cfg"
var room
var room_sounds
var player: AudioStreamPlayer
var filter: AudioEffectLowPassFilter
var bus_name := ""
var settings: Dictionary = {}
var panel: PanelContainer
var lamp_list: VBoxContainer
var refresh_wait := 0.0

func setup(home) -> void:
	room = home
	if player != null: return
	settings = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/interior_atmosphere.json"))
	var saved := ConfigFile.new()
	if saved.load(SETTINGS_PATH)==OK:
		for key in ["rain_gain","indoor_gain","muffling"]:
			settings[key] = clampf(float(saved.get_value("audio",key,settings[key])),0,1)
	bus_name = "InteriorRain_"+str(get_instance_id())
	AudioServer.add_bus()
	var index := AudioServer.bus_count-1
	AudioServer.set_bus_name(index,bus_name)
	filter = AudioEffectLowPassFilter.new()
	AudioServer.add_bus_effect(index,filter)
	player = AudioStreamPlayer.new()
	player.bus = bus_name
	player.stream = rain_stream(int(settings.rain_seed))
	add_child(player)
	room_sounds=preload("res://scripts/visual/RoomLifeAudio.gd").new()
	add_child(room_sounds)
	room_sounds.setup(room)
	build_controls()

static func rain_stream(seed_value: int) -> AudioStreamWAV:
	# Deterministic broad rain bed plus short droplets; real PCM, no silent stub.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var samples := 22050*4
	var bytes := PackedByteArray()
	bytes.resize(samples*2)
	var body := 0.0
	var drop := 0.0
	for i in samples:
		var noise := rng.randf_range(-1,1)
		body = lerpf(body,noise,0.18)
		if rng.randf()<0.003: drop = rng.randf_range(0.15,0.7)
		drop *= 0.93
		var value := clampf(body*0.7+noise*0.12+drop*sin(i*1.9),-1,1)
		bytes.encode_s16(i*2,int(value*25000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = samples
	return stream

func save_settings() -> void:
	var saved := ConfigFile.new()
	for key in ["rain_gain","indoor_gain","muffling"]: saved.set_value("audio",key,settings[key])
	saved.save(SETTINGS_PATH)

func apply_rain(rain: float, indoors: bool) -> void:
	var gain := clampf(rain,0,1)*float(settings.rain_gain)
	if indoors: gain *= float(settings.indoor_gain)
	filter.cutoff_hz = lerpf(float(settings.outdoor_cutoff_hz),float(settings.indoor_cutoff_hz),float(settings.muffling) if indoors else 0.0)
	player.volume_db = linear_to_db(maxf(0.00001,gain))
	if gain<=0.001:
		player.stop()
	elif not player.playing: player.play()

func _process(delta: float) -> void:
	if room==null or player==null: return
	var rain := 0.0
	if room.life!=null and room.life.game!=null and room.life.game.climate!=null:
		rain = float(room.life.game.climate.rain)
	apply_rain(rain,room.life!=null and room.life.game!=null and room.life.game.inside_home)
	refresh_wait -= delta
	if panel.visible and refresh_wait<=0:
		refresh_wait = 0.5
		refresh_lamps()

func build_controls() -> void:
	var button := Button.new()
	button.text = "IŞIK / HAVA"
	button.tooltip_text = "Lambaları ve yağmur sesini ayarla"
	button.position = Vector2(1080,76)
	button.size = Vector2(164,32)
	room.add_child(button)
	panel = PanelContainer.new()
	panel.position = Vector2(908,115)
	panel.custom_minimum_size = Vector2(336,220)
	panel.visible = false
	room.add_child(panel)
	button.pressed.connect(func(): panel.visible = not panel.visible; refresh_lamps())
	var column := VBoxContainer.new()
	panel.add_child(column)
	var ambience_label=Label.new()
	ambience_label.text="Ortam sesleri"
	build_preview_controls(column)
	column.add_child(ambience_label)
	var ambience_gain=HSlider.new()
	ambience_gain.max_value=1.0
	ambience_gain.step=0.05
	ambience_gain.value=room_sounds.gain
	column.add_child(ambience_gain)
	ambience_gain.value_changed.connect(room_sounds.set_gain)
	for entry in [["Yağmur sesi","rain_gain"],["İç mekân ses düzeyi","indoor_gain"],["Duvarların ses yalıtımı","muffling"]]:
		var label := Label.new()
		label.text = entry[0]
		column.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.05
		slider.value = settings[entry[1]]
		slider.tooltip_text = entry[0]
		column.add_child(slider)
		var key: String = entry[1]
		slider.value_changed.connect(func(value): settings[key] = value; save_settings())
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(320,150)
	column.add_child(scroller)
	lamp_list = VBoxContainer.new()
	lamp_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(lamp_list)

func refresh_lamps() -> void:
	# Do not rebuild focused controls each poll; rebuild only after a room/layout change.
	var lamps: Array[Dictionary] = []
	for item in room.furniture:
		if item.get("effect",{}).get("kind","")=="candle" and item.effect.get("enabled",false): lamps.append(item)
	var signature := str(lamps.hash())
	if lamp_list.get_meta("signature","")==signature: return
	lamp_list.set_meta("signature",signature)
	for child in lamp_list.get_children():
		lamp_list.remove_child(child)
		child.queue_free()
	for index in lamps.size():
		var item: Dictionary = lamps[index]
		var toggle := CheckButton.new()
		toggle.text = "Lamba %d" % [index+1]
		toggle.button_pressed = item.get("lamp_on",true)
		lamp_list.add_child(toggle)
		toggle.toggled.connect(func(enabled):
			preload("res://scripts/life/InteriorLamps.gd").set_enabled(room,item,enabled)
			lamp_list.set_meta("signature","")
			room.queue_redraw())

func _exit_tree() -> void:
	if player!=null:
		player.stop()
		player.stream = null
		player.bus = &"Master"
	var index := AudioServer.get_bus_index(bus_name)
	if index>0: AudioServer.remove_bus(index)

func preview_controller():
	if room.life==null or room.life.game==null: return null
	for child in room.life.game.get_children():
		if child.has_method("set_panel_hour") and child.has_method("set_panel_weather"): return child
	return null

func build_preview_controls(column: VBoxContainer) -> void:
	# Available in isolated toolkit runs, never changes a normal player's clock.
	var path := ProjectSettings.globalize_path("user://")
	if not ("toolkit-play-" in path or "conversation-play-" in path): return
	var title := Label.new()
	title.text="DENEME · Saat / hava"
	column.add_child(title)
	var hours := OptionButton.new()
	for name in ["Saat seç…","Sabah · 08:00","Öğle · 12:00","Akşam · 18:00","Gece · 23:00"]: hours.add_item(name)
	hours.tooltip_text="Deneme dünyasında zamanı ileri alır; NPC yaşamı da ilerler."
	column.add_child(hours)
	hours.item_selected.connect(func(index):
		var controller=preview_controller()
		if controller!=null and index>0: controller.set_panel_hour([8,12,18,23][index-1]))
	var weather := OptionButton.new()
	for name in ["Toolkit hava ayarı","Açık","Bulutlu","Yağmur","Kar","Sis"]: weather.add_item(name)
	column.add_child(weather)
	weather.item_selected.connect(func(index):
		var controller=preview_controller()
		if controller!=null: controller.set_panel_weather(["auto","clear","cloudy","rain","snow","fog"][index]))
