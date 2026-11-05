extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	var models=["qoy10","qoy4","qoy7","qoy5","qoy8","qoy9","elder","founder"]
	for i in range(8): game.villagers[i].data.animation_actor=models[i]
	assert(preload("res://tools/ConversationPlaytest.gd").prepare(game,"karakuyu.toolkit_ready_dergah_1",8))
	var demo=preload("res://tools/LodgeDanceDemo.gd").new()
	demo.name="LodgeDanceDemo"
	demo.game=game
	game.add_child(demo)
	assert(demo.clips.size()==8)
	assert(game.life.conversation.send("Oynayın","speaker",50).ok)
	assert(demo.dancing)
	assert(game.life.conversation.waiting().is_empty())
	var home=game.v07_home
	assert(home.guest_frame.size()==8)
	for guest in home.guest_frame:
		assert(demo.animate_guest(home,guest,0.2))
		var anim=home.guest_animations[str(guest.id)]
		assert(anim.clip==demo.clips[anim.actor])
		assert(not anim.seated)
		assert(anim.texture(anim.actor,anim.clip)!=null)
	assert(demo.play_music("normal",50).contains("Megafon"))
	assert(demo.play_music("speaker",50).contains("çalıyor"))
	assert(demo.music.playing)
	assert(demo.music.bus==game.life.voice.bus_name)
	assert(game.life.conversation.send("durun","speaker",50).ok)
	assert(not demo.dancing)
	for anim in home.guest_animations.values(): assert(anim.requested_action.is_empty())
	assert(game.life.conversation.send("Dans edin lan köpekler!","speaker",50).ok)
	assert(demo.dancing)
	demo.stop_music()
	assert(not demo.music.playing)
	if DisplayServer.get_name()!="headless":
		await create_timer(1).timeout
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png("res://.test-runs/dance-demo.png")
	game.life.conversation.data().active=false
	demo._process(0.1)
	assert(not demo.dancing)
	print("LodgeDanceDemoTest PASS · 8 models, start/stop, MP3, cleanup")
	quit()
