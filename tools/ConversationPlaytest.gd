extends SceneTree
## Debug fixture only. Launcher isolates APPDATA; never imported by normal Game.
func _initialize() -> void: call_deferred("run")
static func prepare(game, room_id: String = "karakuyu.toolkit_ready_dergah_1", count: int = 10) -> bool:
	var life = game.life
	if not life.interiors.rooms.has(room_id): return false
	game.coins=200
	game.minute=600
	if not preload("res://tools/ToolkitPlaytest.gd").open_room(game,room_id): return false
	for kind in ["megaphone","microphone","speaker"]: life.community.install(kind)
	var home = game.v07_home
	var slots: Dictionary = home.seats.available()
	var leader := ""
	for key in slots:
		if slots[key].get("standing",false): continue
		if leader.is_empty() or float(slots[key].y)<float(slots[leader].y): leader=key
	if not leader.is_empty():
		home.seats.player_seat=leader
		home.seated=true
		home.actor_position=Vector2(slots[leader].x,slots[leader].y)
		home.actor_visual=Vector2(slots[leader].draw_x,slots[leader].draw_y)
		home.facing=0
		home.founder_animation.sit(bool(slots[leader].get("floor_seat",false)))
	for item in home.furniture:
		if item.get("seat_id","")==leader: continue
		if item.get("seatable",false) or int(item.get("type",-1)) in [1,2,9]:
			item.seat_facing=preload("res://scripts/visual/FounderAnimation.gd").direction(home.actor_position-Vector2(item.x,item.y))
	life.broadcast_equipment.move_microphone()
	var voice: bool = game.voice_enabled
	game.voice_enabled=false
	life.conversation.start()
	var result: Dictionary = life.conversation.send("Hoş geldiniz. Sorularınızı ve ihtiyaçlarınızı dinliyorum.","megaphone",70)
	game.voice_enabled=voice
	if not result.ok: return false
	var meeting: Dictionary = life.state.data.meetings[life.community.data().broadcast.meeting]
	meeting.status="gathering"
	meeting.starts_at=life.state.now()
	meeting.attendee_ids=[]
	meeting.notified_ids=[]
	meeting.positions={}
	var occupied: Array[Vector2] = [home.actor_position]
	for person in game.villagers:
		if meeting.attendee_ids.size()>=clampi(count,0,10): break
		var id: int = int(person.data.id)
		person.data.follower=true # Isolated fixture: enables disciple task testing.
		person.data.trust=85
		person.data.interest=80
		person.data.doubt=10
		person.data.life_hunger=20
		person.data.dead=false
		person.data.inside=false
		person.data.gathering_venue=room_id
		person.data.education={"faith":(id%3)*30}
		life.state.data.known_people[str(person.data.uid)]=true
		person.visible=false
		person.go_to(person.position,"life_gathering")
		meeting.attendee_ids.append(id)
		meeting.notified_ids.append(id)
		meeting.decisions[str(id)]="Katılıyorum."
		var spot := Vector2(640,480)
		for y in range(340,550,55):
			var found := false
			for x in range(350,950,65):
				var candidate := Vector2(x,y)
				if home.walkable(candidate) and not occupied.any(func(p): return p.distance_to(candidate)<48): spot=candidate; found=true; break
			if found: break
		occupied.append(spot)
		meeting.positions[str(id)]={"x":spot.x,"y":spot.y,"seated":false}
	home.guest_frame=life.gatherings.guests()
	for guest in home.guest_frame:
		var key := str(int(guest.id))
		home.guest_positions[key]=Vector2(guest.x,guest.y)
		home.guest_seat_visuals[key]=Vector2(guest.get("draw_x",guest.x),guest.get("draw_y",guest.y))
		home.guest_sitting[key]=1.0 if guest.get("seated",false) else 0.0
		life.conversation.data().arrived[key]=life.state.now()
	life.conversation_panel.open_chat()
	game._toast("DENEME · %d dost dinleyici · V: sohbet · Normal kaydın korunur." % count)
	return meeting.attendee_ids.size()==clampi(count,0,10)
func run() -> void:
	var user_path := ProjectSettings.globalize_path("user://")
	if not "conversation-play-" in user_path:
		push_error("Bu denemeyi SOHBET_DENEMESI.ps1 ile aç: ayrı kayıt klasörü gerekli."); quit(1); return
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	var dance_mode: bool="--dance-demo" in OS.get_cmdline_user_args()
	if dance_mode:
		var models=["qoy10","qoy4","qoy7","qoy5","qoy8","qoy9","elder","founder"]
		for i in range(mini(8,game.villagers.size())): game.villagers[i].data.animation_actor=models[i]
	if not prepare(game,"karakuyu.toolkit_ready_dergah_1",8 if dance_mode else int(preload("res://tools/LodgeTestControls.gd").read_settings().visitors)): push_error("Kaydedilmiş dergâh odası veya 10 köylü bulunamadı."); quit(1); return
	if dance_mode:
		var demo=preload("res://tools/LodgeDanceDemo.gd").new()
		demo.name="LodgeDanceDemo"
		demo.game=game
		game.add_child(demo)
	# Supplies belong only to this isolated interactive fixture, never normal saves.
	for item in ["food.water","core.herb","food.bread"]: game.omens.rules.set_amount(item,20)
	game.wood=maxi(game.wood,5)
	game.life.lodge.room().fuel=2
	for person in game.villagers: person.data.life_thirst=60
	var controls=preload("res://tools/LodgeTestControls.gd").new()
	controls.game=game
	game.add_child(controls)
	DisplayServer.window_set_title("TANRILARIN ÇAĞI — SOHBET DENEMESİ")

	if "--movement" in OS.get_cmdline_user_args():
		game.life.conversation_panel.hide()
		if game.v07_home.seated: game.v07_home.interact()
		DisplayServer.window_set_title("TANRILARIN ÇAĞI — YÜRÜYÜŞ DENEMESİ")
		game._toast("WASD: yürü · çaprazları ve ani yön değiştirmeyi dene · ESC: dışarı çık. Normal kaydın korunur.")
