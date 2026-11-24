extends SceneTree
const MAP=preload("village_map.gd")
var failures=[]
func check(ok,message):
 if not ok: failures.append(message);push_error(message)
func _initialize():
 var doc={"schema_version":1,"regions":{"karakuyu":[
  {"id":"custom","kind":"building","x":600,"y":400,"model_3d":2,"scale_3d":1.25,"angle":45,"name":"Placed house"},
  {"id":"custom_door","kind":"door","building_id":"custom","x":610,"y":440},
  {"id":"nearby","kind":"building","x":625,"y":400,"model_3d":8,"scale_3d":.75,"angle":-90}
 ],"sile":[]}}
 for item in doc.regions.karakuyu:
  item.width=100;item.height=100;item.angle=item.get("angle",0);item.solid=item.kind=="building"
  if item.kind=="building":
   item.asset="res://assets/packs/village-3d-previews/03.png";item.service="house";item.name="Placed house";item.price=25
 var validator=preload("res://scripts/life/WorldEditor.gd")
 check(validator.valid(doc),"Godot rejected valid 3D editor document")
 for invalid in [{"model_3d":16},{"model_3d":-1},{"model_3d":1.2},{"model_3d":"1"},{"scale_3d":.49},{"scale_3d":2.01},{"scale_3d":"1"}]:
  var changed=doc.duplicate(true)
  changed.regions.karakuyu[0].merge(invalid,true)
  check(not validator.valid(changed),"Godot accepted invalid 3D editor values")
 var game={"life_state":{"data":{"region_id":"karakuyu","properties":{"karakuyu.toolkit_custom":{"region":"karakuyu","built":true,"x":100,"y":100,"name":"Saved house","building_kind":"house"}}}},"life":{"visits":{"doors":{}}}}
 var adapter=MAP.new()
 if adapter.get_script().get_script_method_list().filter(func(m): return m.name=="buildings")[0].args.size()<2:
  check(false,"Runtime cannot consume authored placement independently of disk")
 else:
  var entries=adapter.call("buildings",game,doc)
  var selected=entries.filter(func(e):return e.id=="karakuyu.toolkit_custom")
  check(selected.size()==1,"Authored house duplicated")
  var e=selected[0]
  check(e.model==2,"Saved property ignored chosen 3D model")
  check(is_equal_approx(e.width,8.0),"Authored size ignored")
  check(e.door==Vector2(610,440),"Authored door lost to stale save position")
  check(is_equal_approx(e.get("angle",0),45),"Building rotation ignored")
  check(entries.any(func(x):return x.id=="karakuyu.toolkit_nearby"),"Nearby authored building silently discarded")
 print("AUTHORED BUILDINGS: ",failures)
 quit(0 if failures.is_empty() else 1)
