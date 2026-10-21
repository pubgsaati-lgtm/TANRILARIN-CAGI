extends SceneTree
const EDITOR := preload("res://scripts/life/WorldEditor.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var record: Dictionary = {"id":"shoproad_home","kind":"building","service":"house","name":"Yeni köy evi","price":25,"asset":"res://assets/objects/house_0.png","x":820.0,"y":1320.0,"width":120.0,"height":120.0,"angle":0.0,"solid":true}
	var document: Dictionary = {"schema_version":1,"regions":{"karakuyu":[record],"sile":[]}}
	if not EDITOR.valid(document) or EDITOR.property_record("karakuyu",record).get("owners",[3]).is_empty()==false:
		push_error("NEW TOOLKIT PROPERTY FAILED VALIDATION")
		quit(1);return
	record.solid=false
	if EDITOR.valid(document):
		push_error("WALK-THROUGH FUNCTIONAL HOUSE ACCEPTED")
		quit(1);return
	record.solid=true
	record.service="shop"
	if EDITOR.valid(document):
		push_error("UNSTAFFED SHOP WAS ACCEPTED WITHOUT ECONOMY CONTRACT")
		quit(1);return
	record.shop_kind="greengrocer"
	record.owner_id=0
	if not EDITOR.valid(document):
		push_error("STAFFED SHOP CONFIGURATION WAS REJECTED")
		quit(1);return
	print("WorldEditorPropertyTest PASS")
	quit(0)
