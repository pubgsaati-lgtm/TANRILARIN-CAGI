extends "res://scripts/life/LifeService.gd"

func expanded(region: String) -> bool:
	return state.data.receipts.get("district_"+region,false)

func unlock() -> Dictionary:
	var region: String = state.data.region_id
	if expanded(region): return result(false,"Dış mahalle zaten açık.")
	if game.coins < 30 or busy(): return result(false,"Yol ve parseller için 30 altın gerekiyor.")
	game.coins -= 30
	state.data.receipts["district_"+region] = true
	for index in range(6):
		var identifier := region+".district_"+str(index)
		var location := Vector2(2700+(index%3)*230,700+(index/3)*550)
		state.data.properties[identifier] = {"name":"Dış mahalle "+str(index+1),"region":region,"x":location.x,"y":location.y,"owners":[-1] if index<3 else [],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],"price":15 if index>=3 else 0,"fire_lit":false,"built":false,"extra":true}
	life.refresh_markers()
	return result(true,"Doğu yolu açıldı: gerçek yeni arazi, konut ve ticaret parselleri.")

func apply() -> void:
	var size := Vector2(3328,1664) if expanded(state.data.region_id) else Vector2(2496,1664)
	for record in life.powers.data().deaths.values():
		if record.region==state.data.region_id:
			var grave: Vector2 = life.burials.position_for(record)
			size.x = maxf(size.x,ceilf((grave.x+160)/32)*32)
			size.y = maxf(size.y,ceilf((grave.y+160)/32)*32)
	if expanded(state.data.region_id):
		var has_outer_plot := false
		for property in state.data.properties.values():
			if property.region == state.data.region_id and float(property.x)>2496: has_outer_plot = true
		if not has_outer_plot:
			for index in range(3):
				state.data.properties[str(state.data.region_id)+".outskirts_"+str(index)] = {"name":"Yeni dış mahalle arsası","region":state.data.region_id,"x":2700.0+index*230,"y":1250.0,"owners":[],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],"price":15,"fire_lit":false,"built":false,"extra":true}
	game.world.world_size = size
	game.player.world_size = size
	for child in game.player.get_children():
		if child is Camera2D:
			child.limit_right = int(size.x)
			child.limit_bottom = int(size.y)
	game.world.queue_redraw()

func commercial(region: String) -> Array:
	var plots: Array = life.settlement.config.get("plots",[]).duplicate(true)
	if expanded(region): plots.append_array([[2640,420],[2870,420],[3100,420],[2640,1450],[2870,1450],[3100,1450]])
	return plots
