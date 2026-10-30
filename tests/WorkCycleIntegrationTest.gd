extends SceneTree
const CharacterArt = preload("res://scripts/CharacterVisual.gd")
const WorkArt = preload("res://scripts/WorkAnimation.gd")

func _initialize() -> void: call_deferred("run")

func make_person(profile: Dictionary, skin: int = 0):
	var person = load("res://scripts/Villager.gd").new()
	person.setup(profile,skin)
	root.add_child(person)
	person.set_process(false)
	person.action_visual.set_process(false)
	return person

func assert_original(person, original: Texture2D) -> void:
	assert(not person.work_cycle_active,"Leaving work must clear the full-body work pose")
	assert(person.sprite.texture==original,"Restore the exact cached identity, not a generic body")
	assert(person.sprite.offset==Vector2(0,-28))
	assert(person.sprite.hframes==4 and person.sprite.vframes==4)

func run() -> void:
	var profiles := [{"job":"Oduncu","gender":"male"},{"job":"Çiftçi","gender":"female"},{"job":"Demirci","gender":"male"}]
	for profile in profiles:
		var person = make_person(profile,2)
		var original: Texture2D = person.sprite.texture
		assert(original==CharacterArt.texture(profile,2))
		person.go_to(Vector2(100,0),"work")
		person._process(0.1)
		assert(person.walking)
		assert_original(person,original)
		# Arrive without altering identity or using the walking atlas as work art.
		person.position = person.destination
		for facing in range(4):
			person.facing = facing
			person._process(0.21)
			assert(person.work_cycle_active and not person.walking)
			assert(person.sprite.texture==WorkArt.texture(profile,2))
			assert(int(person.sprite.frame/4)==facing)
			assert(person.sprite.offset==Vector2(0,-40) and person.sprite.position.y==0)
			assert(not person.tool_handle.visible and not person.tool_head.visible,"Painted tools replace legacy tools")
			person.action_visual._process(0.1)
			assert(person.action_visual.action in ["woodcutting","production"])
		# Pause freezes the selected frame instead of reverting or advancing it.
		var frame: int = person.sprite.frame
		person.simulation_paused = true
		person._process(1)
		assert(person.work_cycle_active and person.sprite.frame==frame)
		person.simulation_paused = false
		person.go_to(person.position+Vector2(-100,0),"routine")
		person._process(0.1)
		assert(person.walking and person.facing==1)
		assert_original(person,original)
		assert(not person.tool_handle.visible and not person.tool_head.visible)
		person.destination = person.position
		person.move_mode = "work"
		person._process(0.25)
		assert(person.work_cycle_active)
		person.move_mode = "attack"
		person._process(0.1)
		assert_original(person,original)
		assert(person.tool_handle.visible and person.tool_head.visible,"Combat keeps its existing tool rendering")
		person.move_mode = "work"
		person._process(0.25)
		assert(person.work_cycle_active)
		person.move_mode = "down"
		person._process(0.1)
		assert_original(person,original)
		assert(not person.tool_handle.visible and not person.tool_head.visible)
		person.free()
	# An elderly woodcutter must never turn into the younger work-sheet identity.
	var elder = make_person({"age":70,"job":"Oduncu","gender":"male"},2)
	elder.move_mode = "work"
	elder._process(0.3)
	assert(not elder.work_cycle_active)
	assert(elder.shared_animation.actor=="elder")
	assert(elder.sprite.texture==elder.shared_animation.texture("elder","elder_idle"),"Elder keeps its own shared model")
	elder.action_visual._process(0.1)
	assert(elder.action_visual.action=="woodcutting","Unsupported identities retain their fallback action")
	elder.free()
	print("WORK_CYCLE_INTEGRATION_PASS: all directions, identity restoration, walking/combat/down, pause and fallback")
	quit()
