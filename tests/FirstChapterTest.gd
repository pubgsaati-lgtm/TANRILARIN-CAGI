extends SceneTree
var failures: Array[String] = []
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if game.life.get("first_chapter")==null:
		push_error("Missing playable first chapter and reader follow-up")
		quit(1)
		return
	var chapter = game.life.first_chapter
	check(chapter.objective().title=="Baba yadigârı", "new journal starts at home")
	check(not chapter.read_letter().ok,"letter cannot be read remotely")
	game._v07_enter_home()
	var journal_key := InputEventKey.new()
	journal_key.keycode = KEY_N
	journal_key.pressed = true
	game.life._unhandled_key_input(journal_key)
	check(game.life.quick.visible,"journal shortcut is reachable indoors when HUD is hidden")
	game.life.quick.hide()
	check(chapter.read_letter().ok,"father letter readable at home")
	game._v07_home_action("exit",{})
	var person = game.villagers[1]
	game.life.state.data.known_people[str(person.data.uid)] = true
	game.books.append({"id":77,"title":"İlk sözler","pages":["Komşunu dinle, verdiğin sözü tut."],"copies":1,"readers":[]})
	check(chapter.reader_book(person)==-1,"unread book cannot produce a question")
	game.stand_region = game.life.state.data.region_id
	game.stand_pos = person.position
	game.stand_book = 77
	person.data.curiosity = 100
	person.data.interest = 100
	person.data.hostility = 0
	person.data.last_offer_day = -1
	check(game._v07_offer_book(person),"existing stand offers physical copy")
	check(77 in person.data.book_inventory,"reader receives book through existing stand")
	check(chapter.reader_book(person)==-1,"holding a copy is not reading it")
	game._v07_book_hour(10)
	check(chapter.reader_book(person)==-1,"starting to read is not completion")
	game.day += 2
	game._v07_book_hour(18)
	check(chapter.reader_book(person)==77,"actual reader has a question")
	game.player.position = Vector2(2400,1500)
	check(not chapter.answer(int(person.data.id),77,"listen").ok,"remote reply blocked")
	person.position = Vector2(1250,1000)
	game.player.position = person.position+Vector2(0,20)
	person.visible = true
	person.move_mode = "routine"
	var before: int = person.data.trust
	check(chapter.answer(int(person.data.id),77,"listen").ok,"nearby reader conversation succeeds")
	check(person.data.trust==before+2,"bounded conversation gain")
	check(not chapter.answer(int(person.data.id),77,"listen").ok and person.data.trust==before+2,"repeat cannot farm trust")
	game.active_save_path = "user://tanrilarin_cagi_slot_123_456_0.json"
	game._save_game()
	game.first_chapter_state = {}
	game._load_game()
	check(game.first_chapter_state.get("letter",false),"letter survives real disk reload")
	check(game.first_chapter_state.get("answers",{}).size()==1,"reader response survives real disk reload")
	check(chapter.reader_book(game.villagers[1])==-1,"answered question does not return after reload")
	game.helped_residents.append(1)
	game.life.knowledge.read_page(91003,0)
	game.sermon_count = 1
	game.villagers[1].data.follower = true
	chapter.sync()
	check(chapter.data().done.size()==chapter.STEPS.size(),"earlier actions satisfy every chapter milestone without replay")
	check(chapter.objective().kind=="İLK BÖLÜM TAMAMLANDI","completed chapter has an explicit next goal")
	game.villagers[1].data.follower = false
	check(chapter.objective().kind=="İLK BÖLÜM TAMAMLANDI","historical completion does not regress")
	chapter.show_journal()
	await process_frame
	check(game.life.quick.visible and game.life.quick.feedback.text.contains("Köyde bir yerin var"),"journal is accessible through real UI")
	check(not preload("res://scripts/life/SaveStore.gd").valid_game({"version":1,"first_chapter":{"letter":"yes"}}),"malformed chapter rejected")
	check(preload("res://scripts/life/SaveStore.gd").valid_game({"version":1}),"legacy saves remain accepted")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("FirstChapterTest: ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
