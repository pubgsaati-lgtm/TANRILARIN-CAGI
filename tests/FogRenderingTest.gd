extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var background=ColorRect.new()
 background.color=Color.BLACK
 background.size=Vector2(1280,720)
 root.add_child(background)
 var fog=load("res://scripts/WeatherFX.gd").new()
 root.add_child(fog)
 fog.set_process(false)
 fog.set_climate({"fog":1.0,"clouds":0.0},8.0)
 for offset in [Vector2.ZERO,Vector2(1.4,2.8),Vector2(9.2,-3.1)]:
  fog.fog_material.set_shader_parameter("drift",offset)
  await process_frame
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image()
  for y in range(1,img.get_height(),3):
   for x in range(1,img.get_width(),3):
    var c=img.get_pixel(x,y)
    var jump=maxf(absf(c.r-img.get_pixel(x-1,y).r),absf(c.r-img.get_pixel(x,y-1).r))
    if jump>0.025:
     push_error("Fog discontinuity at "+str(Vector2(x,y))+": "+str(jump))
     quit(1)
     return
 print("FogRenderingTest PASS: no hard horizontal/vertical seams at three drift offsets")
 quit(0)
