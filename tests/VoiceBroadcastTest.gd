extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var voice = load("res://scripts/life/VoiceBroadcast.gd").new()
	root.add_child(voice)
	voice.setup(null)
	voice.configure("megaphone",50)
	var bus := AudioServer.get_bus_index("SermonBroadcast")
	var success := AudioServer.get_bus_effect_count(bus) == 3
	success = success and AudioServer.get_bus_effect(bus,0) is AudioEffectHighPassFilter
	voice.configure("speaker",25)
	success = success and AudioServer.get_bus_effect_count(bus) == 4
	success = success and AudioServer.get_bus_effect(bus,3) is AudioEffectReverb
	voice.configure("normal",50)
	success = success and AudioServer.get_bus_effect_count(bus) == 0
	if FileAccess.file_exists("res://.test-runs/voice-check/sample.wav"):
		var sample := AudioStreamWAV.load_from_file("res://.test-runs/voice-check/sample.wav")
		success = success and sample != null and sample.get_length() > 0
	var fake = load("res://scripts/Game.gd").new()
	fake.voice_enabled = true
	voice.game = fake
	for i in range(8): success = success and voice.speak("Sıralı konuşma "+str(i))
	success = success and voice.queue_full() and not voice.speak("Taşan mesaj")
	voice.stop()
	success = success and voice.pending.is_empty()
	voice.game = null
	fake.free()
	voice.free()
	if success: print("VoiceBroadcastTest PASS")
	else: push_error("Audio effect routing failed")
	quit(0 if success else 1)
