extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	var life=game.life
	var service=preload("res://scripts/life/BeliefPolitics.gd").new()
	service.setup(life)
	life.community.enable()
	life.social_groups.initialize()
	var first=game.villagers[0]
	var second=game.villagers[1]
	for person in [first,second]:
		person.data.follower=true; person.data.loyalty=10; person.data.doubt=90; person.data.money=20
	life.social_groups.advance(life.state.now()+1440)
	service.advance(life.state.now()+1440)
	var key:String=life.community.data().groups.keys()[0]
	var ok:bool=service.data().groups.size()==1 and service.data().groups[key].treasury==2 and first.data.money==19 and second.data.money==19
	var before:Dictionary=service.data().duplicate(true)
	service.advance(life.state.now()+1440)
	ok=ok and before==service.data() and first.data.money==19
	service.advance(life.state.now()+144000)
	ok=ok and first.data.money==18 and service.data().groups[key].treasury==4
	game.sermon_count=1
	service.after_sermon([first])
	var doubt:int=first.data.doubt
	service.after_sermon([first,first])
	ok=ok and first.data.doubt==doubt
	life.state.data.known_people[str(first.data.uid)]=true
	game.player.position=Vector2(-10000,-10000)
	before=service.data().duplicate(true)
	var coins:int=game.coins
	ok=ok and not service.explain(int(first.data.id),true).ok and not service.negotiate(key,"donate").ok and before==service.data() and coins==game.coins
	first.position=Vector2(1260,900); game.player.position=Vector2(1250,900)
	first.visible=true; first.move_mode="routine"; first.data.inside=false
	game.coins=20
	var treasury:int=service.data().groups[key].treasury
	ok=ok and service.negotiate(key,"donate").ok and game.coins==15 and service.data().groups[key].treasury==treasury+5
	ok=ok and service.explain(int(first.data.id)).ok and service.explain(int(first.data.id),true).ok and not service.explain(int(first.data.id),true).ok
	first.data.trust=50
	ok=ok and service.negotiate(key,"meeting").ok
	before=service.data().duplicate(true); coins=game.coins
	ok=ok and not service.negotiate(key,"meeting").ok and before==service.data() and coins==game.coins
	game.coins=0
	before=service.data().duplicate(true)
	ok=ok and not service.negotiate(key,"donate").ok and before==service.data()
	var roundtrip=JSON.parse_string(JSON.stringify(service.data()))
	ok=ok and preload("res://scripts/life/BeliefPoliticsSchema.gd").valid(roundtrip)
	roundtrip.groups[key].treasury=-1
	ok=ok and not preload("res://scripts/life/BeliefPoliticsSchema.gd").valid(roundtrip)
	game.free()
	if ok: print("BeliefPoliticsTest PASS")
	else: push_error("BeliefPoliticsTest: conservation, deduplication, bounded simulation, remote rollback or schema failed")
	quit(0 if ok else 1)
