extends SceneTree
const GAME := preload("res://scripts/Game.gd")
const CHAR := preload("res://scripts/CharacterVisual.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	var first = game.villagers[0]
	first.public_seat_requested = true
	first.move_mode = "market"
	first.destination = first.position
	first.route.clear()
	first._process(0.02)
	if not first.public_seat_active or first.sprite.vframes != 1:
		push_error("PUBLIC SEAT POSE IS NOT ACTIVE")
		quit(1)
		return
	first.go_to(first.position+Vector2(90,0),"work")
	first._process(0.02)
	if first.public_seat_active or first.sprite.vframes != 4:
		push_error("PUBLIC SEAT RESTORE FAILED")
		quit(1)
		return
	game.inherited_key_pending = true
	game.inherited_key_on_ring = false
	var item_view := load("res://scripts/life/InventoryView.gd")
	if item_view == null or CHAR.seated_texture(first.data,0)==null:
		push_error("KEY / SEATED CHARACTER RESOURCES MISSING")
		quit(1)
		return
	game.queue_free()
	await process_frame
	print("PublicLifePresentationTest PASS")
	quit(0)
