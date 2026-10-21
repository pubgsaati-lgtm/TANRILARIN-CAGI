extends SceneTree
const OPTIONS := preload("res://scripts/ui/VisualOptions.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var original: Dictionary = {"enabled":false,"intensity":4.0,"fog":"low","mood":"fear","unknown":"do not keep"}
	var out: Dictionary = OPTIONS.sanitize(original)
	if out.enabled or absf(float(out.intensity)-1.5)>0.001 or out.fog!="low" or out.mood!="fear" or out.has("unknown"):
		push_error("Visual preferences were not sanitized")
		quit(1)
		return
	out = OPTIONS.sanitize({"enabled":"bad","intensity":-20,"fog":"wild","mood":"green"})
	if not out.enabled or float(out.intensity)!=0.25 or out.fog!="normal" or out.mood!="neutral":
		push_error("Visual defaults/ranges are unsafe")
		quit(1)
		return
	print("VisualOptionsTest PASS")
	quit(0)
