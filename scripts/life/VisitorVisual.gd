extends Node2D
# Visitors use the SAME generated 4-direction character atlas as permanent villagers.
# Visual changes never create or delete an NPC or modify a save slot.
const CHARACTER := preload("res://scripts/CharacterVisual.gd")
var life
var bodies: Dictionary = {}

func _process(delta: float) -> void:
	if life == null: return
	var present: Array = []
	for visitor_id in life.population.data().visitors:
		var visitor: Dictionary = life.population.data().visitors[visitor_id]
		if visitor.get("status","") != "visiting" or visitor.get("region","") != life.state.data.region_id: continue
		var at := Vector2(float(visitor.get("x",1250)),float(visitor.get("y",1460)))
		present.append(visitor_id)
		if not bodies.has(visitor_id):
			var body := StaticBody2D.new()
			body.collision_layer = 2
			body.collision_mask = 0
			var collider := CollisionShape2D.new()
			var capsule := CapsuleShape2D.new()
			capsule.radius = 10.0
			capsule.height = 23.0
			collider.shape = capsule
			collider.position.y = -10
			body.add_child(collider)
			add_child(body)
			bodies[visitor_id] = body
		var target := Vector2(1570,560)
		var route: PackedVector2Array = life.game.world.find_route(at,target)
		var movement := Vector2.ZERO
		if route.size()>1:
			var next_position: Vector2 = at.move_toward(route[1],55.0*delta)
			movement = next_position-at
			at = next_position
		if movement.length_squared()>0.0001:
			visitor.facing = CHARACTER.direction(movement,int(visitor.get("facing",0)))
		visitor.walking = movement.length_squared()>0.0001
		visitor.x = at.x
		visitor.y = at.y
		bodies[visitor_id].position = at
	for identifier in bodies.keys():
		if not present.has(identifier):
			bodies[identifier].collision_layer = 0
			bodies[identifier].queue_free()
			bodies.erase(identifier)
	queue_redraw()

func _draw() -> void:
	if life == null: return
	for visitor_id in life.population.data().visitors:
		var visitor: Dictionary = life.population.data().visitors[visitor_id]
		if visitor.get("status","") != "visiting" or visitor.get("region","") != life.state.data.region_id: continue
		var at := Vector2(float(visitor.get("x",1250)),float(visitor.get("y",1460)))
		var skin: int = int(str(visitor_id).trim_prefix("visitor_"))
		var profile: Dictionary = {"uid":str(visitor_id),"appearance_seed":str(visitor.get("appearance_seed",visitor_id)),"job":str(visitor.get("job","")),"gender":str(visitor.get("gender","female" if skin%2==1 else "male")),"age":28}
		var frame: int = int(Time.get_ticks_msec()/180)%4 if bool(visitor.get("walking",false)) else 0
		CHARACTER.paint(self,at,profile,skin,int(visitor.get("facing",0)),frame)
		var activity: String = "Gezgin tüccar" if str(visitor.get("purpose",""))=="tüccar" else ("Ev yaptırıyor" if not str(visitor.get("building_site","")).is_empty() else "Ev / iş arıyor")
		draw_string(ThemeDB.fallback_font,at+Vector2(-65,-70),str(visitor.get("name","Göçmen"))+" · "+str(visitor.get("job",""))+" · "+activity,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e0c796"))
