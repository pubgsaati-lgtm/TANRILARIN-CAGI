extends SceneTree
func _initialize() -> void:
 var service=load("res://scripts/life/Gatherings.gd").new()
 var grid=AStarGrid2D.new()
 grid.region=Rect2i(0,0,30,30)
 grid.cell_size=Vector2(32,32)
 grid.update()
 grid.set_point_solid(Vector2i(10,10),true)
 service.game={"world":{"nav_grid":grid}}
 var door=Vector2(336,336)
 var approach=service.worship_entry_approach(door)
 assert(not grid.is_point_solid(Vector2i(approach/32)),"solid E marker must resolve to a walkable nearby threshold")
 assert(approach.distance_to(door)<=48)
 assert(service.worship_entry_reached(approach,door))
 assert(not service.worship_entry_reached(door+Vector2(0,100),door))
 print("WorshipBlockedDoorTest PASS")
 quit()
