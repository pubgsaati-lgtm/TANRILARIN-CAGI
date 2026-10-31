extends SceneTree
func _initialize() -> void:
	var audio=load("res://scripts/visual/RoomLifeAudio.gd")
	if audio==null: quit(1); return
	assert(audio.levels(false,true,10,false)==Vector2.ZERO)
	assert(audio.levels(true,false,1,false)==Vector2.ZERO)
	assert(audio.levels(true,true,10,true).y<audio.levels(true,true,10,false).y)
	for kind in ["step","clink","fire","murmur"]:
		var stream=audio.make_stream(kind)
		assert(stream.data.size()>1000)
		assert(stream.data.count(0)<stream.data.size())
	print("RoomLifeAudioTest PASS")
	quit()
