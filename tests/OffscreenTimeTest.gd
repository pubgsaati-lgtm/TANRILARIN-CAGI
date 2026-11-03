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
	game.life.set_process(false)
	game.voice_enabled=false
	var life=game.life
	life.regions.capture_current()
	life.regions.load_region("sile")
	life.regions.capture_current()
	life.regions.load_region("karakuyu")
	var people: Array=life.regions.people("sile")
	check(not people.is_empty(),"other village exists")
	for person in people:
		person.personal_stock={}
		person.money=30
		person.erase("daily_purchase")
	var initial=life.state.snapshot()
	var start: float=life.state.now()
	var finish: float=start+4320
	life.offscreen_village.advance(start,finish)
	var batch=life.state.snapshot()
	check(life.state.restore(initial).is_empty(),"restore before time partition comparison")
	for step in range(36): life.offscreen_village.advance(start+step*120,start+(step+1)*120)
	check(life.state.data.regions.sile==batch.regions.sile,"three days equal thirty-six two-hour steps")
	check(life.state.data.shops==batch.shops,"stock consumption partition independent")
	var once=life.state.snapshot()
	life.offscreen_village.advance(start,finish)
	check(life.state.data.regions.sile==once.regions.sile and life.state.data.shops==once.shops,"replayed range does not duplicate purchases or bonds")
	check(life.state.restore(life.state.snapshot()).is_empty(),"offscreen simulation remains save valid")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("OffscreenTimeTest PASS")
	quit(0 if failures.is_empty() else 1)
