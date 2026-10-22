extends SceneTree
# Run with a temporary isolated user:// profile; NEVER writes maplayout.json.
const POPULATION = preload("res://scripts/life/Population.gd")
const EDITOR = preload("res://scripts/life/WorldEditor.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# With no committed maplayout, migration must never invent a building plot.
	var doc: Dictionary = EDITOR.read_document()
	if not doc.is_empty():
		print("MigrationLivingNoMapGodotTest SKIP: local authored map exists; keep it intact.")
		quit(0)
		return
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var population = game.life.population
	var stats: Dictionary = population.living_capacity("karakuyu")
	var safe: bool = int(stats.get("zones",-1)) == 0 and int(stats.get("free_plots",-1)) == 0
	safe = safe and population._find_residential_plot("karakuyu") == Vector2(-1,-1)
	var before: int = game.life.state.data.properties.size()
	var visitor: Dictionary = population.invite("Marangoz",2)
	if bool(visitor.get("ok",false)):
		safe = safe and not population._begin_resident_home(str(visitor.id),population.data().visitors[str(visitor.id)])
		safe = safe and game.life.state.data.properties.size() == before
	game.free()
	if safe:
		print("MigrationLivingNoMapGodotTest PASS: no invented plot or home")
	else:
		push_error("Missing Living map created a phantom house or counted parcels")
	quit(0 if safe else 1)
