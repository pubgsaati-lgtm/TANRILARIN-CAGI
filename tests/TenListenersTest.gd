extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size=Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	var fixture=load("res://tools/ConversationPlaytest.gd")
	print("Fixture start ",Time.get_ticks_msec())
	assert(fixture.prepare(game))
	print("Fixture ready ",Time.get_ticks_msec())
	for frame in range(3):
		await process_frame
		print("Frame ",frame," at ",Time.get_ticks_msec())
	assert(game.v07_home.guest_frame.size()==10,"10 distinct live guests")
	assert(game.life.conversation.audience().size()==10,"10 actual listeners")
	var elder_count := 0
	for person in game.villagers:
		if int(person.data.age)>=60 and person.data.gender=="male": elder_count+=1
	assert(elder_count>=1 and not game.v07_home.guest_animations.is_empty(),"new elder is rendered indoors")
	assert(game.life.conversation.give_floor(int(game.life.conversation.waiting()[0])).ok)
	assert(game.life.state.restore(game.life.state.snapshot()).is_empty(),"fixture save schema valid")
	if DisplayServer.get_name()!="headless":
		game.life.conversation_panel.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/ten-listeners.png")
	game.free()
	print("TenListenersTest PASS")
	quit()
