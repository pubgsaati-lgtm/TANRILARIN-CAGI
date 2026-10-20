extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.set_physics_process(false)
	var chapter=game.life.chapter
	chapter.data().grain_stage=2
	chapter.data().evidence=true
	chapter.data().repair_stage=2
	chapter.data().ready_at=game.life.state.now()+120
	var saved_due: float=chapter.data().ready_at
	game.coins=37
	var layout: Array=game.home_items.duplicate(true)
	game.player.position=chapter.MILL_DOOR
	check(game.life.visits.enter("karakuyu.mill").ok,"enter before save")
	game._save_game()
	chapter.data().repair_stage=0
	game.coins=1
	game._load_game()
	check(chapter.data().repair_stage==2 and chapter.data().ready_at==saved_due,"actual disk load preserves preparation and deadline")
	check(game.coins==37,"existing inventory preserved")
	check(game.home_items==layout,"venue does not overwrite home layout")
	check(game.life.visits.active_id.is_empty() and not game.inside_home,"load safely returns outside venue")
	check(not game.player.sermon_locked,"load leaves player movable")
	var save: Dictionary=game.SAVE_STORE.read(game.SAVE_PATH)
	save.life.living.erase("village_chapter")
	check(game.SAVE_STORE.write(game.SAVE_PATH,save)==OK,"write isolated legacy-style save")
	game._load_game()
	check(chapter.data().grain_stage==0 and chapter.data().repair_stage==0,"old saves receive fresh optional chapter")
	check(game.coins==37 and game.home_items==layout,"legacy mechanics remain intact")
	game.free()
	for failure in failures: push_error(failure)
	print("VILLAGE SAVE: "+str(failures.size())+" failures")
	quit(0 if failures.is_empty() else 1)
