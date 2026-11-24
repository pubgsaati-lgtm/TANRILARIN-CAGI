extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var headless=DisplayServer.get_name()=="headless"
 var realistic="--realistic" in OS.get_cmdline_user_args()
 var script=load("res://experiments/street3d/"+("realistic_street.gd" if realistic else "playable_street.gd"))
 if script==null:
  push_error("Playable street is missing")
  quit(1)
  return
 var street=script.new()
 root.add_child(street)
 await process_frame
 var start=street.actor.position
 street.move_player(Vector2.RIGHT,0.2)
 assert(street.actor.position.distance_to(start)>0.5)
 var straight=street.actor.position.distance_to(start)
 street.actor.position=start
 street.move_player(Vector2(1,1),0.2)
 assert(abs(street.actor.position.distance_to(start)-straight)<0.1)
 var center: Vector2=street.houses[1].c
 assert(not street.can_walk(Vector3(center.x,0,center.y)))
 assert(street.can_walk(Vector3(0,0,7)))
 assert(street.nearest_door()==-1)
 for i in range(street.houses.size()):
  street.actor.position=street.door_position(i)
  assert(street.nearest_door()==i)
  street.enter_house(i)
  await process_frame
  assert(street.indoors and street.game.v07_home.visible)
  assert(street.game.life.home_id==street.room_ids[i])
  if i==0 and not headless:
   for n in range(10): await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://.test-runs/street-interior.png")
  var key=InputEventKey.new()
  key.physical_keycode=KEY_ESCAPE
  key.keycode=KEY_ESCAPE
  key.pressed=true
  street.game.v07_home._input(key)
  await process_frame
  assert(not street.indoors)
  assert(street.actor.position.distance_to(street.door_position(i))<0.01)
 if headless:
  street.mouse_route.clear()
  street.actor.position=Vector3(-2,street.height(-2,7)+.05,7)
  street.set_mouse_destination(Vector2(0,-10))
  assert(street.mouse_route.size()>5)
  for frame in range(600):
   street.advance_mouse_route(.025)
  assert(Vector2(street.actor.position.x,street.actor.position.z).distance_to(Vector2(0,-10))<.5)
  for zoom in [-10,0,1,5,100]:
   street.zoom_i=zoom
   street._update_cam(true)
   assert(street.cam.size>=18 and street.cam.size<=22)
  var before=street.actor.position
  var key_down=InputEventKey.new()
  key_down.keycode=KEY_D
  key_down.physical_keycode=KEY_D
  key_down.pressed=true
  Input.parse_input_event(key_down)
  await process_frame
  assert(street.actor.position.distance_to(before)<.01)
  key_down.pressed=false
  Input.parse_input_event(key_down)
  var weather=street.weather_controller
  for mode in range(6):
   weather.set_weather(mode)
   for frame in range(100): weather._process(.05)
   assert(absf(weather.intensity-float(weather.PRESETS[mode].rain))<.01)
  weather.trigger_lightning()
  weather._process(.02)
  assert(weather.flash.light_energy>0)
  assert(weather.thunder_wait>0)
  street.indoors=true
  weather._process(.02)
  assert(not weather.rain.visible and not weather.rain.emitting)
  street.indoors=false
  weather.set_weather(0)
  for frame in range(100): weather._process(.05)
  assert(not weather.rain.emitting and weather.flash.light_energy==0)
  print("WEATHER PASS: six presets, delayed thunder, lightning, indoor rain exclusion, clear reset")
  print("MOUSE PASS: routes around houses; WASD disabled; zoom stays 18..22")
 else:
  street.actor.position=Vector3(-2,street.height(-2,7)+0.05,7)
  street.target=street.actor.position
  street._update_cam(true)
  street.hour=14
  street._update_sun()
  for n in range(20): await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://.test-runs/street-walking.png")
  if realistic:
   assert(street.building_catalog.size()==16)
   assert(street.imported_models==20)
   street.hour=23
   street._update_sun()
   for n in range(30): await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://.test-runs/street-realistic-night.png")
   street.hour=14
   street._update_sun()
   street.zoom_i=3
   street._update_cam(true)
   for n in range(15): await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://.test-runs/street-realistic-wide.png")
 print("STREET WALK PASS: normalized movement, collision, ",street.houses.size()," interior round trips")
 quit()
