extends RefCounted
# Small folded leaf geometry and branching silhouettes, instanced in two draws.
static func leaf_mesh(material: Material) -> ArrayMesh:
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var vertices=[Vector3(0,0,0),Vector3(-.045,.09,0),Vector3(0,.1,.018),Vector3(.045,.09,0),Vector3(0,.22,0)]
 var uvs=[Vector2(.5,0),Vector2(0,.42),Vector2(.5,.46),Vector2(1,.42),Vector2(.5,1)]
 for face in [[0,2,1],[0,3,2],[1,2,4],[2,3,4]]:
  var normal=(vertices[face[1]]-vertices[face[0]]).cross(vertices[face[2]]-vertices[face[0]]).normalized()
  for index in face:
   surface.set_normal(normal)
   surface.set_uv(uvs[index])
   surface.set_color(Color.WHITE)
   surface.add_vertex(vertices[index])
 var mesh=surface.commit()
 mesh.surface_set_material(0,material)
 return mesh
static func branch(parts: Array,a: Vector3,b: Vector3,radius: float,color: Color) -> void:
 var delta=b-a
 # Scale along the cylinder axes BEFORE rotating; world-axis scaling stretches
 # the circular cross-section vertically and sends branches below their joints.
 parts.append([Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized()))*Basis.from_scale(Vector3(radius,delta.length(),radius)),(a+b)*.5),color])
static func build(street) -> void:
 var rng: RandomNumberGenerator=street.rng
 var wood=CylinderMesh.new()
 wood.top_radius=.55
 wood.bottom_radius=1.0
 wood.height=1
 wood.radial_segments=7
 wood.material=street.base_mat
 var branches: Array=[]
 var leaves: Array=[]
 for point in street.tree_candidates():
  if street._blocked(point): continue
  var near=false
  for existing in street.tree_points:
   if point.distance_to(existing)<3.8: near=true; break
  if near: continue
  street.tree_points.append(point)
  var h=rng.randf_range(4.8,6.5)
  var base=Vector3(point.x,0,point.y)
  var bend=Vector3(rng.randf_range(-.22,.22),0,rng.randf_range(-.22,.22))
  var fork=base+Vector3(0,h*.48,0)+bend
  branch(branches,base,fork,.16,Color(.24,.19,.135))
  branch(branches,fork,base+Vector3(0,h*.94,0)+bend*2,.105,Color(.28,.22,.15))
  var stretch=rng.randf_range(.83,1.12)
  for limb in range(9):
   var angle=limb*TAU/9+rng.randf_range(-.24,.24)
   var direction=Vector3(cos(angle),0,sin(angle))
   var start=fork+Vector3(0,limb*.13,0)
   var end=base+direction*rng.randf_range(1.2,2.05)*stretch+Vector3(0,h*rng.randf_range(.72,.91),0)
   branch(branches,start,end,.065,Color(.27,.21,.14))
   for twig in range(9):
    var origin=start.lerp(end,.45+twig*.065)
    var out=direction.rotated(Vector3.UP,rng.randf_range(-1.1,1.1))
    var tip=origin+out*rng.randf_range(.4,.95)+Vector3(0,rng.randf_range(.15,.75),0)
    branch(branches,origin,tip,.018,Color(.30,.24,.15))
    for k in range(34):
     var along=rng.randf_range(.25,1.1)
     var at=origin.lerp(tip,along)+Vector3(rng.randf_range(-.35,.35),rng.randf_range(-.23,.4),rng.randf_range(-.35,.35))
     var size=rng.randf_range(.72,1.15)
     var basis=Basis.from_euler(Vector3(rng.randf_range(-1.4,1.4),rng.randf()*TAU,rng.randf_range(-1.2,1.2))).scaled(Vector3.ONE*size)
     var color=Color(.115,.19,.065).lerp(Color(.25,.31,.105),rng.randf())
     leaves.append([Transform3D(basis,at),color])
 street._multimesh(wood,branches)
 street._multimesh(leaf_mesh(street.leaf_material),leaves)
