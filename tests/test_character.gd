extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path: String = "res://VISUAL_KIT/character/CharacterVisual.tscn"
	if not ResourceLoader.exists(path):
		push_error("Character scene is required")
		quit(1)
		return
	var actor: Node = load(path).instantiate()
	root.add_child(actor)
	await process_frame
	var vectors: Array[Vector2] = [Vector2.RIGHT, Vector2(1,1), Vector2.DOWN, Vector2(-1,1), Vector2.LEFT, Vector2(-1,-1), Vector2.UP, Vector2(1,-1)]
	var directions: Array[String] = ["e","se","s","sw","w","nw","n","ne"]
	for i: int in range(8):
		actor.set_motion(vectors[i])
		assert(actor.current_direction == directions[i])
		for action: String in ["idle","walk","run","attack","hurt","death","interact"]:
			assert(actor.get_node("Body").sprite_frames.has_animation(action + "_" + directions[i]))
	actor.set_equipment({"armor":"iron_cuirass", "weapon":"silver_sword", "cape":"crimson_cloak"})
	assert(actor.get_node("Armor").visible and actor.get_node("Weapon").visible and actor.get_node("Cape").visible)
	assert(actor.get_node("Cape").sprite_frames != actor.get_node("Body").sprite_frames)
	assert(actor.get_node("Cape").sprite_frames.get_frame_count("cloth_s") == 2)
	assert(actor.get_node("Cape").modulate == Color.WHITE)
	actor.set_motion(Vector2.UP)
	assert(actor.get_node("Cape").z_index > actor.get_node("Body").z_index)
	actor.set_motion(Vector2.DOWN)
	assert(actor.get_node("Cape").z_index == actor.get_node("Body").z_index)
	assert(actor.get_node("Cape").get_index() < actor.get_node("Body").get_index())
	# Measured neck positions in the source rig, relative to its foot pivot.
	# In particular run_n frame 2 raises the shoulders above the fixed old cape.
	actor.set_process(false)
	for sample: Array in [
		[Vector2.UP, "idle", 0, Vector2(4.5, -105)],
		[Vector2.UP, "walk", 2, Vector2(10.5, -116)],
		[Vector2(1,-1), "attack", 2, Vector2(45.5, -88)],
	]:
		actor.reset()
		actor.set_motion(sample[0])
		if sample[1] == "idle": actor.set_motion(Vector2.ZERO)
		if sample[1] == "attack": actor.play_action("attack")
		actor.body.pause()
		actor.body.frame = sample[2]
		actor._sync_equipment()
		var cloth: AnimatedSprite2D = actor.get_node("Cape")
		var texture_origin: Vector2 = cloth.offset
		if cloth.centered: texture_origin -= cloth.sprite_frames.get_frame_texture(cloth.animation, cloth.frame).get_size() * 0.5
		var collar: Vector2 = cloth.transform * (texture_origin + Vector2(192, 48))
		var shoulder: Vector2 = actor.body.position + (sample[3] * actor.body.scale).rotated(actor.body.rotation)
		if collar.distance_to(shoulder) > 2.0:
			push_error("Cape collar must attach to animated shoulders, not waist: " + str(sample))
			quit(1)
			return
	actor.reset()
	actor.set_process(true)
	actor.set_equipment({})
	assert(not actor.get_node("Weapon").visible)
	actor.set_equipment({"armor":"pilgrim_coat"})
	var leather: Texture2D = actor.get_node("Armor").sprite_frames.get_frame_texture("default", 0).atlas
	actor.set_equipment({"armor":"iron_cuirass"})
	var iron: Texture2D = actor.get_node("Armor").sprite_frames.get_frame_texture("default", 0).atlas
	assert(leather != iron, "Changing armor must change actual independent image art")
	actor.set_equipment({"armor":"iron_cuirass", "weapon":"silver_sword", "cape":"crimson_cloak"})
	actor.set_motion(Vector2.ZERO)
	actor.play_action("interact")
	var gesture: AnimationPlayer = actor.get_node("Gesture")
	assert(gesture.has_animation("interact") and gesture.has_animation("RESET"))
	assert(gesture.get_animation("interact").track_get_path(0) == NodePath("Body:rotation"))
	assert(gesture.get_animation("interact").track_get_path(1) == NodePath("Body:position"))
	assert(is_equal_approx(gesture.get_animation("interact").length, 0.8))
	actor.set_process(false)
	actor.get_node("Body").pause()
	var body_node: Node2D = actor.get_node("Body")
	var armor_node: Node2D = actor.get_node("Armor")
	var weapon_node: Node2D = actor.get_node("Weapon")
	var armor_relative: Transform2D = body_node.transform.affine_inverse() * armor_node.transform
	var weapon_relative: Transform2D = body_node.transform.affine_inverse() * weapon_node.transform
	var cape_relative: Transform2D = body_node.transform.affine_inverse() * actor.get_node("Cape").transform
	for phase: float in [0.2, 0.2, 0.2]:
		actor._process(phase)
		assert(gesture.current_animation_position > 0.0)
		assert(absf(body_node.rotation) > 0.05, "Serialized AnimationPlayer clip must actually animate the bow")
		assert((body_node.transform.affine_inverse() * armor_node.transform).is_equal_approx(armor_relative), "Armor must remain registered during interaction")
		assert((body_node.transform.affine_inverse() * weapon_node.transform).is_equal_approx(weapon_relative), "Weapon must remain registered during interaction")
		assert((body_node.transform.affine_inverse() * actor.get_node("Cape").transform).is_equal_approx(cape_relative), "Cape must share the body foot pivot during interaction")
	actor.reset()
	assert(body_node.position.is_zero_approx() and is_zero_approx(body_node.rotation))
	assert(not gesture.is_playing())
	actor.set_process(true)
	actor.play_action("death")
	assert(actor.get_node("Body").sprite_frames.get_frame_count("death_s") == 6)
	actor.set_motion(Vector2.RIGHT)
	assert(actor.current_action == "death")
	assert(not actor.get_node("Body").sprite_frames.get_animation_loop("death_" + actor.current_direction))
	actor.get_node("Body").frame = 5
	actor._sync_equipment()
	assert(not actor.get_node("Cape").visible, "A fallen actor must not leave an upright floating cape")
	actor.reset()
	assert(actor.get_node("Cape").visible)
	assert(actor.current_action == "idle")
	actor.set_actor_style("hero")
	for direction: String in directions:
		for action: String in ["idle", "walk", "run", "attack", "hurt", "death", "interact"]:
			var animation: String = action + "_" + direction
			assert(actor.get_node("Body").sprite_frames.get_frame_count(animation) == 4)
			for index: int in range(4):
				assert(actor.get_node("Body").sprite_frames.get_frame_texture(animation, index) != null)
	actor.set_actor_style("child")
	assert(actor.get_node("Body").scale.y < 0.4)
	assert(actor.get_node("Body").sprite_frames.get_frame_count("walk_s") == 2)
	actor.set_actor_style("villager")
	assert(actor.get_node("Body").sprite_frames.get_frame_count("walk_n") == 2)
	actor.play_action("interact")
	await create_timer(1.2).timeout
	assert(actor.current_action == "idle")
	actor.free()
	print("PASS character directions, actions, equipment, death/reset, child and interaction")
	quit(0)
