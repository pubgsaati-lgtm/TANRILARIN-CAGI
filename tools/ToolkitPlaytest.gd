extends SceneTree
## Launched only by the local toolkit, with APPDATA redirected to a test folder.
func _initialize() -> void: call_deferred("run")
static func open_room(game, identifier: String) -> bool:
	if not game.life.interiors.rooms.has(identifier): return false
	var property: Dictionary = game.life.state.data.properties.get(identifier,{}).duplicate(true)
	property.merge({"name":"Toolkit deneme odası","region":str(game.life.state.data.region_id),"damage":0,"layout":[],"furnished":true,"fire_lit":false,"building_kind":"house"},false)
	# Preview only explicitly authored furniture, never seeded household defaults.
	property.layout = []
	property.floor_layouts = {"0":[],"1":[]}
	property.erase("studio_signature")
	property.erase("studio_signature_floor_1")
	property.owners = [-1]
	game.life.state.data.properties[identifier] = property
	game.life.home_id = identifier
	game.home_items = property.layout.duplicate(true)
	game.home_layout_started = true
	game.inside_home = true
	game.v07_home.configure(game.home_items,false)
	game.v07_home.set_fire_lit(bool(property.fire_lit))
	game.v07_home.show()
	game.player.sermon_locked = true
	return true
func run() -> void:
	var identifier := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--toolkit-room="): identifier = argument.trim_prefix("--toolkit-room=")
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.coins += 100 # Test allowance only; normal saves stay untouched.
	var settings: Dictionary=preload("res://tools/LodgeTestControls.gd").read_settings()
	var opened: bool=load("res://tools/ConversationPlaytest.gd").prepare(game,identifier,int(settings.visitors)) if int(settings.visitors)>0 else open_room(game,identifier)
	if not opened:
		push_error("Toolkit odası bulunamadı; önce kaydet.")
		quit(1)
		return
	var controls=preload("res://tools/LodgeTestControls.gd").new()
	controls.game=game
	game.add_child(controls)
	DisplayServer.window_set_title("TANRILARIN ÇAĞI — TOOLKIT DENEMESİ")
	game._toast("TOOLKIT DENEMESİ · WASD: yürü · E: kullan · Normal kayıtların etkilenmez.")
