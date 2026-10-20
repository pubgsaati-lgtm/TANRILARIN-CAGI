extends SceneTree

const GAME = preload("res://scripts/Game.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	var home = game.v07_home
	if not home.has_method("move_actor"):
		push_error("Cottage needs walkable interior and nearby E interactions")
		quit(1)
		return
	var before: int = game.coins
	game._v07_action("home_buy",{})
	check(game.home_owned and game.coins == before,"Inherited home must not charge a second purchase")
	check(game.home_model.has_meta("property_id"),"House lacks stable identity")
	check(game.home_model.has_node("Footprint"),"Exterior has no collision")
	var center := Vector2i(int(game.home_pos.x/32),int((game.home_pos.y-20)/32))
	check(game.world.nav_grid.is_point_solid(center),"NPC routes ignore new house")
	game.player.position = game.home_pos+Vector2(0,-65)
	check(not game._near_home_door(),"Door accessible through rear wall")
	game.player.position = game.home_pos+Vector2(0,32)
	check(game._near_home_door(),"Front door unreachable")
	game._hud_interact()
	check(game.inside_home and home.visible,"E did not enter home")
	check(home.snapshot().size() >= 5,"Default furnishings missing")
	var entry: Vector2 = home.actor_position
	home.move_actor(Vector2(1,0),0.1)
	check(home.actor_position.x > entry.x,"Interior movement failed")
	home.actor_position = Vector2(300,320)
	home.move_actor(Vector2(0,-1),1.0)
	check(home.actor_position.y >= 306,"Player walked through bed")
	game.stamina = 20
	home.actor_position = Vector2(390,270)
	home.interact()
	check(game.life.panel.visible and game.life.panel.page=="sleep","Nearby bed E did not open sleep choices")
	check(game.life.sleeping.hours(8,false).ok,"Chosen sleep duration failed")
	game.life.close()
	check(game.stamina == 100,"Confirmed sleep did not recover stamina")
	check(home.status.text.contains("uyudun"),"Indoor result hidden behind overlay")
	var wood_before: int = game.wood
	home.actor_position = Vector2(920,293)
	home.interact()
	check(game.life.quick.visible,"Stove E did not open cooking choices")
	game.life.quick.content.get_child(2).pressed.emit()
	check(game.fire_lit and home.fire_lit,"Stove state not linked")
	check(game.wood == wood_before-1,"Stove consumed wrong amount")
	game.life.quick.content.get_child(2).pressed.emit()
	check(not game.fire_lit and not home.fire_lit,"Stove does not extinguish")
	game.life.quick.hide()
	home.actor_position = Vector2(995,543)
	home.interact()
	check(home.chest_open and home.status.text.contains("Sandık"),"Chest has no visible response")
	home.actor_position = Vector2(540,445)
	home.interact()
	check(home.seated,"Chair/couch does not seat player")
	var seat_position: Vector2 = home.actor_position
	home.move_actor(Vector2(1,0),0.1)
	check(not home.seated,"Movement did not stand player up")
	check(home.actor_position.distance_to(seat_position) < 110,"Standing up teleported across room")
	home.actor_position = Vector2(920,293)
	home.interact()
	game.day = 15
	game._v07_new_day()
	check(home.fire_lit == game.fire_lit,"Day transition left phantom fire in room")
	var stored: Array = home.snapshot()
	game._v07_home_action("exit",{})
	game._v07_enter_home()
	check(home.snapshot() == stored,"Entering house reset furniture")
	home.configure([],false)
	check(home.snapshot().is_empty(),"Empty saved home repopulated")
	game._v07_home_action("exit",{})
	game._v07_restore({"home_owned":false})
	await process_frame
	check(not game.world.nav_grid.is_point_solid(center),"Removed house left navigation blocked")
	check(game.home_model == null,"Loading unowned save kept house")
	before=game.coins
	game._v07_action("home_buy",{})
	check(game.home_owned and game.coins==before-12,"Legacy unowned home purchase still costs twelve")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("COTTAGE PASS: exterior, collision, entry, walking, furniture E, feedback, persistence")
	quit(0 if failures.is_empty() else 1)
