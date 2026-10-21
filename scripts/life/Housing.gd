extends "res://scripts/life/LifeService.gd"

const TYPES := {"house":{"name":"Normal ev","capacity":8,"cost":0},"village_house":{"name":"Köy evi","capacity":12,"cost":20},"mescit":{"name":"Mescit","capacity":16,"cost":30},"han":{"name":"Han","capacity":20,"cost":40},"dergah":{"name":"Dergâh","capacity":20,"cost":40},"tekke":{"name":"Tekke","capacity":24,"cost":60}}

func expand() -> Dictionary:
	return life.districts.unlock()

func basic_layout() -> Array:
	return [{"type":0,"x":300.0,"y":260.0,"rotation":0},{"type":4,"x":920.0,"y":235.0,"rotation":0},{"type":5,"x":995.0,"y":490.0,"rotation":0},{"type":8,"x":1040.0,"y":270.0,"rotation":0}]

func convert(identifier: String, kind: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if kind=="han": return result(false,"Hanı halka açık işletme olarak Toolkit Harita Studio’dan ekle.")
	if not TYPES.has(kind) or property.is_empty() or -1 not in property.owners or not property.built or int(property.damage)>0 or property.region != state.data.region_id or busy(): return result(false,"Kendi sağlam binanı seç.")
	if property.get("building_kind","house") == kind: return result(false,"Bina zaten bu türde.")
	if game.coins < int(TYPES[kind].cost): return result(false,"Altın yetersiz.")
	for wall in preload("res://scripts/life/BuildingInteriors.gd").walls(kind):
		for item in property.layout:
			if int(item.get("type",0))!=7 and game.v07_home._item_rect(item).intersects(wall): return result(false,"Yeni duvarın yerinde eşya var; önce F ile eşyaları taşı.")
	game.coins -= int(TYPES[kind].cost)
	property.building_kind = kind
	property.capacity = int(TYPES[kind].capacity)
	property.name = TYPES[kind].name
	if game.inside_home and life.home_id == identifier: game.v07_home.configure(game.v07_home.snapshot(),false)
	life.refresh_markers()
	return result(true,"Bina kullanım türü değiştirildi; kapasite güncellendi.")

func furnish(identifier: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if not property.is_empty() and -1 in property.owners and property.built and not property.furnished and not property.get("packed_furniture",[]).is_empty():
		property.layout = property.packed_furniture.duplicate(true)
		property.erase("packed_furniture")
		property.furnished = true
		if game.inside_home and life.home_id==identifier:
			game.home_items = property.layout.duplicate(true)
			game.home_layout_started = true
			game.v07_home.configure(game.home_items,false)
		return result(true,"Paketli eski mobilyalar yeniden yerleştirildi.")
	if property.is_empty() or -1 not in property.owners or not property.built or property.furnished or (game.coins<9 and life.economy.count("goods.furniture")<1): return result(false,"Boş kendi evin ve mobilya takımı veya 9 altın gerekiyor.")
	if life.economy.count("goods.furniture")>0: game.omens.rules.set_amount("goods.furniture",life.economy.count("goods.furniture")-1)
	else: game.coins -= 9
	property.layout = basic_layout()
	property.furnished = true
	property.pantry_migrated = true
	if game.inside_home and life.home_id==identifier:
		game.home_items = property.layout.duplicate(true)
		game.home_layout_started = true
		game.v07_home.configure(game.home_items,false)
	return result(true,"Yatak, ocak ve sandık yerleştirildi.")
