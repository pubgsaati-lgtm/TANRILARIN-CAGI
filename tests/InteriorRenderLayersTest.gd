extends SceneTree
const LAYER = preload("res://scripts/life/InteriorObjects.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scenarios: Dictionary = {
		"res://assets/objects/hali_yesil_01.png":"floor",
		"res://assets/objects/duvar_mumluk_02.png":"wall",
		"res://assets/objects/minber_01.png":"object",
		"res://assets/objects/avize_01.png":"ceiling"
	}
	for asset in scenarios:
		if LAYER.render_layer({"asset":asset})!=scenarios[asset]:
			push_error("WRONG LEGACY LAYER: "+str(asset));quit(1);return
	var item: Dictionary = {"id":"test_lamp","asset":"res://assets/objects/avize_01.png","x":640,"y":350,"width":100,"height":80,"angle":0,"z":0,"solid":false,"collision":{"width":80,"height":40},"behavior":"decor","flip_x":false,"flip_y":false,"layer":"ceiling"}
	if not LAYER.valid(item):
		push_error("CEILING LAYER CANNOT LOAD");quit(1);return
	item.layer="impossible"
	if LAYER.valid(item):
		push_error("UNKNOWN RENDER LAYER ACCEPTED");quit(1);return
	print("InteriorRenderLayersTest PASS")
	quit(0)
