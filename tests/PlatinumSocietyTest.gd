extends SceneTree
var emitted: Array = []
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var panel = game.v08_panel
	panel.sync(game.society,game.villagers)
	panel.show()
	var view = panel.platinum_view
	for letter in "ÇĞİÖŞÜçğıöşü":
		assert(view.BODY.has_char(letter.unicode_at(0)),"Missing Turkish body glyph")
		assert(view.TITLE.has_char(letter.unicode_at(0)),"Missing Turkish heading glyph")
	panel.action_requested.connect(func(action,payload): emitted.append([action,payload]))
	view.declare.pressed.emit()
	assert(emitted.back()==["doctrine",{"values":["paylasim","bilgi","baris"]}])
	panel.doctrine_choices[1].select(0)
	view.refresh()
	assert(view.declare.disabled,"Duplicate principles must be blocked")
	panel.doctrine_choices[1].select(1)
	view.refresh()
	assert(not view.declare.disabled)
	for i in range(6):
		view.nav[i].pressed.emit()
		assert(panel.tabs.current_tab==i)
		assert(view.doctrine.visible==(i==0))
		assert(panel.tabs.visible==(i!=0))
	for resolution in [Vector2(1280,720),Vector2(1920,1080),Vector2(1024,768)]:
		view.size=resolution
		view.fit_canvas()
		assert(view.canvas.position.x>=0 and view.canvas.position.y>=0)
		assert(view.canvas.position+view.canvas.size*view.canvas.scale<=resolution+Vector2.ONE)
	game.society.doctrine.assign(["paylasim","bilgi","baris"])
	panel.sync(game.society,game.villagers)
	assert(view.declare.disabled,"Declared doctrine remains immutable")
	game.free()
	print("PLATINUM PASS: Turkish glyphs, original signals, duplicate prevention, immutable doctrine, six tabs, aspect ratios")
	quit()
