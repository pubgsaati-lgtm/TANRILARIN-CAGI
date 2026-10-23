extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var room = game.v07_home
	var key := "karakuyu.edit_test"
	life.state.data.properties[key] = {"region":"karakuyu","built":true,"damage":0,"owners":[2],"residents":[2],"layout":[{"type":1,"x":400.0,"y":300.0,"rotation":0}],"building_kind":"house","furnished":true,"fire_lit":false}
	life.home_id = key
	game.inside_home = true
	room.configure(life.state.data.properties[key].layout,false)
	var original: Array = room.furniture.duplicate(true)
	var saved_original: Array = life.state.data.properties[key].layout.duplicate(true)
	room.toggle_edit()
	check(not room.editing and room.edit_button.disabled,"other owner's home cannot enable editor")
	check(not room.add_piece(2),"direct furniture addition denied")
	room.editing = true
	room.selected = 0
	room._remove_selected()
	check(room.furniture==original,"direct removal denied even if edit flag is forced")
	var old_items: Array = game.home_items.duplicate(true)
	game._v07_home_action("layout",{"items":[]})
	check(game.home_items==old_items,"layout action validates permission")
	room.furniture.clear()
	life.capture_home()
	check(life.state.data.properties[key].layout==saved_original,"save cannot overwrite foreign layout")
	life.state.data.properties[key].owners = [-1]
	room.configure(original,false)
	room.toggle_edit()
	check(room.editing,"owner may edit")
	life.state.data.properties[key].owners = []
	life.state.data.properties[key].building_kind = "dergah"
	life.career.rewards.data().granted = true
	life.career.rewards.data().lodge = key
	room.configure(original,false)
	room.toggle_edit()
	check(room.editing,"assigned lodge key permits editing")
	life.state.data.properties[key].building_kind = "mescit"
	room.configure(original,false)
	room.toggle_edit()
	check(not room.editing,"imam status or key does not authorize editing mosque")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("InteriorEditPermissionTest PASS")
	quit(0 if failures.is_empty() else 1)
