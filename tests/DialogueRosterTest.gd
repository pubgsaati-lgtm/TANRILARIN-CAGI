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
	var director = game.life.dialogue
	var schema = preload("res://scripts/life/DialogueSchema.gd")
	var rule := {"uid":"sile:1","condition":"always","line":"Kıyı sohbeti.","replies":[{"text":"Dinle","action":"listen"}]}
	check(schema.valid_rule(rule),"UID rule accepted for non-pilot region")
	var malformed: Dictionary = rule.duplicate(true)
	malformed.uid = "sile:not-an-id"
	check(not schema.valid_rule(malformed),"malformed UID rejected")
	if director.has_method("roster"):
		var roster: Array = director.roster()
		check(roster.size()>=16,"all NPCs from both regions available before travel")
		var legacy := {"npc":1,"condition":"always","line":"Eski Leyla konuşması.","replies":[{"text":"Dinle","action":"listen"}]}
		check(schema.matches(legacy,{"uid":"karakuyu:1","id":1}),"legacy Leyla retained")
		check(not schema.matches(legacy,{"uid":"sile:1","id":1}),"legacy cannot match Elif")
		check(not schema.matches(rule,{"uid":"karakuyu:1","id":1}),"same local ID does not cross regions")
		var known_before: Dictionary = game.life.state.data.known_people.duplicate(true)
		var editor = preload("res://scripts/life/DialogueEditor.gd").new()
		editor.setup(director)
		check(editor.npc_field.item_count==roster.size(),"editor includes entire roster")
		var index := -1
		for i in range(roster.size()):
			if roster[i].uid=="sile:1": index = i
		check(index>=0,"Elif selectable")
		if index>=0:
			editor.npc_field.select(index)
			editor.line_field.text = "Merhaba {name}. {memory}"
			editor.preview()
			check(not editor.preview_label.text.is_empty(),"remote roster preview available without travel")
			editor.save_rule()
			check(director.data().rules[-1].uid=="sile:1","editor binds stable UID")
			check(schema.valid_state(director.data()),"UID authoring state validates for saves")
			var restored = preload("res://scripts/life/LifeState.gd").new()
			restored.setup(game,game.life_catalog)
			check(restored.restore(game.life.state.snapshot()).is_empty(),"UID rule whole-save roundtrip")
			check(restored.data.living.dialogue.rules[-1].uid=="sile:1","saved UID survives restore")
			editor.delete_rule()
		check(game.life.state.data.known_people==known_before,"authoring does not introduce NPCs")
		var person = director.npc(0)
		person.data.community_memories = []
		check(director.render_line("{memory}",person.data).is_empty(),"no invented memory")
		person.data.community_memories.append({"key":"aid_bread","text":"Ekmek paylaştın.","at":0})
		check("Ekmek paylaştın." in director.render_line("{memory}",person.data),"template uses actual personal memory")
	else: check(false,"roster API missing")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("DialogueRosterTest PASS")
	quit(0 if failures.is_empty() else 1)



