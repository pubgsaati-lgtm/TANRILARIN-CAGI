extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if game.life.get("activities")==null:
		push_error("Physical activities service missing")
		quit(1)
		return
	game._v07_action("finish_book",{"title":"Kısa","pages":["Merhamet birlik ve umut."]})
	assert(game.books.is_empty())
	assert(not game.life.activities.active())
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.v07_home.actor_position = Vector2(670,420)
	var passage := "Merhamet birlik ve umut insanları bir araya getirir. ".repeat(6)
	game._v07_action("finish_book",{"title":"Deneme","pages":[passage]})
	assert(game.life.activities.active())
	assert(game.books.is_empty())
	game._save_game()
	game._load_game()
	assert(game.inside_home and game.life.activities.at_desk())
	game._advance_time(60)
	assert(game.books.size()==1)
	game._advance_time(60)
	assert(game.books.size()==1)
	game._v07_home_action("exit",{})
	var trust: int = game.society.council
	game.player.position = Vector2(100,100)
	game.society.action("rival_peace",{})
	assert(game.society.council==trust and not game.life.activities.active())
	game.minute = 600
	game.society.council = 50
	var officer = game.life.activities.representative("council")
	game.player.position = game.life.civic_links.workplace("karakuyu","central")
	officer.position = game.player.position
	officer.visible = true
	officer.move_mode = "routine"
	game.society.action("council",{})
	assert(game.life.activities.active() and not game.society.permit)
	game._advance_time(30)
	assert(game.society.permit and not game.life.activities.active())
	var rival = game.life.activities.representative("rival_peace")
	rival.visible = true
	rival.move_mode = "routine"
	rival.data.trust = 10
	rival.position = game.player.position
	var before: int = game.society.council
	game.society.action("rival_peace",{})
	assert(game.life.activities.active())
	game._advance_time(60)
	assert(game.society.council==before)
	rival.position = game.player.position
	game.society.action("debate",{})
	assert(game.life.activities.active())
	game.player.position += Vector2(300,0)
	game._advance_time(1)
	assert(not game.life.activities.active())
	var saved: Dictionary = game.life.state.snapshot()
	saved.living.activity = 3
	assert(not game.life.state.restore(saved).is_empty())
	game.free()
	print("PhysicalActionsTest PASS")
	quit()
