extends SceneTree
# In-memory validation only: never creates/resets maplayout or save profiles.
const EDITOR = preload("res://scripts/life/WorldEditor.gd")

func _initialize() -> void:
	var doc: Dictionary = {"schema_version":1,"regions":{"karakuyu":[],"sile":[]},"housing_zones":{"karakuyu":[{"id":"keep_living","x":300,"y":250,"width":360,"height":420}],"sile":[]}}
	var safe: bool = EDITOR.valid(doc)
	doc.visual_overrides = {"karakuyu":{"native.legacy_2":{"asset":"res://assets/visual/buildings/inn.png"},"home.0":{"asset":"res://assets/visual/buildings/cottage.png"},"decor.lantern.0":{"hidden":true}}}
	safe = safe and EDITOR.valid(doc)
	safe = safe and EDITOR.visual_override(doc,"karakuyu","home.0").get("asset","")=="res://assets/visual/buildings/cottage.png"
	safe = safe and doc.housing_zones.karakuyu.size()==1
	var modified: Dictionary = doc.duplicate(true)
	modified.visual_overrides.karakuyu["home.0"] = {"hidden":true}
	safe = safe and not EDITOR.valid(modified)
	modified = doc.duplicate(true)
	modified.visual_overrides.karakuyu["decor.stage"] = {"hidden":true,"x":1000,"y":950}
	safe = safe and EDITOR.valid(modified)
	modified = doc.duplicate(true)
	modified.visual_overrides.karakuyu["decor.tree.0"] = {"x":400,"y":550}
	safe = safe and EDITOR.valid(modified)
	var entry = preload("res://scripts/life/WorldDecor.gd").entries("karakuyu").filter(func(v): return v.key=="decor.tree.0")[0]
	safe = safe and preload("res://scripts/life/WorldDecor.gd").position(entry,modified.visual_overrides.karakuyu)==Vector2(400,550)
	modified.visual_overrides.karakuyu["decor.tree.0"].x=-1
	safe = safe and not EDITOR.valid(modified)
	if safe:
		print("WorldVisualOverridesGodotSmoke PASS")
	else:
		push_error("Visual override schema, protected buildings or Living integrity failed")
	quit(0 if safe else 1)
