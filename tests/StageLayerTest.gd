extends SceneTree

func _initialize() -> void:
	var world := Node2D.new()
	var ground := Node2D.new()
	var actors := Node2D.new()
	world.add_child(ground)
	world.add_child(actors)
	actors.y_sort_enabled = true
	var art = load("res://scripts/visual/StageVisual.gd")
	var deck: Node2D = art.install(world,actors,Vector2(1250,780))
	assert(deck.get_parent()==world,"Walkable deck must not sort in front of actors")
	assert(deck.get_index()>ground.get_index() and deck.get_index()<actors.get_index())
	assert(deck.z_index==0,"Negative z would hide deck beneath ground")
	var lectern: Node2D = actors.get_node("SermonLecternForeground")
	assert(lectern.position.y<710 and lectern.position.y>695,"Lectern sorts at its own feet")
	var face: Polygon2D = lectern.get_node("ClippedLectern")
	assert(face.polygon.size()==face.uv.size())
	assert(face.texture==deck.texture)
	var speaker: Vector2 = Vector2(1250,780)+art.SPEAKER_OFFSET
	assert(speaker.y>lectern.position.y and speaker.y<740,"Speaker stands visibly on deck")
	assert(speaker.x<1240,"Speaker clears tall lectern")
	world.free()
	print("STAGE_LAYER_PASS: deck below actors, clipped lectern independent depth, speaker clear on platform")
	quit()
