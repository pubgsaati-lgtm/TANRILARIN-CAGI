extends SceneTree
# Isolated Godot smoke. Run with a separate user-data directory, never an
# existing player's profile. No edits to content/living/maplayout.json.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.community.enable()
	var population = game.life.population
	var count_before: int = game.villagers.size()
	var invitation: Dictionary = population.invite("Marangoz",2)
	var success: bool = invitation.get("ok",false)
	if success:
		var visitor: Dictionary = population.data().visitors[str(invitation.id)]
		success = absf(float(visitor.get("arrival_at",-1))-game.life.state.now()-120.0)<0.01
		population.advance(game.life.state.now())
		success = success and visitor.status=="visiting"
		success = success and game.villagers.size()==count_before
		# A visitor's pending arrival survives the full save schema.
		var validator = load("res://scripts/life/LifeState.gd").new()
		success = success and validator.restore(game.life.state.snapshot()).is_empty()
	game.free()
	if success:
		print("MigrationFirstArrivalGodotTest PASS: arrival visible before automatic settlement")
	else:
		push_error("MigrationFirstArrivalGodotTest failed: first-day arrival or save guard")
	quit(0 if success else 1)
