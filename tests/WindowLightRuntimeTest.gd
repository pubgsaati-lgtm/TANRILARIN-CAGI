extends SceneTree
func _initialize() -> void:
	var model = preload("res://scripts/visual/InteriorWindowLight.gd")
	var light := {"id":"window_1","x":440,"y":160,"width":65,"length":200,"angle":15,"strength":0.12,"color":"#ffe3a8","night_color":"#a8caff","enabled":true,"day":true,"night":true}
	assert(model.valid({"room":[light]}))
	assert(model.valid({}),"legacy rooms remain valid without window lights")
	var bad: Dictionary = light.duplicate()
	bad.length = -5
	assert(not model.valid({"room":[bad]}))
	bad = light.duplicate(); bad.strength = NAN
	assert(not model.valid({"room":[bad]}))
	assert(not model.valid({"room":[light,light]}),"duplicate identifiers rejected")
	print("WindowLightRuntimeTest PASS")
	quit()
