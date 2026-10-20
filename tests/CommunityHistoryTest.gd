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
	var life=game.life
	var history=life.history
	check(history.record("test-event","Somut olay","Gerçekleşen yardım."),"first record accepted")
	check(not history.record("test-event","Yinelenen","Tekrar."),"duplicate rejected")
	check(history.valid(history.data()),"history schema")
	var snapshot: Dictionary=life.state.snapshot()
	check(life.state.restore(snapshot).is_empty(),"all four new optional ledgers roundtrip")
	check(not history.record("test-event","Yinelenen","Tekrar."),"record survives save roundtrip")
	var broken: Dictionary=history.data().duplicate(true)
	broken.entries.append(broken.entries[0].duplicate(true))
	check(not history.valid(broken),"duplicated history rejected")
	var old_ledger: Dictionary=life.powers.data().duplicate(true)
	for field in ["history","politics","leadership","consequences"]: old_ledger.erase(field)
	check(preload("res://scripts/life/LivingSchema.gd").validate(old_ledger).is_empty(),"old saves need no new fields")
	for page in ["leadership","politics","consequences","history"]:
		life.panel.open_page(page)
		await process_frame
		check(life.panel.body.get_child_count()>0,"page has content: "+page)
	life.close()
	# Succession uses the same alternate-home cleanup as a normal exit.
	var founder_items: Array=game.home_items.duplicate(true)
	life.saved_founder={"home_items":founder_items.duplicate(true),"home_layout_started":game.home_layout_started,"fire_lit":false}
	life.home_id="test.alternate"
	game.inside_home=true; game.home_items=[]; game.fire_lit=true
	game._leadership_resume()
	check(life.saved_founder.is_empty() and game.home_items==founder_items and not game.fire_lit,"alternate home restored after succession cleanup")
	check(life.home_id=="karakuyu.founder_home" and not game.inside_home,"successor outside correct home context")
	# A hidden NPC's old position must not injure its player-controlled identity.
	var actor=game.villagers[1]
	life.leadership.data().represented_by_player=str(actor.data.uid)
	var property: Dictionary=life.state.data.properties.values()[0]
	property.burn_until=life.state.now()
	property.evacuation={str(actor.data.id):{"trapped":true,"passive_escape":false}}
	actor.position=Vector2(property.x,property.y)
	game.player.position=actor.position+Vector2(500,0)
	game.game_over=false; game.player_hp=100
	life.effects.advance(life.state.now())
	check(game.player_hp==100,"player away from fire ignores stale NPC location")
	property.burn_until=life.state.now()
	property.evacuation={str(actor.data.id):{"trapped":true,"passive_escape":false}}
	game.player.position=actor.position
	life.effects.advance(life.state.now())
	check(game.player_hp==40,"player present in fire takes matching damage")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PASS CommunityHistoryTest")
	quit(0 if failures.is_empty() else 1)
