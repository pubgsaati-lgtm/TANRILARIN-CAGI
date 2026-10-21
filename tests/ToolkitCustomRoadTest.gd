extends SceneTree
const EDITOR := preload("res://scripts/life/WorldEditor.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var roads: Array=[]
	for index in 3:
		roads.append({"id":"custom_"+str(index),"kind":"road","x":float(400+index*180),"y":float(800+index*100),"width":160.0,"height":55.0,"angle":0.0,"solid":false})
	var doc: Dictionary={"schema_version":1,"road_mode":{"karakuyu":"custom","sile":"legacy"},"regions":{"karakuyu":roads,"sile":[]}}
	if not EDITOR.valid(doc):
		push_error("CUSTOM ROADS INVALID");quit(1);return
	doc.regions.karakuyu[0].solid=true
	if EDITOR.valid(doc):
		push_error("BLOCKING ROAD ACCEPTED");quit(1);return
	doc.regions.karakuyu[0].solid=false
	doc.regions.karakuyu.pop_back()
	if EDITOR.valid(doc):
		push_error("UNFINISHED CUSTOM ROAD GRID ACCEPTED");quit(1);return
	print("ToolkitCustomRoadTest PASS")
	quit(0)
