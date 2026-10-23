extends SceneTree
const EDITOR := preload("res://scripts/life/WorldEditor.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var home: Dictionary={"id":"home_test","kind":"building","service":"house","name":"Test evi","price":25,"asset":"res://assets/objects/house_0.png","x":1600.0,"y":1160.0,"width":140.0,"height":150.0,"angle":0.0,"solid":true}
	var door: Dictionary={"id":"door_test","kind":"door","building_id":"home_test","x":1600.0,"y":1190.0,"width":40.0,"height":40.0,"angle":0.0,"solid":false}
	var layout: Dictionary={"schema_version":1,"regions":{"karakuyu":[home,door],"sile":[]}}
	if not EDITOR.valid(layout): push_error("Door validation rejected test house");quit(1);return
	var links: Array[Dictionary] = EDITOR.linked_doors("karakuyu",layout)
	if links.filter(func(link): return str(link.id).contains(".toolkit_")).size()!=1 or links[0].id!="karakuyu.toolkit_home_test":
		push_error("Door did not link to real house ID");quit(1);return
	door.building_id="missing"
	if EDITOR.valid(layout): push_error("Orphan door accepted");quit(1);return
	door.building_id="home_test";door.x=2350.0
	if EDITOR.valid(layout): push_error("Remote door accepted");quit(1);return
	print("ToolkitDoorLinkTest PASS")
	quit(0)
