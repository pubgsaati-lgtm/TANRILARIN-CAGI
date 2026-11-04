extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game = load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.inside_home = true
 var home = game.v07_home
 var plans = load("res://scripts/life/FloorplanRooms.gd")
 var property: Dictionary = game.life.state.data.properties[game.life.home_id]
 property.erase("floorplan")
 property.owners = [-1]
 plans.install(property,"anatolian_2")
 home.configure(property.layout,false)
 assert(home.furniture.is_empty(),"new shell must be empty")
 assert(plans.floor_data(home).presentation.baked_shell)
 var item: Dictionary = plans.catalog().anatolian_1.floors[0].items[0].duplicate(true)
 item = game.life.interiors.furniture_defaults(item)
 game.life.interiors.rooms[game.life.home_id] = [item]
 home.configure(property.layout,false)
 assert(home.furniture.size()==1,"toolkit furnishing applies to shell")
 assert(property.floor_layouts["0"].size()==1,"toolkit furnishing saved to floor")
 home.configure(property.layout,false)
 assert(home.furniture.size()==1,"reenter preserves furnishing")
 property.erase("shell_revision")
 assert(plans.floor_data(home)==plans.catalog().anatolian_2_legacy.floors[0],"old saves retain old walls")
 var plate = load("res://scripts/visual/InteriorBackplate.gd").new()
 plate.configure_windows([[200,100,50,60],[500,100,50,60]],1.0,0.0)
 assert(plate.material.get_shader_parameter("daylight")==1.0)
 plate.configure_windows([[200,100,50,60],[500,100,50,60]],0.0,0.0)
 assert(plate.material.get_shader_parameter("daylight")==0.0)
 plate.configure_windows([],1.0,0.0)
 assert(plate.material==null,"non-window rooms clear shader")
 plate.free()
 game.free()
 print("PASS ImageHouseRuntimeTest")
 quit()
