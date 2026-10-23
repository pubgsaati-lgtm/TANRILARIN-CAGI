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
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life = game.life
	var room = game.v07_home
	room.configure([{"type":9,"x":700,"y":400,"rotation":0}],false)
	# Leave the doorway clear so the arriving guest can physically pass.
	room.actor_position = Vector2(500,500)
	var person = game.villagers[0]
	person.data.merge({"dead":false,"follower":true,"escort_mode":"follow","escort_region":"karakuyu","escort_home":life.home_id,"gathering_venue":life.home_id,"trust":40,"loyalty":40},true)
	check(life.get("seat_conversations")!=null,"seated dialogue module")
	if life.get("seat_conversations")!=null:
		check(not life.seat_conversations.talk(0,"listen").ok,"cannot talk before seated arrival")
		for step in range(500): room._process(0.02)
		check(room.seats.seated(0),"NPC walks to actual cushion")
		room.actor_position = room.guest_positions.get("0",room.ENTRY)+Vector2(35,0)
		check(life.seat_conversations.talk(0,"listen").ok,"seated conversation succeeds")
		check(person.data.trust==44 and person.data.loyalty==42,"conversation affects trust and loyalty")
		check(not life.seat_conversations.talk(0,"listen").ok,"repeat cannot farm rewards")
		var saved: Dictionary = life.state.snapshot()
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(saved).is_empty(),"conversation cooldown saves")
		life.state.data = validator.snapshot()
		person.data.belief_stance = "bağımsız"
		var after_reload: Dictionary = life.seat_conversations.talk(0,"values")
		check(after_reload.ok and int(after_reload.effects.trust)<=0 and int(after_reload.effects.loyalty)==0,"reload permits a new subject but cannot evade reward cooldown")
		life.powers.data().cooldowns.clear()
		person.data.belief_stance = "kuşkucu"
		check(life.seat_conversations.talk(0,"values").ok,"skeptic answers differently")
		check(person.data.trust==43 and person.data.loyalty==42,"skeptic not automatically persuaded")
		life.powers.data().cooldowns.clear()
		check(life.seat_conversations.talk(0,"demand").ok,"pressure has response")
		check(person.data.trust==39 and person.data.loyalty==39,"pressure damages trust and loyalty")
		var uid: String = person.data.uid
		game._save_game()
		game._load_game()
		check(game.villagers[0].data.trust==39 and game.villagers[0].data.loyalty==39,"NPC conversation effects survive real save/load")
		check(float(game.life.powers.data().cooldowns.get("seated_chat:"+uid,0))>game.life.state.now(),"real save preserves cooldown")
		var cushion_saved := false
		for item in game.home_items:
			if int(item.type)==9 and item.has("seat_id"): cushion_saved = true
		check(cushion_saved,"real save preserves cushion and seat identity")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SeatConversationTest PASS")
	quit(0 if failures.is_empty() else 1)
