extends SceneTree
class Room extends Node2D:
	var furniture: Array[Dictionary] = []
	var fire_lit := true
	var effect_time := 0.0
	var life = {"game":{"minute":720}}
	func interior_walls() -> Array: return []
	func building_kind() -> String: return "home"
	func _item_rect(item: Dictionary) -> Rect2: return Rect2(Vector2(item.x,item.y),Vector2(40,40))
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var room := Room.new()
	root.add_child(room)
	var lighting = load("res://scripts/visual/InteriorLighting.gd").new()
	room.add_child(lighting)
	lighting.setup(room)
	lighting.set_process(false)
	for i in 20:
		room.furniture.append({"x":300+i*30,"y":300,"solid":false,"angle":90,"flip_x":false,"effect":{"kind":"candle","enabled":true,"x":10,"y":0,"scale":1.0}})
	room.furniture.append({"type":4,"x":900,"y":230,"solid":false})
	var surface := Node2D.new()
	surface.name = "ImportedSurface_test"
	room.add_child(surface)
	var label := Label.new()
	room.add_child(label)
	lighting._process(0.3)
	assert(lighting.active_light_count()==19,"GPU light budget includes hearth and candles")
	assert(lighting.effects.size()==16)
	assert(lighting.effects[0].position.distance_to(Vector2(300,310))<0.01,"Effect follows rotated furniture")
	var noon: float = lighting.windows[0].energy
	room.life.game.minute = 0
	lighting._process(0.3)
	assert(lighting.windows[0].energy<noon*0.25,"Window light follows time")
	assert(surface.light_mask==2 and lighting.night_darkness>=0.70 and lighting.night_darkness<=0.82)
	assert(label.self_modulate==Color.WHITE and room.modulate==Color.WHITE,"HUD brightness is not inherited from room artwork")
	room.fire_lit = false
	lighting._process(0.01)
	assert(not lighting.fire.enabled and lighting.effects[0].enabled,"Hearth switch does not extinguish candles")
	room.hide()
	lighting._process(0.016)
	assert(lighting.active_light_count()==0,"Hidden interiors disable lights")
	room.show()
	room.furniture.clear()
	lighting._process(0.3)
	assert(lighting.active_light_count()==2,"Removed effects do not accumulate")
	lighting.setup(room)
	assert(lighting.get_child_count()==21,"Repeated setup is bounded: 19 lights, occluder parent and night veil")
	print("INTERIOR_LIGHT_CYCLE_PASS: time, transforms, cap19, hidden disable, removal and repeated setup")
	quit()
