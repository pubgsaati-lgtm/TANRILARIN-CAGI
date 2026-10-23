extends SceneTree
func _initialize() -> void:
	var art = load("res://scripts/CharacterVisual.gd")
	art.texture(art.PLAYER_PROFILE).get_image().save_png("res://assets/characters/player/young_bearded_walk.png")
	art.seated_texture(art.PLAYER_PROFILE).get_image().save_png("res://assets/characters/player/young_bearded_seated.png")
	quit()
