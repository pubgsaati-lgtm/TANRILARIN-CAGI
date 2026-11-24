extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var script=load("res://experiments/street3d/playable_street.gd")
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
 assert(not street.can_walk(Vector3(0,0,-1)))
 assert(street.can_walk(Vector3(0,0,7)))
 assert(street.nearest_door()==-1)
 for i in range(3):
  street.actor.position=street.door_position(i)
  assert(street.nearest_door()==i)
  street.enter_house(i)
  await process_frame
  assert(street.indoors and street.game.v07_home.visible)
  assert(street.game.life.home_id==street.room_ids[i])
  if i==0:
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
 street.actor.position=Vector3(-2,street.height(-2,7)+0.05,7)
 street.target=street.actor.position
 street._update_cam(true)
 street.hour=14
 street._update_sun()
 for n in range(20): await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://.test-runs/street-walking.png")
 print("STREET WALK PASS: normalized movement, house collision, all three interior round trips")
 quit()
