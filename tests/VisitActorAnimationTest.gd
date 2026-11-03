extends SceneTree
var failures: Array = []
func check(ok: bool, message: String):
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var room=game.life.visits.room
	var animation=room.get("player_animation")
	check(animation!=null,"visit interiors need a real founder animation controller")
	if animation!=null:
		room.advance_actor(0.1,Vector2(3,3))
		check(room.facing==4 and animation.clip=="walk","diagonal movement selects correct row and walk clip")
		var first: float=animation.elapsed
		room.advance_actor(0.1,Vector2(0,4.2426407))
		check(is_equal_approx(animation.elapsed-first,first),"equal distance gives equal animation cadence")
		room.advance_actor(0.1,Vector2.ZERO)
		check(animation.clip=="idle","standing uses idle instead of moving atlas fragments")
		var info: Dictionary=animation.clip_info(animation.clip)
		check(int(info.frames)>4,"actual atlas is not the old four-column sheet")
	var source: String=FileAccess.get_file_as_string("res://scripts/life/VisitRoom.gd")
	check(not source.contains("sprite.texture"),"homes and shops must not slice raw exterior sprite sheets")
	var venue: String=FileAccess.get_file_as_string("res://scripts/life/VillageVenueRoom.gd")
	check(not venue.contains("sprite.texture"),"inn and mill use the same safe renderer")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("VisitActorAnimationTest PASS")
	quit(0 if failures.is_empty() else 1)
