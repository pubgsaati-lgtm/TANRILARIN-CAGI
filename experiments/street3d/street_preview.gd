extends "res://village3d.gd"
## Isolated visual spike. No game state or save access.
var orbit := 35.0
var lanterns: Array[OmniLight3D] = []
func _ready() -> void:
 zoom_i=2
 target=Vector3(0,0,3)
 super._ready()
 if "--capture-street" in OS.get_cmdline_user_args(): call_deferred("capture_test")
func _setup_view() -> void:
 super._setup_view()
 svc.stretch_shrink=1
 svc.material=null
 svc.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 sub.msaa_3d=Viewport.MSAA_4X
func _plan_houses() -> void:
 houses=[{"c":Vector2(-12,-1),"tan":Vector2.RIGHT,"church":false}, {"c":Vector2(0,-1),"tan":Vector2.RIGHT,"church":false}, {"c":Vector2(13,-1),"tan":Vector2.RIGHT,"church":false}]
func _build_houses() -> void:
 for i in range(3):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var sw=SurfaceTool.new()
  sw.begin(Mesh.PRIMITIVE_TRIANGLES)
  var w=7.0 if i<2 else 8.0
  var d=5.0
  var h=3.0 if i<2 else 6.0
  var wall=[Color(.64,.56,.40),Color(.64,.62,.53),Color(.72,.66,.52)][i]
  var roof=[Color(.43,.34,.18),Color(.22,.25,.25),Color(.40,.22,.16)][i]
  _house(st,sw,w,d,h,wall,roof,i>0,true)
  # Raised stone foundation and entrance steps.
  box(st,Vector3(0,.18,0),Vector3(w+.18,.5,d+.18),Color(.39,.39,.35))
  for step in range(3):
   box(st,Vector3(-w*.2,.09+step*.07,d/2.+.75-step*.22),Vector3(1.4,.18+step*.14,.5),Color(.46,.44,.39))
  # Plank door, frame, and window mullions.
  for k in range(6):
   box(st,Vector3(-w*.2-.37+k*.15,1.,d/2.+.085),Vector3(.13,1.75,.035),Color(.27,.18,.10))
  for x in [-w*.2-.48,-w*.2+.48]:
   box(st,Vector3(x,1.,d/2.+.1),Vector3(.14,2.,.18),Color(.19,.12,.07))
  for floor_i in range(2 if i==2 else 1):
   var y=1.65+floor_i*2.8
   for x in [-2.5,2.2]:
    box(sw,Vector3(x,y,d/2.+.12),Vector3(.8,1.,.06),Color(.16,.22,.25))
    for dx in [-.47,0.,.47]:
     box(st,Vector3(x+dx,y,d/2.+.18),Vector3(.08,1.12,.08),Color(.24,.15,.09))
    for dy in [-.55,0.,.55]:
     box(st,Vector3(x,y+dy,d/2.+.18),Vector3(1.,.07,.08),Color(.24,.15,.09))
  if i==2:
   box(st,Vector3(0,3.1,3.15),Vector3(5.,.22,1.5),Color(.30,.21,.12))
   for x in [-2.35,2.35]:
    box(st,Vector3(x,1.55,3.65),Vector3(.18,3.1,.18),Color(.25,.16,.09))
   for k in range(13):
    box(st,Vector3(-2.4+k*.4,3.65,3.85),Vector3(.07,1.,.07),Color(.29,.19,.10))
   box(st,Vector3(0,4.18,3.85),Vector3(5.,.12,.12),Color(.29,.19,.10))
  var c: Vector2=houses[i].c
  for m in [mesh_node(st,base_mat),mesh_node(sw,win_mat)]:
   m.position=Vector3(c.x,height(c.x,c.y),c.y)
   world.add_child(m)
  var light=OmniLight3D.new()
  light.position=Vector3(c.x-1.4,2.4,c.y+3.1)
  light.light_color=Color(1.,.56,.22)
  light.omni_range=7.
  light.shadow_enabled=true
  world.add_child(light)
  lanterns.append(light)
func _update_sun() -> void:
 super._update_sun()
 sun.light_energy *= .72
 env.ambient_light_energy *= .7
 base_mat.set_shader_parameter("tint",Color(.72,.72,.72))
 for light in lanterns: light.light_energy=1.8 if hour<7. or hour>18. else 0.
 help.text="3D SOKAK / 3 EV | WASD: kamerayi kaydir | Tekerlek: yakinlas | Q/E: dondur | N: gece/gunduz | T: saat | R: islaklik | K: kar | Esc: cik"
func _update_cam(instant: bool=false) -> void:
 cam.size=ZOOMS[zoom_i] if instant else lerpf(cam.size,float(ZOOMS[zoom_i]),.18)
 var b=Basis.from_euler(Vector3(deg_to_rad(-30.),deg_to_rad(orbit),0))
 cam.transform=Transform3D(b,target+b.z*120.)
func _process(delta: float) -> void:
 if Input.is_key_pressed(KEY_Q): orbit-=delta*35.
 if Input.is_key_pressed(KEY_E): orbit+=delta*35.
 super._process(delta)
func _input(event: InputEvent) -> void:
 super._input(event)
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_ESCAPE: get_tree().quit()
  if event.physical_keycode==KEY_N:
   hour=23. if hour<18. and hour>6. else 14.
   _update_sun()
func capture_test() -> void:
 for h in [14.,23.]:
  hour=h
  _update_sun()
  for frame in range(40): await get_tree().process_frame
  await RenderingServer.frame_post_draw
  var path="user://street_"+("day" if h==14. else "night")+".png"
  var error=get_viewport().get_texture().get_image().save_png(path)
  assert(error==OK)
 assert(houses.size()==3)
 assert(lanterns.size()==3)
 assert(cam.projection==Camera3D.PROJECTION_ORTHOGONAL)
 assert(svc.stretch_shrink==1)
 print("STREET PREVIEW PASS: 3 houses, day/night, full-resolution orthographic view")
 get_tree().quit()
