extends SceneTree
class Home extends Node:
	var furniture: Array=[]
	var life=null
	var current_floor=0
	var material_lighting=null
	func queue_redraw(): pass
	func _set_status(_s): pass
func _initialize():
	var service=preload("res://scripts/life/AreaLightSwitch.gd")
	var lamps=preload("res://scripts/life/InteriorLamps.gd")
	var home=Home.new()
	var property={"lamp_states":{},"area_switch_states":{}}
	home.life={"home_id":"test","state":{"data":{"properties":{"test":property}}}}
	var source={"id":"switch","behavior":"light_switch","switch_area":{"x":100,"y":100,"width":200,"height":200}}
	var lamp={"id":"light","x":150,"y":150,"switchable":true,"effect":{"kind":"light","enabled":true}}
	var candle=lamp.duplicate(true);candle.id="candle";candle.effect.kind="candle"
	var outside=lamp.duplicate(true);outside.id="outside";outside.x=400
	var manual=lamp.duplicate(true);manual.id="manual";manual.switchable=false
	home.furniture=[source,lamp,candle,outside,manual]
	assert(service.targets(home.furniture,source).size()==1)
	service.toggle(home,source)
	assert(lamp.lamp_on==false and not candle.has("lamp_on") and not outside.has("lamp_on"))
	assert(property.lamp_states["0:light"]==false)
	home.current_floor=1;lamp.erase("lamp_on");lamps.prepare(home)
	assert(not lamp.has("lamp_on"))
	home.current_floor=0;lamps.prepare(home);assert(lamp.lamp_on==false)
	var new_lamp=lamp.duplicate(true);new_lamp.id="new";new_lamp.erase("lamp_on");home.furniture.append(new_lamp)
	lamps.prepare(home);assert(new_lamp.lamp_on==false)
	service.toggle(home,source);assert(lamp.lamp_on and new_lamp.lamp_on)
	var bad=source.duplicate(true);bad.switch_area.width=-1;assert(not service.valid(bad))
	home.free()
	print("AreaLightSwitchTest PASS: area, manual flames, floor isolation, restore and new lights")
	quit()
