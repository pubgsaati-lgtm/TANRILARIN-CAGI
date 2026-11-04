extends SceneTree
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.life.set_process(false)
	check(game.player_age==18,"new protagonist starts aged eighteen")
	var home: Dictionary=game.life.state.data.properties["karakuyu.founder_home"]
	check(game.home_owned and home.built and -1 in home.owners,"inherited house has real ownership")
	check(home.name=="Baba yadigârı ev" and not home.history.is_empty(),"inheritance exists in property history")
	check(game.coins==500 and game.wood==8 and game.stone==3,"inheritance charges no purchase resources")
	check(not game.home_items.is_empty() and home.layout==game.home_items,"home begins with usable basic furniture")
	var inherited=preload("res://scripts/life/InheritedLodge.gd").identifier(game.life)
	check(not inherited.is_empty(),"inherited lodge has a persistent key and owned deed")
	check(not game.life.career.rewards.data().granted,"inheritance does not grant imam career rewards")
	game._v07_enter_home()
	check(game.inside_home and not game.v07_home.furniture.is_empty(),"can enter inherited home immediately")
	game._v07_home_action("exit",{})
	game.day=371; game._v07_new_day()
	check(game.player_age==18,"not nineteen before birthday")
	game.day=372; game._v07_new_day()
	check(game.player_age==19,"ages to nineteen after one game year")
	game.coins=137
	game._save_game()
	game.day=12; game.player_age=80
	game._load_game()
	check(game.coins==137,"loading preserves spent gold instead of granting start money again")
	check(preload("res://scripts/life/InheritedLodge.gd").identifier(game.life)==inherited,"lodge key survives real save and load")
	check(game.player_age==19 and game.home_owned,"new start survives actual save and load")
	game._v07_new_day()
	check(game.player_age==19,"saved birthday remains stable")
	var legacy: Dictionary=game.SAVE_STORE.read(game.SAVE_PATH)
	legacy.day=372
	legacy.v07.player_age=27
	legacy.v07.erase("founder_birth_day")
	legacy.v07.home_owned=false
	legacy.v07.home_items=[]
	legacy.v07.home_layout_started=false
	var old_home: Dictionary=legacy.life.properties["karakuyu.founder_home"]
	old_home.name="Kurucunun evi"; old_home.built=false; old_home.owners=[]; old_home.layout=[]; old_home.furnished=false; old_home.history=[]
	check(game.SAVE_STORE.write(game.SAVE_PATH,legacy)==OK,"legacy fixture saved in isolated profile")
	game._load_game()
	check(game.coins==137,"loading preserves spent gold instead of granting start money again")
	game._v07_new_day()
	check(game.player_age==27,"legacy protagonist remains twenty-seven")
	check(not game.home_owned and game.home_model==null,"legacy save does not acquire inherited home")
	game.day+=360; game._v07_new_day()
	check(game.player_age==28,"legacy protagonist keeps aging correctly")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PASS InheritedStartTest")
	quit(0 if failures.is_empty() else 1)
