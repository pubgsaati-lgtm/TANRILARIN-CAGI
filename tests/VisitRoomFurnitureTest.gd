extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var room = game.life.visits.room
	room.door = {"kind":"home"}
	room.ready_furniture = [{"id":"actual_table","asset":"res://assets/packs/room-kit/table.png","behavior":"decor","x":650,"y":470,"width":140,"height":100,"angle":0,"z":0,"flip_x":false,"flip_y":false,"solid":true,"collision":{"width":140,"height":55}}]
	var ok: bool = not room.walkable(Vector2(650,470)) and room.walkable(Vector2(300,440)) and room.walkable(Vector2(640,555))
	game.free()
	if ok: print("VisitRoomFurnitureTest PASS")
	else: push_error("VisitRoom collision must follow actual furniture, not removed default furniture")
	quit(0 if ok else 1)
