extends "res://scripts/life/LifeService.gd"

const TYPES := {"house":{"name":"Normal ev","capacity":8,"cost":0},"village_house":{"name":"Köy evi","capacity":12,"cost":20},"mescit":{"name":"Mescit","capacity":16,"cost":30},"dergah":{"name":"Dergâh","capacity":20,"cost":40},"tekke":{"name":"Tekke","capacity":24,"cost":60}}

func expand() -> Dictionary:
	var region: String = state.data.region_id
	var key := "district_"+region
	if state.data.receipts.has(key): return result(false,"Bu köyün dış mahallesi zaten açık.")
	if game.coins < 30 or busy(): return result(false,"Mahalle açılması 30 altın ister.")
	game.coins -= 30
	state.data.receipts[key] = true
	var sites := [Vector2(340,600),Vector2(340,1450),Vector2(2200,950)]
	for index in range(sites.size()):
		var location: Vector2 = sites[index]
		state.data.properties[region+".district_"+str(index)] = {"name":"Dış mahalle parseli "+str(index+1),"region":region,"x":location.x,"y":location.y,"owners":[-1],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],"price":0,"fire_lit":false,"built":false,"extra":true}
	life.refresh_markers()
	return result(true,"Haritanın dış mahalle alanındaki üç parsel kullanıma açıldı.")

func convert(identifier: String, kind: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if not TYPES.has(kind) or property.is_empty() or -1 not in property.owners or not property.built or int(property.damage)>0 or property.region != state.data.region_id or busy(): return result(false,"Kendi sağlam binanı seç.")
	if property.get("building_kind","house") == kind: return result(false,"Bina zaten bu türde.")
	if game.coins < int(TYPES[kind].cost): return result(false,"Altın yetersiz.")
	game.coins -= int(TYPES[kind].cost)
	property.building_kind = kind
	property.capacity = int(TYPES[kind].capacity)
	property.name = TYPES[kind].name
	life.refresh_markers()
	return result(true,"Bina kullanım türü değiştirildi; kapasite güncellendi.")

func furnish(identifier: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.is_empty() or -1 not in property.owners or not property.built or property.furnished or game.coins<9: return result(false,"Boş kendi evin ve 9 altın gerekiyor.")
	game.coins -= 9
	property.layout = [{"type":0,"x":300.0,"y":260.0,"rotation":0},{"type":4,"x":920.0,"y":235.0,"rotation":0},{"type":5,"x":995.0,"y":490.0,"rotation":0}]
	property.furnished = true
	return result(true,"Yatak, ocak ve sandık yerleştirildi.")
