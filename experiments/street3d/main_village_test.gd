extends SceneTree
var failures: Array[String]=[]
func check(ok: bool, message: String):
 if not ok: failures.append(message); push_error(message)
func _initialize(): call_deferred("run")
func run():
 if not FileAccess.file_exists("res://experiments/street3d/main_village.gd"):
  push_error("Main village adapter missing: still running the isolated street")
  quit(1)
  return
 var script=load("res://experiments/street3d/main_village.gd")
 if script==null: quit(1); return
 var village=script.new()
 root.add_child(village)
 await process_frame
 village.set_process(false)
 village.game.set_process(false)
 check(absf(village.actor.pixel_size*88-village.ADULT_HEIGHT)<.02,"Player scale does not match house doors")
 for view in village.npc_views:
  var body_pixels=52 if str(view.animation.actor).is_empty() else 89
  check(absf(view.sprite.pixel_size*body_pixels-village.ADULT_HEIGHT)<.12,"NPC atlas resolution changed body height")
 check(village.map_buildings.filter(func(e): return not e.get("portal",false)).all(func(e): return e.width>=5.0),"Buildings still use miniature width")
 check(village.game.villagers.size()==10,"Expected the ten real villagers")
 check(village.npc_views.size()==10,"Expected ten projected NPCs")
 check(village.room_ids.has("karakuyu.founder_home"),"Founder interior identity missing")
 var founder=village.room_ids.find("karakuyu.founder_home")
 var expected=village.game.home_pos+Vector2(0,30)
 check(village.to_map(village.door_position(founder)).distance_to(expected)<.1,"Authored founder door changed")
 for i in range(10):
  check(village.room_ids.has("karakuyu.home_"+str(i)),"Original household missing "+str(i))
 var start=village.door_position(founder)
 for i in range(village.houses.size()):
  var door=village.door_position(i)
  check(village.can_walk(door),"Blocked door "+village.room_ids[i])
  check(not village.map_route(village.to_map(start),village.to_map(door)).is_empty(),"Unreachable door "+village.room_ids[i])
 # Real NPCs must make progress without penetrating any building footprint.
 var moved=0
 for view in village.npc_views:
  var npc=view.npc
  npc.set_process(false)
  npc.simulation_paused=false
  var initial: Vector2=npc.position
  npc.go_to(initial+Vector2(90,90),"routine")
  for step in range(80):
   npc._process(.025)
   check(village.can_walk(village.to_world(npc.position)),"NPC crossed a building")
  if npc.position.distance_to(initial)>10: moved+=1
 check(moved>=8,"NPC movement stalled: "+str(moved))
 var represented=[]
 for entry in village.map_buildings:
  if not str(entry.visit).is_empty(): represented.append(entry.visit)
 for id in village.game.life.visits.doors:
  var door=village.game.life.visits.doors[id]
  if door.get("region",village.region)!=village.region: continue
  check(id in represented,"Lost service door: "+str(id))
 for i in range(village.map_buildings.size()):
  var entry=village.map_buildings[i]
  if str(entry.visit).is_empty(): continue
  var access=village.game.life.visits.door_point(village.game.life.visits.doors[entry.visit])
  check(village.to_map(village.door_position(i)).distance_to(access)<=90,"Service outside access radius: "+str(entry.visit))
 var walk_start=village.actor.position
 village.move_player(Vector2.RIGHT,.2)
 var travelled=village.actor.position.distance_to(walk_start)
 check(travelled>.15 and travelled<.32,"3D player still moves at running speed: "+str(travelled))
 village.actor.position=walk_start
 check(village.terrain_material.shader.resource_path.ends_with("village_ground.gdshader"),"Main village still uses hard terrain transitions")
 var large=village.room_ids.find("karakuyu.home_5")
 check(large>=0 and float(village.building_catalog[large].width)>=9.0,"Long manor is still squeezed to cottage size")
 check(village.world.has_node("TexturedVillageTrees"),"Textured tree model was not installed")
 check(village.tree_points.size()>0,"No village trees placed")
 check(village.grass_material!=null,"Grass material missing from main village")
 var grass=village.world.get_children().filter(func(n):return str(n.name).begins_with("Grass_"))
 check(not grass.is_empty(),"No real 3D grass in main village")
 check(grass.all(func(n):return n.visibility_range_end==0 or n.visibility_range_end>120),"Orthographic camera hides grass")

 var widths={}
 for i in range(village.map_buildings.size()):
  if village.map_buildings[i].get("portal",false): continue
  var requested=float(village.map_buildings[i].width)
  widths[requested]=true
  check(absf(float(village.building_catalog[i].width)-requested)<.02,"Model squeezed by a shared depth cap")
 check(widths.size()>=5,"Buildings still have one shared width")
 check(village.has_method("track_player_camera"),"Camera still permanently follows the player")
 if village.has_method("track_player_camera"):
  var camera_start=village.target
  var actor_start=village.actor.position
  village.actor.position+=Vector3(3,0,0)
  village.track_player_camera(.1)
  check(village.target==camera_start,"Free camera follows without Space")
  var space=InputEventKey.new()
  space.physical_keycode=KEY_SPACE
  space.pressed=true
  village._input(space)
  check(village.target==village.actor.position,"Space did not center the camera")
  village.actor.position+=Vector3(1,0,0)
  village.track_player_camera(.1)
  check(village.target==village.actor.position,"Held Space did not track")
  space.pressed=false
  village._input(space)
  var released=village.target
  village.actor.position+=Vector3(1,0,0)
  village.track_player_camera(.1)
  check(village.target==released,"Released Space remains locked")
  village.actor.position=actor_start
  village.target=camera_start
 var original_path=village.game.active_save_path
 village.actor.position=start
 village.game.player.position=expected
 village.enter_house(founder)
 await process_frame
 check(village.game.inside_home and village.indoors,"Founder entry failed")
 check(village.game.life.home_id=="karakuyu.founder_home","Wrong interior")
 village.game._v07_home_action("exit",{})
 village.sync_interior()
 check(not village.indoors,"Interior exit failed")
 check(village.actor.position.distance_to(start)<.2,"Exit moved player to another door")
 check(village.game.active_save_path==original_path,"Save identity changed")
 village.game.climate.rain=.3
 village.game.climate.snowfall=.2
 village.update_climate()
 check(is_equal_approx(village.game.climate.rain,.3) and is_equal_approx(village.game.climate.snowfall,.2),"Natural weather was overwritten")
 village.game.active_save_path="user://missing_3d_regression_save.json"
 village.game.coins=777
 village.game._load_game()
 await process_frame
 check(is_instance_valid(village) and village.game.coins==777,"Failed load lost session")
 village.game.active_save_path=original_path
 village.weather_controller.set_weather(5)
 village.weather_controller._process(3)
 village.update_climate()
 check(village.game.climate.rain>.9,"Weather not connected to simulation")
 village.game.minute=21*60
 village.game._update_routines()
 check(village.game.villagers.any(func(n): return n.move_mode in ["home","inside"] or n.data.get("inside",false)),"NPCs ignore night/storm")
 print("MAIN VILLAGE CHECKS: ",village.map_buildings.filter(func(e): return not e.get("portal",false)).size()," buildings / ",village.npc_views.size()," original NPCs / failures=",failures)
 # A region change replaces the 2D world. Projection must safely rebind.
 village.game.life.regions.load_region("sile")
 var replacement=load("res://experiments/street3d/main_village.gd").new()
 replacement.game=village.game
 village.game.bridge=null
 village.game.reparent(replacement)
 village.game=null
 root.add_child(replacement)
 village.queue_free()
 await process_frame
 check(replacement.region=="sile" and replacement.npc_views.size()==replacement.game.villagers.size(),"Region presentation did not rebind")
 check(replacement.npc_views.all(func(v): return is_instance_valid(v.npc)),"Stale NPC references after travel")
 print("REGION REBIND PASS: ",replacement.region," / ",replacement.npc_views.size()," residents")
 replacement.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
