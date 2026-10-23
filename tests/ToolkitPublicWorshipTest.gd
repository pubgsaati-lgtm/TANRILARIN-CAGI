extends SceneTree
const EDITOR := preload("res://scripts/life/WorldEditor.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var mosque: Dictionary = {"id":"test_ev_worship","kind":"building","service":"worship","name":"Karakuyu Camisi","price":5,"asset":"res://assets/objects/house_0.png","x":1000.0,"y":800.0,"width":170.0,"height":165.0,"angle":0.0,"solid":true}
	var door: Dictionary = {"id":"door_mosque","kind":"door","building_id":"test_ev_worship","x":1000.0,"y":850.0,"width":40.0,"height":40.0,"angle":0.0,"solid":false}
	var layout: Dictionary = {"schema_version":1,"regions":{"karakuyu":[mosque,door],"sile":[]}}
	if not EDITOR.valid(layout): push_error("MOSQUE LINK INVALID");quit(1);return
	var property: Dictionary = EDITOR.property_record("karakuyu",mosque)
	if not property.public_access or property.building_kind!="mescit" or property.price!=0 or not property.owners.is_empty(): push_error("MOSQUE FOR SALE");quit(1);return
	var links: Array[Dictionary] = EDITOR.linked_doors("karakuyu",layout)
	if links.filter(func(link): return str(link.id).contains(".toolkit_")).size()!=1 or links[0].id!="karakuyu.toolkit_test_ev_worship": push_error("DOOR ID LOST");quit(1);return
	mosque.solid=false
	if EDITOR.valid(layout): push_error("NO-COLLISION MOSQUE ACCEPTED");quit(1);return
	print("ToolkitPublicWorshipTest PASS");quit(0)
