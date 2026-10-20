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
	var director = preload("res://scripts/life/DialogueDirector.gd").new()
	director.setup(game.life)
	var schema = preload("res://scripts/life/DialogueSchema.gd")
	var person = director.npc(1)
	person.data.life_statuses.clear()
	person.data.money = 100
	person.data.life_hunger = 0
	person.data.community_memories = []
	person.data.inside = false
	person.visible = true
	person.position = game.player.position
	person.move_mode = "routine"
	for other in game.villagers:
		if other!=person: other.visible = false
	check(director.preview(person).context.private,"no witnesses means private")
	game.climate.rain = 0.8
	game.climate.snowfall = 0
	check(director.preview(person).context.weather=="yağmurlu","actual precipitation overrides forecast")
	game.life.community.remember(person.data,"quest_failed:dialogue","Söz tutulmadı.",-2)
	check(director.preview(person).context.broken_promise,"broken promise grounded in actor memory")
	check("Geçen sefer" in director.preview(person).line,"broken promise expressed")
	game.life.community.remember(person.data,"quest:dialogue","Söz tutuldu.",0)
	game.life.community.remember(person.data,"aid_bread","Ekmek verdi.",0)
	check(director.preview(person).context.aid,"prior aid context")
	game.life.community.remember(person.data,"witness_heal:dialogue","Bir yarayı iyileştirdi.",0)
	check("Bir yarayı iyileştirdi." in director.preview(person).line,"actor known event included")
	var other = director.npc(2)
	other.data.community_memories = []
	check(not director.preview(other).context.event,"knowledge does not leak")
	var rule := {"npc":1,"condition":"private","line":"Deneme sohbeti.","replies":[{"text":"Dinle","action":"listen"}]}
	check(schema.valid_rule(rule),"valid authoring rule")
	var invalid: Dictionary = rule.duplicate(true)
	invalid.replies[0].action = "grant_gold"
	check(not schema.valid_rule(invalid),"arbitrary action rejected")
	check(director.preview(person,[rule]).line.begins_with("Deneme sohbeti."),"condition selects authored text")
	other.visible = true
	other.position = person.position+Vector2(20,0)
	check(not director.preview(person,[rule]).line.begins_with("Deneme sohbeti."),"private rule excludes public")
	var coins: int = game.coins
	var trust: int = person.data.trust
	director.preview(person,[rule])
	check(game.coins==coins and person.data.trust==trust,"preview has no effects")
	for index in range(20): director.remember(str(person.data.uid),str(index),"Memory")
	check(director.data().memory[str(person.data.uid)].size()==12,"bounded memory")
	director.data().rules = [rule]
	check(schema.valid_state(director.data()),"save schema valid")
	var saved: Dictionary = game.life.state.snapshot()
	var restored = preload("res://scripts/life/LifeState.gd").new()
	restored.setup(game,game.life_catalog)
	check(restored.restore(saved).is_empty(),"whole save roundtrip")
	check(restored.data.living.dialogue.rules[0].line==rule.line,"authored text saved")
	check(restored.data.living.dialogue.memory[str(person.data.uid)].size()==12,"memory saved")
	check(not director.room_line_clear(Vector2(400,250),Vector2(470,250),"dergah"),"interior wall blocks witnesses")
	check(director.room_line_clear(Vector2(400,400),Vector2(470,400),"dergah"),"interior doorway permits witnesses")
	var doctrine: Dictionary = game.life.doctrine.data()
	doctrine.rules.review_rule = {"title":"Test rule","kind":"custom","enabled":false,"start":21,"finish":6,"exceptions":{},"revision":2}
	doctrine.editions["99"] = {"title":"Old teaching","at":0,"pages":[],"rules":{"review_rule":{"title":"Test rule","kind":"custom","enabled":true,"start":21,"finish":6,"exceptions":{},"revision":1}}}
	person.data.read_books = {}
	check(director.known_contradiction(person.data).is_empty(),"unread book cannot expose contradiction")
	person.data.read_books["99"] = true
	check(not director.known_contradiction(person.data).is_empty(),"read book exposes actual rule change")
	var editor = preload("res://scripts/life/DialogueEditor.gd").new()
	editor.setup(director)
	editor.line_field.text = ""
	editor.line_field.grab_focus()
	await process_frame
	var typing := InputEventKey.new()
	typing.keycode = KEY_A
	typing.unicode = 97
	typing.pressed = true
	Input.parse_input_event(typing)
	await process_frame
	check(editor.line_field.text=="a","modal permits typing into editor fields")
	typing.pressed = false
	Input.parse_input_event(typing)
	var before_rules: int = director.data().rules.size()
	editor.line_field.text = "Form-authored test."
	editor.preview()
	check(game.coins==coins and person.data.trust==trust,"editor form preview has no rewards")
	editor.save_rule()
	check(director.data().rules.size()==before_rules+1,"editor form saves rule")
	editor.line_field.text = "Edited form."
	editor.save_rule()
	check(director.data().rules.size()==before_rules+1 and director.data().rules[-1].line=="Edited form.","editor edits rather than duplicates")
	editor.delete_rule()
	check(director.data().rules.size()==before_rules,"editor deletes selected rule")
	game.life.quick.hide()
	var visitors = preload("res://scripts/life/HomeVisitors.gd").new()
	visitors.setup(game.life)
	game.inside_home = true
	game.v07_home.seats.reset(game.v07_home)
	game.life.state.data.properties[game.life.home_id].built = true
	game.life.state.data.properties[game.life.home_id].owners = [-1]
	game.life.state.data.known_people[str(person.data.uid)] = true
	person.move_mode = "work"
	check(not visitors.request(1).ok,"working NPC cannot visit")
	person.move_mode = "routine"
	check(visitors.request(1).ok,"free known NPC starts visit")
	check(visitors.active() and person.move_mode=="life_home_visit","physical travel holds NPC")
	check(not visitors.invite().ok,"cannot invite before arrival")
	var property: Dictionary = game.life.state.data.properties[game.life.home_id]
	person.position = Vector2(property.x,property.y)
	game.life.quick.hide()
	visitors.tick()
	check(visitors.pending.get("stage")=="offered","arrival offers invite")
	check(visitors.sound!=null,"knock sound exists")
	game.life.quick.hide()
	check(visitors.invite().ok,"arrived visitor enters")
	check(person.data.get("gathering_venue","")==game.life.home_id and not person.visible,"existing interior guest render")
	check(not visitors.invite().ok,"repeat invite rejected")
	var broken: Dictionary = director.data().duplicate(true)
	broken.memory[str(person.data.uid)][0].at = -1
	check(not schema.valid_state(broken),"malformed memory rejected")
	other.data.inside = false
	other.data.erase("gathering_venue")
	other.move_mode = "routine"
	game.life.state.data.known_people[str(other.data.uid)] = true
	check(visitors.request(2).ok,"second free visitor can travel")
	visitors.pending.until = game.life.state.now()
	visitors.tick()
	check(not visitors.active() and other.move_mode=="routine","unanswered visitor timeout releases reservation")
	other.move_mode = "life_home_visit"
	game.inside_home = false
	visitors.tick()
	check(other.move_mode=="routine","orphan travel from save released")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("DialogueVisitorTest PASS")
	quit(0 if failures.is_empty() else 1)

