extends "res://scripts/life/LifeService.gd"
func data() -> Dictionary:
	var root: Dictionary=life.powers.data()
	if not root.has("village_continuity"):
		root.village_continuity={"gardens":{},"reputation":{},"letters":[],"offers":{},"scene":{},"party":[],"returning":{},"last_letter":0.0,"last_scene":0.0}
	return root.village_continuity
func tick() -> void:
	life.village_scenes.tick()
	life.road_party.advance(state.now())
func advance(to: float) -> void:
	life.garden.advance(to)
	life.village_letters.advance(to)
	life.road_party.advance(to)
