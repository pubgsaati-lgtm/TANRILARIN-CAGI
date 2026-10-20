extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text==caption: return node
	for child in node.get_children():
		var found := find_button(child,caption)
		if found!=null: return found
	return null
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game._open_v07(0)
	var hub = game.v07_hub
	hub.book_title.text = "Kısa Deneme"
	hub.page_left.text = "Merhamet birlik ve umut."
	hub.page_right.text = ""
	hub._finish_book()
	check(game.books.is_empty(),"four words cannot create a full book")
	check(hub.page_left.text=="Merhamet birlik ve umut.","rejected draft is preserved")
	game._close_v07()
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.v07_home.actor_position = Vector2(670,420)
	game._open_v07(0)
	hub.page_left.text = "Merhamet birlik ve umut insanları bir araya getirir. ".repeat(6)
	hub._finish_book()
	check(game.books.is_empty(),"writing is not instant")
	game._advance_time(60)
	check(game.books.size()==1,"writing finishes after time at a desk")
	if game.books.size()==1:
		var identifier: int = game.books[0].id
		check(game.books[0].pages[0].begins_with("Merhamet birlik ve umut"),"actual editor text saved")
		var coins: int = game.coins
		game._open_v07(0)
		hub._selected_book(0)
		hub.copies.value = 2
		hub._copy_book()
		check(game.books[0].copies==1,"copying is not instant")
		game._advance_time(60)
		check(game.books[0].copies==3 and game.coins==coins-2,"copy UI charges gold and creates copies")
		game._v07_home_action("exit",{})
		game.player.position = game.life.zones.center("karakuyu","meeting")
		game._open_v07(0)
		hub._selected_book(0)
		var stand := find_button(hub,"KİTAP STANDI KUR")
		check(stand!=null,"stand button exists")
		if stand!=null: stand.pressed.emit()
		check(not game.stand_active,"stand construction is not instant")
		game._advance_time(30)
		check(game.stand_active and is_instance_valid(game.stand_model),"stand button creates world stand")
		for person in game.villagers: person.position = game.stand_pos+Vector2(500,500)
		var reader = game.villagers[0]
		reader.visible = true
		reader.position = game.stand_pos
		reader.data.merge({"dead":false,"curiosity":100,"interest":100,"hostility":0,"last_offer_day":-1,"book_inventory":[],"read_books":{}},true)
		game._v07_book_stand()
		check(identifier in reader.data.book_inventory,"nearby interested NPC receives book")
		check(game.books[0].copies==2,"handout consumes one copy")
		game._v07_book_hour(10)
		game.day += 3
		game._v07_book_hour(10)
		check(reader.data.read_books.has(str(identifier)),"NPC completes reading later")
		game._save_game()
		game._load_game()
		check(game.books.size()==1 and game.stand_active,"book and stand survive disk reload")
		game.life.regions.capture_current()
		game.life.regions.load_region("sile")
		check(game.stand_active and game.stand_model==null,"stand stays in original village")
		check(not game._v07_offer_book(game.villagers[0]),"cannot distribute stand books remotely")
		game.life.regions.load_region("karakuyu")
		check(is_instance_valid(game.stand_model),"stand restored on returning home")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("ShortBookStandTest PASS: editor, four words, copying, stand button, NPC handout, reading, save/load")
	quit(0 if failures.is_empty() else 1)
