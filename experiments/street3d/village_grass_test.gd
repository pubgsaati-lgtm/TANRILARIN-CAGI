extends SceneTree
const GRASS=preload("village_grass.gd")
class Street:
 extends RefCounted
 var footprints=[Rect2(-3,-3,2,2)]
 var houses=[{}]
 var tree_points=[Vector2(3,-3)]
 var game={"world":{"world_size":Vector2(2496,1664)}}
 var world=Node3D.new()
 func road_dist(p): return absf(p.x)
 func _ground_color(p,_h): return Color(0,1 if p.y>4 else 0,1 if p.y< -4 else 0,1)
 func door_position(_i): return Vector3(3,0,0)
 func height(_x,_z): return 0.0
func _initialize():
 var street=Street.new()
 for p in [Vector2(0,0),Vector2(-2,-2),Vector2(3,1),Vector2(3,-3),Vector2(-4,5),Vector2(-4,-5)]:
  assert(not GRASS.allowed(street,p),"Grass exclusion failed at "+str(p))
 for angle in range(0,360,30):
  var approach=Vector2(3,0)+Vector2.RIGHT.rotated(deg_to_rad(angle))*2.1
  assert(not GRASS.allowed(street,approach),"Rotated door approach must stay clear")
 assert(GRASS.allowed(street,Vector2(-4,0)))
 assert(GRASS.tuft_mesh().get_faces().size()==45)
 # Test CPU placements: the headless dummy renderer does not retain GPU transforms.
 var chunks=GRASS.placements(street)
 assert(chunks==GRASS.placements(street),"Placement must be deterministic")
 var total=0
 for key in chunks:
  for item in chunks[key]:
   var p=item[0].origin+Vector3(key.x*GRASS.CHUNK_SIZE,0,key.y*GRASS.CHUNK_SIZE)
   assert(GRASS.allowed(street,Vector2(p.x,p.z)))
   total+=1
 assert(total>0 and total<=GRASS.MAX_TUFTS)
 GRASS.build(street)
 var rendered=0
 for node in street.world.get_children():
  rendered+=node.multimesh.instance_count
  # Reproduce playable_street camera distance at multiple orbit angles.
  for orbit in [0.0,90.0,180.0,270.0]:
   var camera_basis=Basis.from_euler(Vector3(deg_to_rad(-30.0),deg_to_rad(orbit),0))
   var camera_position=node.position+camera_basis.z*120.0
   var distance=camera_position.distance_to(node.position)
   assert(node.visibility_range_begin==0.0 or distance>=node.visibility_range_begin)
   assert(node.visibility_range_end==0.0 or distance<node.visibility_range_end,"Grass hidden from the 120m orthographic camera")
 assert(rendered==total)
 street.world.free()
 print("GRASS: exclusion, mesh, budget, culling, deterministic placement passed; tufts=",total)
 quit()
