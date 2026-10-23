extends SceneTree
# Safe in-memory smoke for Story V2. Run with a fresh isolated Godot user profile.
var problems: Array[String] = []
func check(condition: bool, label: String) -> void:
	if not condition: problems.append(label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var service = game.life.narrative
	var first: Dictionary = service.data()
	check(first.version==1 and first.entries.is_empty(),"new empty narrative ledger")
	game.books.append({"id":900,"title":"Köy ve Merhamet","pages":["Merhamet ve yardımla herkesin sofrasını paylaşmak gerekir."],"copies":1,"readers":[]})
	service.on_book_created(900)
	check(game.books[0].theme=="dayanışma","real book motifs classified")
	var actor = game.villagers[0]
	var friend = game.villagers[1]
	service.on_help(actor,"coins")
	check(service.data().rumors.size()==1,"aid creates traceable rumor")
	actor.move_mode="market"
	friend.move_mode="market"
	friend.position=actor.position+Vector2(35,0)
	service.gossip(actor,friend)
	check(str(friend.data.uid) in service.data().rumors[0].holders,"park gossip travels to one real neighbor")
	var history_count: int = service.data().entries.size()
	service.gossip(actor,friend)
	check(service.data().entries.size()==history_count,"same rumor never delivered twice")
	game.sermon_count=1
	service.on_sermon([friend])
	check(service.sermon_question(friend),"listener has pending next-day question")
	var uid: String = str(friend.data.uid)
	check(not service.data().post_sermon[uid].answered,"sermon question stays unanswered")
	game.coins=100
	var paid: int = game.coins
	var job: Dictionary = service.request_scribe(900,2)
	check(job.ok and game.coins==paid-4,"working villager takes paid and bounded copies")
	if job.ok:
		service.advance(float(service.data().copy_jobs[0].due)+1.0)
		check(game.books[0].copies==3,"real delayed scribe delivery")
		check(service.data().copy_jobs.is_empty(),"commission settles exactly once")
		service.advance(float(service.data().last_day)*1440.0)
		check(game.books[0].copies==3,"duplicate delivery blocked")
	var copy: Dictionary = game.life.state.snapshot()
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(validator.restore(copy).is_empty(),"new narrative survives the normal save schema")
	var legacy: Dictionary = copy.duplicate(true)
	legacy.living.erase("story_v2")
	check(validator.restore(legacy).is_empty(),"legacy saves remain readable")
	var forged: Dictionary = copy.duplicate(true)
	forged.living.story_v2.copy_jobs = [{"book":900,"copies":9999,"due":123,"region":"karakuyu","scribe":"unknown"}]
	check(not validator.restore(forged).is_empty(),"invalid commission quantity rejected")
	game.free()
	for error in problems: push_error(error)
	print("LivingNarrativeV2Test: ",problems.size()," failures")
	quit(0 if problems.is_empty() else 1)
