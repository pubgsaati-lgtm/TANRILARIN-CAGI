extends SceneTree
var game
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	game=load("res://scripts/Game.gd").new(); root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false); game.life.set_process(false); game.player.set_physics_process(false)
	for actor in game.villagers: actor.set_process(false)
	var leader=game.life.leadership
	game.cult_created=true
	check(not leader.unlock("wisdom").ok,"abilities need earned XP")
	check(not leader.event("one","fake"),"unknown event rejected")
	check(leader.event("one","help"),"completed help earns XP")
	check(not leader.event("one","help"),"same completion cannot farm")
	for i in range(30): leader.event("test:"+str(i),"sermon")
	for branch in leader.SCHEMA.BRANCHES: check(leader.unlock(branch).ok,"unlock "+str(branch))
	check(not leader.unlock("wisdom").ok,"cannot buy duplicate ability")
	var person=game.villagers[1]
	var other=game.villagers[2]
	game.player.position=Vector2(1250,900)
	for actor in [person,other]:
		actor.position=Vector2(1260,900); actor.visible=true; actor.move_mode="routine"
		actor.data.dead=false; actor.data.age=30; actor.data.hp=100
		actor.data.follower=true; actor.data.loyalty=100; actor.data.trust=100
		game.life.state.data.known_people[str(actor.data.uid)]=true
	person.data.money=0; other.data.money=20
	check(leader.action("management",int(person.data.id)).ok,"mutual aid succeeds")
	check(person.data.money==2 and other.data.money==18,"existing donor money transferred directly")
	check(not leader.action("management",int(person.data.id)).ok,"daily recipient cannot farm donations")
	game.life.doctrine.after_sermon([person])
	check(leader.action("hitabet",int(person.data.id)).ok,"public answer consumes real question")
	check(not leader.action("hitabet",int(person.data.id)).ok,"cannot repeat public answer")
	game.life.doctrine.trace("Kapıda yapılan yardımı gördüm.","witness",str(other.data.uid),"player")
	game.life.doctrine.trace("Kesin değil; Kapıda yapılan yardımı gördüm.","hearsay",str(person.data.uid),str(other.data.uid))
	check(leader.action("wisdom",int(person.data.id)).ok,"verify account with real source present")
	check(not leader.action("wisdom",int(person.data.id)).ok,"verified rumor cannot farm")
	game.coins=10
	check(leader.action("organization").ok,"joint council schedules meeting with invitations")
	check(game.coins==8,"joint council consumes actual cost")
	game.omens.rules.set_amount("food.bread",2)
	other.data.life_hunger=30
	check(leader.action("planning",int(person.data.id)).ok,"courier dispatched")
	check(leader.reserved(str(person.data.uid)),"courier reserved while on duty")
	check(game.life.economy.count("food.bread")==1,"bread paid when courier departs")
	leader.advance(game.life.state.now()+60)
	check(other.data.life_hunger==15 and not leader.reserved(str(person.data.uid)),"delivered ration resolves real hunger and releases courier")
	leader.advance(game.life.state.now()+61)
	check(other.data.life_hunger==15,"delivery cannot run twice")
	person.move_mode="routine"
	person.data.attack_target=int(other.data.id); person.data.lethal=false; person.data.combat_started=123.0
	other.data.attack_target=int(person.data.id)
	game.coins=10; game.stamina=100
	var prior_money: int=int(other.data.get("money",0))
	check(leader.action("diplomacy",int(person.data.id)).ok,"diplomacy resolves actual brawl")
	check(person.data.attack_target==-1 and other.data.attack_target==-1 and game.coins==8 and other.data.money==prior_money+2,"mediation ends combat and transfers restitution")
	check(not leader.action("diplomacy",int(person.data.id)).ok,"resolved brawl cannot farm mediation")
	person.data.community_role="steward"
	check(leader.nominate(int(person.data.id)).ok,"qualified face-to-face heir")
	person.data.age=17
	check(not leader.qualified(person),"child cannot inherit")
	person.data.age=30; person.data.dead=true
	check(not leader.eligibility().ok,"dead heir cannot succeed")
	person.data.dead=false
	check(not leader.succeed().ok,"cannot resurrect while alive")
	var before: String=str(person.data.uid)
	person.set_process(true); other.set_process(true)
	person.data.birth_day=int(game.life.state.now()/1440)-40*360; person.data.age=40
	var founder_texture=game.player.sprite.texture
	game.life.relationships.data().partner_uid=before
	person.data.partner_uid="player"
	game._save_game()
	check(FileAccess.file_exists(game.SAVE_PATH),"founder state saved to isolated real save file")
	game.game_over=true; game.player_hp=0
	check(leader.succeed().ok,"valid death succession")
	check(not game.game_over and game.player_hp>0,"new protagonist playable")
	check(str(person.data.uid)==before and not person.data.dead,"heir NPC identity preserved")
	check(leader.data().identity==before and not person.visible,"actual heir represented only by player")
	check(game.life.relationships.data().partner_uid.is_empty() and not person.data.has("partner_uid"),"successor does not inherit a relationship with self")
	check(leader.data().past[0].fate=="dead","previous protagonist stays dead")
	check(leader.current_age()==40,"heir age derives from actual birth day")
	game.day+=360
	check(leader.current_age()==41,"heir ages independently of founder formula")
	game.day-=360
	check(not leader.qualified(person),"used heir cannot become resurrection loop")
	check(not leader.succeed().ok,"cannot repeat succession")
	check(leader.data().abilities.is_empty() and leader.data().earned==0,"new generation must earn advancement")
	check(preload("res://scripts/life/LeadershipSchema.gd").valid(leader.data()),"strict schema")
	var snapshot: Dictionary=game.life.state.snapshot()
	check(game.life.state.restore(snapshot).is_empty(),"save roundtrip")
	check(not leader.event("one","help"),"dedup survives save")
	other.data.community_role="teacher"
	other.position=game.player.position+Vector2(10,0); other.visible=true; other.move_mode="routine"
	check(leader.nominate(int(other.data.id)).ok,"next generation may nominate different living heir")
	check(not leader.eligibility().ok,"fresh generation cannot immediately transfer")
	for i in range(8): leader.event("second-generation:"+str(i),"meeting")
	check(not leader.eligibility().ok,"seven-day succession cooldown enforced after earning XP")
	game.day+=7
	person.data.partner_uid=str(other.data.uid)
	other.data.partner_uid=str(person.data.uid)
	game.life.relationships.data().partner_uid=str(other.data.uid)
	game.game_over=true; game.player_hp=0
	leader.mark_death()
	check(person.data.dead and person.data.hp==0,"death synchronizes represented NPC profile")
	check(leader.succeed().ok,"different qualified heir can succeed after a full generation")
	check(not other.data.has("partner_uid") and game.life.relationships.data().partner_uid.is_empty(),"second-generation death releases real-UID partner link")
	check(person.data.dead and str(leader.data().identity)==str(other.data.uid),"second succession preserves predecessor death")
	check(not leader.qualified(person) and leader.data().used.size()==2,"all previously played identities stay consumed")
	other.data.birth_day=int(game.life.state.now()/1440)-200*360
	game.life.demography.advance(game.life.state.now())
	check(game.game_over and game.player_hp==0 and other.data.dead,"played heir old age ends player life as well as profile")
	var broken: Dictionary=leader.data().duplicate(true); broken.abilities.cheat=true
	check(not preload("res://scripts/life/LeadershipSchema.gd").valid(broken),"unknown ability rejected")
	game._load_game()
	leader.sync_actor()
	check(leader.data().identity=="founder","actual disk load restores pre-succession identity")
	check(game.villagers.has(person) and game.villagers.has(other),"same-world load reuses original NPC nodes")
	check(person.is_processing() and other.is_processing(),"loading founder restores previously suppressed NPC processing")
	check(game.player.sprite.texture==founder_texture,"loading founder restores original founder appearance")
	check(leader.current_age()==26+maxi(0,int(floorf(float(game.day-12)/360.0))),"founder age fallback preserved")
	game.queue_free(); await process_frame
	if failures.is_empty(): print("PASS LeadershipTest")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
