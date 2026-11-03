extends "res://scripts/life/LifeService.gd"
const CROPS={"food.tomato":"Domates","core.herb":"Şifalı ot"}
func data() -> Dictionary: return life.continuity.data().gardens
func entrance(id: String) -> Vector2:
	for door in game.world.get_meta("toolkit_doors",[]):
		if str(door.id)==id: return door.position
	if id=="karakuyu.founder_home": return game.home_pos+Vector2(0,30)
	return point(state.data.properties.get(id,{}))
func position_for(id: String) -> Vector2:
	return entrance(id)+Vector2(40,35)
func access(id: String) -> bool:
	var property: Dictionary=state.data.properties.get(id,{})
	return not game.inside_home and not busy() and property.get("built",false) and -1 in property.get("owners",[]) and not property.has("secret_parent") and property.get("region")==state.data.region_id and game.player.position.distance_to(position_for(id))<=90 and preload("res://scripts/life/InteractionResolver.gd").clear_path(game,position_for(id))
func plant(id: String, crop: String) -> Dictionary:
	if not access(id): return result(false,"Bahçe için kendi evinin kapısına yaklaş.")
	if not CROPS.has(crop) or data().has(id) or data().size()>=256: return result(false,"Bahçe dolu veya ürün uygun değil.")
	if game._season()=="Kış": return result(false,"Donmuş toprağa şimdi ekim yapamazsın.")
	if life.economy.count(crop)<1: return result(false,"Tohum/çelik ayırmak için bir adet ürün gerekir.")
	game.omens.rules.set_amount(crop,life.economy.count(crop)-1)
	data()[id]={"crop":crop,"progress":0.0,"last":state.now(),"water_until":state.now(),"rate":1.0 if game._season() in ["İlkbahar","Yaz"] else 0.5}
	game._advance_time(15)
	return result(true,"Ektin. Bir suyla bir gün sulanır; iki günlük büyüme gerekir.")
func water(id: String) -> Dictionary:
	if not access(id) or not data().has(id): return result(false,"Ekili bahçene yaklaş.")
	advance(state.now())
	var plot: Dictionary=data()[id]
	if float(plot.water_until)>state.now()+60: return result(false,"Toprak henüz nemli.")
	if life.economy.count("food.water")<1: return result(false,"Bir su gerekiyor.")
	game.omens.rules.set_amount("food.water",life.economy.count("food.water")-1)
	plot.water_until=state.now()+1440
	plot.rate=0.0 if game._season()=="Kış" else (0.5 if game._season()=="Sonbahar" else 1.0)
	game._advance_time(5)
	return result(true,"Sulandı. Kışın büyüme durur; sonbaharda yavaşlar.")
func advance(to: float) -> void:
	for plot in data().values():
		if to<=float(plot.last): continue
		plot.progress=minf(2880,float(plot.progress)+maxf(0,minf(to,float(plot.water_until))-float(plot.last))*float(plot.rate))
		plot.last=to
func harvest(id: String) -> Dictionary:
	if not access(id) or not data().has(id): return result(false,"Bahçene yaklaş.")
	advance(state.now())
	var plot: Dictionary=data()[id]
	if float(plot.progress)<2880: return result(false,"Henüz olgunlaşmadı; sulayıp büyümesini bekle.")
	var crop: String=plot.crop
	data().erase(id)
	game.omens.rules.set_amount(crop,life.economy.count(crop)+3)
	return result(true,"Üç adet ürün topladın. Yeniden ekim için birini ayırabilirsin.")
func show_plot(id: String) -> void:
	life.panel.hide()
	life.scrim.hide()
	life.quick.clear("Ev bahçesi")
	if data().has(id):
		advance(state.now())
		var plot: Dictionary=data()[id]
		life.quick.feedback.text="%s · Büyüme %d%% · %s" % [CROPS[plot.crop],int(float(plot.progress)/28.8),"Nemli" if plot.water_until>state.now() else "Su gerekiyor"]
		life.quick.button("Sula · 1 su",func(): life.quick.feedback.text=water(id).reason)
		life.quick.button("Hasat et",func(): life.quick.feedback.text=harvest(id).reason)
	else:
		life.quick.feedback.text="Kapının yanındaki küçük bahçe. Bir ürün ayırıp ek, su ver ve büyümesini bekle."
		for crop in CROPS:
			life.quick.button(CROPS[crop]+" ek · 1 ürün",func(): life.quick.feedback.text=plant(id,crop).reason)
	life.quick.button("Kapat",life.quick.hide)
