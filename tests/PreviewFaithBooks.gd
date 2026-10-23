extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.cult_created = true
	game.books.append({"id":81,"title":"Yol Kitabı","pages":["Gece dinlen, gündüz yardımlaş."],"copies":1,"author":"player"})
	game.life.faith_books.publish(81,"sacred")
	game._open_v07(0)
	await capture("res://.test-runs/faith-writer.png")
	game._close_v07()
	game.life.panel.open_page("faith_rule",{"book":81})
	await capture("res://.test-runs/faith-rules.png")
	game.life.panel.hide()
	var person = game.villagers[1]
	person.data.curiosity=80
	game.life.state.data.known_people[str(person.data.uid)]=true
	person.position=Vector2(1250,1000)
	person.visible=true
	person.move_mode="routine"
	game.player.position=person.position+Vector2(0,20)
	preload("res://scripts/life/FaithBooksPanel.gd").question(game.life.faith_books,int(person.data.id))
	await capture("res://.test-runs/faith-question.png")
	game.queue_free()
	await process_frame
	quit(0)
