extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func capture(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+filename+".png")

func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.coins = 1000
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.life.state.data.living.powers.cinni = 35
	game.life.state.data.living.powers.ilahi = 65
	game.life.open("sleep")
	await capture("living-sleep")
	game.life.close()
	game.life.open("inventory",{"food_only":true})
	await capture("living-pantry")
	game.life.close()
	game.life.open("lessons")
	await capture("living-lessons")
	game.life.close()
	game.life.open("worship")
	await capture("living-worship")
	game.life.close()
	game._v07_home_action("exit",{})
	game.life.open("zones")
	await capture("living-zones")
	game.life.close()
	game.life.open("hauling")
	await capture("living-hauling")
	game.life.close()
	var person = game.villagers[0]
	person.data.death_cause = "illness"
	game._remove_dead_npc(person,false)
	game.life.burials.advance(game.life.state.now())
	game.life.burials.advance(game.life.state.now()+180)
	var record: Dictionary = game.life.state.data.living.deaths[str(person.data.uid)]
	game.player.position = game.life.burials.position_for(record)+Vector2(32,18)
	for child in game.player.get_children():
		if child is Camera2D: child.reset_smoothing()
	await capture("living-cemetery")
	game.life.open("grave",{"uid":str(person.data.uid)})
	await capture("living-grave")
	game.free()
	quit(0)
