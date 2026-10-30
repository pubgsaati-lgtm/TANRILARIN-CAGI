extends SceneTree
const EDITOR = preload("res://scripts/life/WorldEditor.gd")
class State:
	var data := {"properties":{}}
class Life:
	var state = State.new()
func _initialize() -> void:
	var entry := {"id":"ready_dergah_1","kind":"building","service":"house","ready_preset":"dergah","name":"Dergâh","asset":"res://assets/packs/dergah-kit/exterior.png","x":528,"y":432,"width":174,"height":165,"angle":0,"solid":true}
	var document := {"schema_version":1,"regions":{"karakuyu":[entry],"sile":[]}}
	var life = Life.new()
	var identifier := "karakuyu.toolkit_ready_dergah_1"
	EDITOR.ensure_properties(life,document)
	var property: Dictionary = life.state.data.properties[identifier]
	var ok: bool = property.owners==[-1] and property.price==0 and property.building_kind=="dergah"
	property.owners=[]
	property.layout=[{"id":"user_cushion","type":9,"x":600,"y":350}]
	property.custom_test="preserve"
	EDITOR.ensure_properties(life,document)
	ok = ok and property.owners==[-1] and property.layout.size()==1 and property.custom_test=="preserve"
	var snapshot := JSON.stringify(property)
	EDITOR.ensure_properties(life,document)
	ok = ok and snapshot==JSON.stringify(property)
	property.owners=[3]
	property.history=[{"reason":"donation"}]
	EDITOR.ensure_properties(life,document)
	ok = ok and property.owners==[3]
	property.owners=[]
	EDITOR.ensure_properties(life,document)
	ok = ok and property.owners.is_empty()
	entry.ready_preset="village"
	ok = ok and EDITOR.property_record("karakuyu",entry).owners.is_empty()
	entry.ready_preset="dergah"
	entry.service="worship"
	ok = ok and EDITOR.property_record("karakuyu",entry).owners.is_empty()
	if not ok: push_error("Lodge ownership, migration or preservation failed")
	else: print("LodgeOwnershipTest PASS")
	quit(0 if ok else 1)
