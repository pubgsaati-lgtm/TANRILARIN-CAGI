extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	for actor in game.villagers: actor.set_process(false)
	var life = game.life
	var person = game.villagers[0]
	var uid := str(person.data.uid)
	game.player.position = Vector2(1300,1200)
	person.position = game.player.position
	person.visible = true
	person.data.inside = false
	person.data.life_statuses.clear()
	person.data.community_memories.clear()
	person.data.life_hunger = 0
	person.data.money = 50
	person.data.trust = 85
	person.data.loyalty = 90
	person.data.follower = true
	person.data.age = 30
	person.data.hostility = 0
	person.data.fear = 0
	person.data.romance_interest = true
	person.move_mode = "routine"
	life.state.data.known_people.erase(uid)
	check(not life.escort.invite(0).ok,"unintroduced stranger cannot recruit an escort")
	life.escort.release(person)
	person.data.money = 0
	check(not life.stories.accept(0,"aid").ok,"promises require a personal introduction")
	life.stories.data().clear()
	person.data.money = 50
	check(not life.relationships.propose(0).ok,"unintroduced stranger cannot begin romance even at high trust")
	if not str(life.relationships.data().partner_uid).is_empty(): life.relationships.separate()
	life.state.data.known_people[uid] = true
	var weather_mentions := 0
	for actor in game.villagers:
		if "hava " in str(life.dialogue.preview(actor).line): weather_mentions += 1
	check(weather_mentions<game.villagers.size(),"weather is occasional context instead of every greeting footer")
	var greeting: String = life.personality.greeting(person.data)
	var listen: Dictionary = life.personality.converse(0,"listen")
	check(listen.ok and not greeting in str(listen.get("dialogue",listen.reason)),"listening advances beyond the opening greeting")
	check(listen.has("dialogue") and listen.has("effects"),"spoken reply and numerical effects are separate fields")
	var trust: int = person.data.trust
	var values: Dictionary = life.personality.converse(0,"values")
	check(values.ok,"another subject can continue the same conversation")
	check(person.data.trust<=trust,"switching buttons cannot farm another immediate trust reward")
	var repeat: Dictionary = life.personality.converse(0,"listen")
	check(not repeat.ok and str(repeat.get("dialogue",repeat.reason)).length()<180,"repeated question receives a short answer")
	life.dialogue.show_person(0)
	var first: String = life.quick.feedback.text
	life.dialogue.show_person(0)
	check(life.quick.feedback.text!=first and not first in life.quick.feedback.text,"reopening does not prepend a repeat warning to the same paragraph")
	person.data.romance_interest = false
	life.relationships.propose(0)
	trust = person.data.trust
	life.relationships.propose(0)
	check(person.data.trust<trust,"pressing a rejected romance has consequences")
	var property_id := "karakuyu.spare"
	var property: Dictionary = life.state.data.properties[property_id]
	game.player.position = Vector2(property.x,property.y)
	person.position = game.player.position+Vector2(300,0)
	person.data.trust = 95
	check(not life.properties.offer_donation(property_id,0).ok,"absent owner cannot donate through property panel")
	person.position = game.player.position
	person.visible = false
	person.data.inside = true
	check(not life.properties.offer_donation(property_id,0).ok,"closed door cannot authorize donation")
	person.visible = true
	person.data.inside = false
	life.state.data.known_people.erase(uid)
	check(not life.properties.offer_donation(property_id,0).ok,"unintroduced owner cannot donate")
	life.state.data.known_people[uid] = true
	check(life.properties.offer_donation(property_id,0).ok,"present known willing owner can offer donation")
	var offer_id := str(property.get("offer",""))
	person.position += Vector2(300,0)
	check(not life.properties.accept_donation(property_id,offer_id).ok and 0 in property.owners,"owner departure invalidates acceptance without transferring title")
	var visits = life.visits
	var home_id := "test.boundary_home"
	person.data.home_x = 1300
	person.data.home_y = 1200
	person.position = Vector2(1300,1200)
	person.data.inside = true
	person.visible = false
	visits.register_door(home_id,{"kind":"home","position":Vector2(1300,1230),"resident_id":0})
	game.player.position = Vector2(1300,1230)
	game.minute = 600
	life.state.data.known_people.erase(uid)
	visits.knock(home_id)
	visits.tick(1.5)
	check(not visits.invitations.has(home_id),"unknown visitor is not automatically trusted at the door")
	check(not life.quick.feedback.text.is_empty(),"door refusal explains itself")
	visits.invitations.clear()
	life.state.data.known_people[uid] = true
	person.data.trust = 95
	person.data.hostility = 0
	person.data.anger = 0
	game.minute = 1300
	visits.knock(home_id)
	visits.tick(1.5)
	check(visits.invitations.has(home_id),"trusted familiar visitor may be admitted at night")
	check(visits.enter(home_id).ok,"night invitation remains valid at entry")
	visits.close()
	visits.invitations.clear()
	person.data.trust = 40
	visits.knock(home_id)
	visits.tick(1.5)
	check(not visits.invitations.has(home_id) and "gündüz" in life.quick.feedback.text,"less familiar night visitor receives a reasoned refusal")
	person.data.inside = false
	person.visible = true
	person.position = game.player.position
	person.data.hostility = 65
	person.data.anger = 65
	person.data.romance_interest = false
	game.minute = 600
	life.powers.data().cooldowns.clear()
	life.relationships.propose(0)
	check(int(person.data.get("attack_target",-1))==-1,"first refusal does not start a fight")
	life.relationships.propose(0)
	life.relationships.propose(0)
	check(int(person.data.get("attack_target",-1))==-2 and not person.data.get("lethal",true),"persistent pressure on an already angry hostile adult uses existing nonlethal conflict")
	var saved: Dictionary = life.state.snapshot()
	check(life.state.restore(saved).is_empty(),"social refusal memories remain compatible with save schema")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SocialBoundaryRegressionTest PASS")
	quit(0 if failures.is_empty() else 1)
