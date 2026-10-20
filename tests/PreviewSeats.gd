extends SceneTree
func _initialize() -> void: call_deferred("run")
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
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var room = game.v07_home
	room.configure([{"type":1,"x":400,"y":300,"rotation":0},{"type":2,"x":750,"y":300,"rotation":0},{"type":9,"x":850,"y":450,"rotation":0},{"type":9,"x":400,"y":460,"rotation":0}],false)
	for identifier in range(3):
		var person = game.villagers[identifier]
		person.data.merge({"dead":false,"follower":true,"loyalty":80,"employment":"unemployed","life_hunger":0,"life_statuses":{},"escort_mode":"follow","escort_region":"karakuyu","escort_home":game.life.home_id,"gathering_venue":game.life.home_id},true)
		person.position = Vector2(1518,1193)
	for step in range(600): room._process(0.02)
	room.actor_position = room.guest_positions.get("0",room.ENTRY)+Vector2(35,0)
	await capture("furniture-seats")
	game.life.open("people",{"npc":0})
	await capture("seat-conversation")
	game.free()
	quit()
