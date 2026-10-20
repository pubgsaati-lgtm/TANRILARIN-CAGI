extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	game.v08_panel.platinum_view.select_page(0)
	game._hud_action("catalog")
	check(game.v08_panel.tabs.visible and not game.v08_panel.platinum_view.doctrine.visible,"catalog shortcut syncs presentation")
	game._v08_action("close",{})
	for person in game.villagers:
		person.set_process(false)
		person.visible=false
	game.player.position=Vector2(1100,900)
	for i in [0,1]:
		var person=game.villagers[i]
		person.visible=true
		person.move_mode="routine"
		person.data.inside=false
		person.position=game.player.position+Vector2(70 if i==0 else 10,0)
		game.life.state.data.known_people[str(person.data.uid)]=true
	game.life.interact()
	check(game.life.quick.content.get_child(0).text==game.villagers[1].data.name,"nearest NPC wins")
	game.life.quick.hide()
	var h=game.world.HOUSES[0]
	var center:=Vector2(float(h[1]),float(h[2]))
	game.player.position=center+Vector2(0,15)
	game.villagers[0].position=center-Vector2(0,55)
	check(not game.life.requests.nearby(game.villagers[0]),"wall blocks dialogue")
	var bond: int = int(game.villagers[0].data.get("social_bond",0))
	game._talk(game.villagers[0])
	check(int(game.villagers[0].data.get("social_bond",0))==bond,"legacy dialogue cannot bypass wall")
	game.player.position=Vector2(1475,850)
	check(game.player.move_and_collide(Vector2(0,-45))!=null,"well has physical collision")
	game.free()
	for failure in failures: push_error(failure)
	print("INTERACTION INTEGRITY "+str(failures.size())+" failures")
	quit(0 if failures.is_empty() else 1)
