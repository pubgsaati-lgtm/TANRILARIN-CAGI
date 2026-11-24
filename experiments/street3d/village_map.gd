extends RefCounted
const EDITOR=preload("res://scripts/life/WorldEditor.gd")
const ORIGIN=Vector2(1248,832)
const SCALE=24.0
static func ground(at: Vector2) -> Vector2: return (at-ORIGIN)/SCALE
static func map_point(at: Vector2) -> Vector2: return at*SCALE+ORIGIN
static func buildings(game, candidate: Dictionary = {}) -> Array:
 var result: Array=[]
 var region: String=game.life_state.data.region_id
 var properties: Dictionary=game.life_state.data.properties
 var document=EDITOR.read_document() if candidate.is_empty() else candidate
 # Keep existing IDs and exact door coordinates; no new deeds or households.
 var ids=properties.keys()
 ids.sort()
 ids.erase(region+".founder_home")
 ids.push_front(region+".founder_home")
 for id in ids:
  var p: Dictionary=properties.get(id,{})
  if p.get("region","")!=region or not p.get("built",false) or p.has("secret_parent"): continue
  var door=Vector2(float(p.x),float(p.y))
  if id==region+".founder_home": door=game.home_pos+Vector2(0,30)
  if str(id).begins_with(region+".home_"):
   var number=int(str(id).get_slice("home_",1))
   door=game.world.home_door(number)
  for linked in EDITOR.linked_doors(region,document):
   if linked.id==id: door=linked.position
  var model=posmod(hash(str(id)),10)
  if str(id).begins_with(region+".home_"): model=int(str(id).get_slice("home_",1))%10
  var kind=str(p.get("building_kind","house"))
  if kind in ["han","inn"]: model=10
  elif kind in ["dergah","tekke","mescit"]: model=11
  result.append({"id":str(id),"name":str(p.get("name","Ev")),"door":door,"model":model,"width":5.2,"visit":""})
 # Native workshops and authored decorative buildings retain their map locations.
 for native in EDITOR.native_world_buildings():
  var at=EDITOR.native_point(region,str(native.id),Vector2(native.x,native.y),document)+Vector2(0,34)
  if result.any(func(e): return e.door.distance_to(at)<45): continue
  result.append({"id":region+"."+str(native.room_id),"name":str(native.name),"door":at,"model":int(native.style)%10,"width":5.2,"visit":""})
 for item in document.regions.get(region,[]):
  if item.get("kind","")!="building": continue
  var at=Vector2(float(item.x),float(item.y)+30)
  var identifier=region+".toolkit_"+str(item.id)
  var matching=result.filter(func(e): return e.id==identifier)
  if matching.is_empty():
   # Legacy PNG decor kept its proximity rule. Explicit 3D placements never
   # disappear merely because a neighboring authored building is nearby.
   if not item.has("model_3d") and result.any(func(e): return e.door.distance_to(at)<60): continue
   var added={"id":identifier,"name":str(item.get("name","Bina")),"door":at,"model":posmod(hash(str(item.id)),10),"width":5.2,"visit":""}
   result.append(added)
   matching.append(added)
  if item.has("model_3d"):
   var entry: Dictionary=matching[0]
   entry.model=int(item.model_3d)
   entry["scale_3d"]=float(item.get("scale_3d",1.0))
   entry["angle"]=float(item.get("angle",0))
   entry.door=at
   for linked in document.regions.get(region,[]):
    if linked.get("kind","")=="door" and linked.get("building_id","")==str(item.id):
     entry.door=Vector2(float(linked.x),float(linked.y))
     break
 # Shop/house visitors still go through the original access/knock system.
 for id in game.life.visits.doors:
  var door: Dictionary=game.life.visits.doors[id]
  if door.get("region",region)!=region: continue
  var at: Vector2=game.life.visits.door_point(door)
  var exact=-1
  for i in range(result.size()):
   if result[i].visit=="" and (result[i].door.distance_to(at)<.1 or (result[i].id==str(door.get("property_id","")) and result[i].door.distance_to(at)<=85)): exact=i; break
  if exact>=0: result[exact].visit=id
  else:
   # Multiple services never disappear into the nearest building. Each real
   # door keeps its own target and access radius, without duplicating a model.
   result.append({"id":"visit:"+str(id),"name":str(door.get("name","Kapı")),"door":at,"access_point":at,"model":0,"width":0.0,"visit":str(id),"portal":true})
 var sizes: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://experiments/street3d/assets/trellis/village_sizes.json"))
 for entry in result:
  if not entry.get("portal",false):
   entry.width=float(sizes.widths[int(entry.model)])*float(entry.scale_3d) if entry.has("scale_3d") else float(sizes.get("plot_widths",{}).get(str(entry.id),sizes.widths[int(entry.model)]))
 return result
static func roads(region: String) -> Array:
 var result: Array=[]
 var document=EDITOR.read_document()
 if not EDITOR.use_custom_roads(region):
  for path in preload("res://scripts/VillageDecor.gd").ROADS:
   var converted: Array=[]
   for point in path: converted.append(ground(point))
   result.append(converted)
  for path in [[Vector2(0,822),Vector2(2496,822)],[Vector2(1250,0),Vector2(1250,1664)],[Vector2(600,560),Vector2(1900,560)],[Vector2(430,1100),Vector2(2100,1100)]]:
   result.append([ground(path[0]),ground(path[1])])
 for item in document.regions.get(region,[]):
  if item.get("kind","")!="road": continue
  var c=Vector2(float(item.x),float(item.y))
  var axis=Vector2.RIGHT.rotated(deg_to_rad(float(item.get("angle",0))))*float(item.get("width",80))*.5
  result.append([ground(c-axis),ground(c+axis)])
 return result
