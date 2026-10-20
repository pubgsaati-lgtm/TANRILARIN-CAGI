extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size=Vector2i(1440,810)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.life.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.cult_created=true
	game.player.position=Vector2(1250,900)
	game.life.community.enable()
	game.life.social_groups.initialize()
	for index in range(3):
		var person=game.villagers[index]
		game.life.state.data.known_people[str(person.data.uid)]=true
		person.position=game.player.position+Vector2(10+index*10,0)
		person.visible=true; person.move_mode="routine"; person.data.inside=false
		person.data.follower=true; person.data.trust=80; person.data.loyalty=10; person.data.doubt=90
	game.life.social_groups.advance(game.life.state.now()+1440)
	game.life.politics.advance(game.life.state.now()+1440)
	game.sermon_count=1
	game.life.politics.after_sermon([game.villagers[0],game.villagers[1]])
	game.life.politics.explain(0)
	for index in range(24): game.life.leadership.event("preview:"+str(index),"help")
	for branch in game.life.leadership.SCHEMA.BRANCHES: game.life.leadership.unlock(branch)
	game.life.consequences.observe("aid",str(game.villagers[0].data.uid),"preview-aid")
	game.life.consequences.advance(game.life.state.now()+1000)
	game.life.history.record("preview","Topluluk kuruldu","Karakuyu meydanında ilk buluşma gerçekleşti.","milestone")
	game.info_toast.hide()
	for page in ["leadership","politics","consequences","history"]:
		game.life.open(page)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/new-"+page+".png")
		game.life.close()
	game.free()
	quit()
