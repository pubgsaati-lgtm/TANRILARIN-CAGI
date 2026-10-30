extends Node

var game
var pending: Array[Dictionary] = []
var player: AudioStreamPlayer
var mode := "normal"
var level := 50
var process_id := -1
var output := ""
var started := 0
var bus_name := "SermonBroadcast"
var playback_mode := "normal"
var playback_level := 50

func setup(owner_game) -> void:
	game = owner_game
	if AudioServer.get_bus_index(bus_name) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,bus_name)
	player = AudioStreamPlayer.new()
	player.bus = bus_name
	add_child(player)
	configure("normal",50)

func configure(next_mode: String, volume: int) -> void:
	mode = next_mode
	level = clampi(volume,0,100)
	if player!=null and (player.playing or not output.is_empty()): return
	apply_effects(mode,level)

func apply_effects(effect_mode: String, effect_level: int) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus<0:
		AudioServer.add_bus(); bus=AudioServer.bus_count-1; AudioServer.set_bus_name(bus,bus_name)
	player.bus=bus_name
	AudioServer.set_bus_bypass_effects(bus,false)
	for index in range(AudioServer.get_bus_effect_count(bus)-1,-1,-1): AudioServer.remove_bus_effect(bus,index)
	if effect_mode != "normal":
		var high := AudioEffectHighPassFilter.new()
		high.cutoff_hz = 500 if effect_mode == "megaphone" else 220
		AudioServer.add_bus_effect(bus,high)
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 2700 if effect_mode == "megaphone" else 4400
		AudioServer.add_bus_effect(bus,low)
		var distortion := AudioEffectDistortion.new()
		distortion.mode = AudioEffectDistortion.MODE_ATAN
		distortion.drive = 0.65 if effect_mode == "megaphone" else 0.35
		distortion.pre_gain = 9 if effect_mode == "megaphone" else 5
		distortion.post_gain = 2
		AudioServer.add_bus_effect(bus,distortion)
		if effect_mode == "speaker":
			var reverb := AudioEffectReverb.new()
			reverb.wet = 0.4
			reverb.dry = 0.85
			reverb.room_size = 0.8
			reverb.damping = 0.45
			AudioServer.add_bus_effect(bus,reverb)
	player.volume_db = linear_to_db(maxf(0.001,effect_level/100.0))

func queue_full() -> bool:
	return pending.size()>=8

func speak(message: String) -> bool:
	if game==null or not game.voice_enabled: return true
	if queue_full(): return false
	pending.append({"text":message,"mode":mode,"level":level})
	return true

func synthesize(message: String) -> bool:
	if not game.voice_enabled: return true
	if OS.get_name() != "Windows" or DisplayServer.get_name()=="headless": return false
	var folder := ProjectSettings.globalize_path("user://voice")
	DirAccess.make_dir_recursive_absolute(folder)
	output = folder.path_join(("male-tr-v2:"+message).sha256_text()+".wav")
	if FileAccess.file_exists(output+".ready"):
		play_wave()
		return true
	if FileAccess.file_exists(output+".error"): DirAccess.remove_absolute(output+".error")
	var request_path := folder.path_join("request.json")
	var file := FileAccess.open(request_path,FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify({"text":message.substr(0,450),"output":output,"gender":"Male"}))
	file.close()
	var helper := ProjectSettings.globalize_path("res://tools/SynthesizeSpeech.ps1")
	process_id = OS.create_process("powershell.exe",PackedStringArray(["-NoProfile","-NonInteractive","-ExecutionPolicy","RemoteSigned","-WindowStyle","Hidden","-File",helper,"-InputPath",request_path]),false)
	started = Time.get_ticks_msec()
	return process_id > 0

func play_wave() -> void:
	var stream := AudioStreamWAV.load_from_file(output)
	if stream != null:
		apply_effects(playback_mode,playback_level)
		player.stream = stream
		player.play()
	if FileAccess.get_file_as_string(output+".ready") == "default": game._toast("Türkçe ses bulunamadı; varsayılan sistem sesi kullanılıyor.")
	output = ""
	process_id = -1

func _process(_delta: float) -> void:
	if output.is_empty():
		if player!=null and not player.playing and not pending.is_empty():
			var next: Dictionary = pending.pop_front()
			playback_mode=str(next.mode)
			playback_level=int(next.level)
			apply_effects(playback_mode,playback_level)
			if not synthesize(str(next.text)) and game!=null: game._toast("Ses üretimi kullanılamıyor; sohbet metinle devam ediyor.")
		return
	if FileAccess.file_exists(output+".ready"):
		play_wave()
	elif FileAccess.file_exists(output+".error") or Time.get_ticks_msec()-started > 30000:
		stop()
		game._toast("Türkçe erkek sistem sesi bulunamadı veya ses üretilemedi. Sohbet metinle devam ediyor.")

func stop() -> void:
	pending.clear()
	if process_id > 0 and OS.is_process_running(process_id): OS.kill(process_id)
	process_id = -1
	output = ""
	if player != null: player.stop()

func _exit_tree() -> void: stop()
