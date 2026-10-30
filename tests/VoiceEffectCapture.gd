extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var voice = load("res://scripts/life/VoiceBroadcast.gd").new()
	root.add_child(voice)
	voice.setup(null)
	voice.set_process(false)
	var sample := AudioStreamWAV.load_from_file("res://.test-runs/audio-modes/source.wav")
	assert(sample!=null)
	AudioServer.set_bus_mute(0,true)
	for mode in ["normal","megaphone","speaker"]:
		voice.configure(mode,80)
		var bus := AudioServer.get_bus_index("SermonBroadcast")
		var record := AudioEffectRecord.new()
		record.format=AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(bus,record)
		record.set_recording_active(true)
		voice.player.stream=sample
		voice.player.play()
		await create_timer(sample.get_length()+0.8).timeout
		record.set_recording_active(false)
		var captured := record.get_recording()
		assert(captured!=null and captured.data.size()>1000)
		assert(captured.save_to_wav("res://.test-runs/audio-modes/"+mode+".wav")==OK)
		print("CAPTURED ",mode," samples ",captured.data.size())
	voice.free()
	print("VoiceEffectCapture PASS")
	quit()
