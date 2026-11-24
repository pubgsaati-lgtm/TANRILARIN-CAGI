extends RefCounted
# Build once: small spatial batches cull independently, with no per-frame script.
const MAP=preload("village_map.gd")
const CHUNK_SIZE=8.0
const MAX_TUFTS=22000
const SPACING=.46

static func allowed(street,p: Vector2) -> bool:
 if street.road_dist(p)<1.9: return false
 var blend: Color=street._ground_color(p,0.0)
 if blend.r>.08 or blend.g>.04 or blend.b>.04: return false
 for rect in street.footprints:
  if rect.grow(.45).has_point(p): return false
 for i in range(street.houses.size()):
  var door: Vector3=street.door_position(i)
  # Clear the threshold and approach for every building rotation and portal.
  if p.distance_squared_to(Vector2(door.x,door.z))<2.2*2.2: return false
 for point in street.tree_points:
  if p.distance_squared_to(point)<.25: return false
 return true

static func tuft_mesh() -> ArrayMesh:
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(5):
  var angle=float(i)*2.39996
  var base=Vector3(cos(angle)*.035,0,sin(angle)*.035)
  var side=Vector3(cos(angle),0,sin(angle))*.020
  var tip=base+Vector3(sin(angle)*.065,.15+float(i%3)*.035,cos(angle)*.065)
  var middle=base.lerp(tip,.55)
  for item in [[base-side,Vector2(0,0)],[base+side,Vector2(1,0)],[middle+side*.65,Vector2(1,.55)], [base-side,Vector2(0,0)],[middle+side*.65,Vector2(1,.55)],[middle-side*.65,Vector2(0,.55)], [middle-side*.65,Vector2(0,.55)],[middle+side*.65,Vector2(1,.55)],[tip,Vector2(.5,1)]]:
   surface.set_uv(item[1])
   surface.add_vertex(item[0])
 surface.generate_normals()
 return surface.commit()

static func placements(street) -> Dictionary:
 var random=RandomNumberGenerator.new()
 random.seed=734219
 var noise=FastNoiseLite.new()
 noise.seed=29013
 noise.frequency=.16
 var low=MAP.ground(Vector2(20,20))
 var high=MAP.ground(street.game.world.world_size-Vector2(20,20))
 var chunks: Dictionary={}
 var count=0
 for z in range(int(floor(low.y/SPACING)),int(ceil(high.y/SPACING))):
  for x in range(int(floor(low.x/SPACING)),int(ceil(high.x/SPACING))):
   if count>=MAX_TUFTS: break
   var p=Vector2(x+.5+random.randf_range(-.42,.42),z+.5+random.randf_range(-.42,.42))*SPACING
   var density=smoothstep(-.45,.5,noise.get_noise_2dv(p))
   if random.randf()>.18+density*.62 or not allowed(street,p): continue
   var key=Vector2i(floori(p.x/CHUNK_SIZE),floori(p.y/CHUNK_SIZE))
   if not chunks.has(key): chunks[key]=[]
   var origin=Vector3(key.x*CHUNK_SIZE,0,key.y*CHUNK_SIZE)
   var scale=Vector3(random.randf_range(.7,1.35),random.randf_range(.65,1.4),random.randf_range(.7,1.35))
   var transform=Transform3D(Basis(Vector3.UP,random.randf()*TAU).scaled(scale),Vector3(p.x,street.height(p.x,p.y)+.006,p.y)-origin)
   var color=Color(.27,.34,.13).lerp(Color(.45,.46,.23),random.randf()*.75)
   chunks[key].append([transform,color])
   count+=1
 return chunks

static func build(street) -> ShaderMaterial:
 var material=ShaderMaterial.new()
 material.shader=preload("village_grass.gdshader")
 var mesh=tuft_mesh()
 mesh.surface_set_material(0,material)
 var chunks=placements(street)
 for key in chunks:
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_colors=true
  batch.mesh=mesh
  batch.instance_count=chunks[key].size()
  for i in range(batch.instance_count):
   batch.set_instance_transform(i,chunks[key][i][0])
   batch.set_instance_color(i,chunks[key][i][1])
  var node=MultiMeshInstance3D.new()
  node.name="Grass_%s_%s"%[key.x,key.y]
  node.multimesh=batch
  node.position=Vector3(key.x*CHUNK_SIZE,0,key.y*CHUNK_SIZE)
  # Orthographic camera sits 120m from its target. Distance LOD would hide
  # nearby grass; the independent 8m batch bounds provide frustum culling.
  node.visibility_range_end=0.0
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  street.world.add_child(node)
 return material
