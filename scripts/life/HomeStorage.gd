extends "res://scripts/life/LifeService.gd"

const MAX_QUANTITY := 9000000000000

func initialize() -> void:
	for identifier in state.data.properties:
		if not state.data.depots.has(identifier): state.data.depots[identifier] = {}

func accessible(identifier: String, actor: int = -1) -> bool:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.is_empty() or property.region != state.data.region_id or not property.built or int(property.damage)>0: return false
	if actor in property.owners or (actor==-1 and life.career.rewards.has_key(identifier)): return true
	if actor>=0 and str(life.regions.profile(property.region,actor).get("uid","")) in property.get("owner_uids",[]): return true
	if actor in property.residents and property.get("resident_storage",false): return true
	if actor < 0: return false
	var member: Dictionary = life.regions.profile(str(property.region),actor)
	return not member.is_empty() and not member.get("dead",false) and member.get("follower",false) and str(member.get("uid","")) in property.get("storage_members",[])

func authorize(identifier: String, actor: int, allowed: bool) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.is_empty() or -1 not in property.owners: return result(false,"Yalnız ev sahibi izin verebilir.")
	var member: Dictionary = life.regions.profile(str(property.region),actor)
	if member.is_empty() or member.get("dead",false) or not member.get("follower",false): return result(false,"Yaşayan bir mürit seç.")
	var uid: String = member.get("uid","")
	if uid.is_empty(): return result(false,"Kalıcı kişi kimliği yok.")
	if not property.has("storage_members"): property.storage_members = []
	if allowed and uid not in property.storage_members: property.storage_members.append(uid)
	if not allowed: property.storage_members.erase(uid)
	return result(true,"Depo izni güncellendi.")

func transfer(identifier: String, item: String, amount: Variant, deposit: bool) -> Dictionary:
	if item == "mana": return result(false,"Mana fiziksel eşya değildir.")
	if not catalog.integer(amount,1,MAX_QUANTITY) or not game.omens.catalog.resource_exists(item,game.omens.catalog.entries): return result(false,"Eşya veya miktar geçersiz.")
	if not game.inside_home or not life.visits.active_id.is_empty() or life.home_id != identifier or not accessible(identifier) or busy(): return result(false,"Yetkili olduğun evin deposunu kullan.")
	initialize()
	var depot: Dictionary = state.data.depots[identifier]
	var stored := int(depot.get(item,0))
	var bag: int = life.economy.count(item)
	var quantity := int(amount)
	if (bag if deposit else stored)<quantity: return result(false,"Yeterli eşya yok.")
	if deposit and quantity>MAX_QUANTITY-stored: return result(false,"Sayısal güvenlik sınırı.")
	if not deposit and quantity>1000000-bag: return result(false,"Çantaya bir seferde bu kadar sığmıyor; depodan daha az al.")
	depot[item] = stored+quantity*(1 if deposit else -1)
	game.omens.rules.set_amount(item,bag+quantity*(-1 if deposit else 1))
	return result(true,"Eşya aktarıldı.")

func consume(costs: Dictionary, identifier: String) -> Dictionary:
	if not game.inside_home or not life.visits.active_id.is_empty() or life.home_id != identifier or not accessible(identifier) or busy(): return result(false,"Üretim için erişilebilir ev deposu gerekiyor.")
	initialize()
	var depot: Dictionary = state.data.depots[identifier]
	for item in costs:
		if not catalog.integer(costs[item],1,MAX_QUANTITY) or not game.omens.catalog.resource_exists(item,game.omens.catalog.entries): return result(false,"Üretim maliyeti geçersiz.")
		if life.economy.count(item)+int(depot.get(item,0))<int(costs[item]): return result(false,"Çanta ve ev deposunda malzeme yetersiz.")
	for item in costs:
		var bag: int = life.economy.count(item)
		var from_bag := mini(bag,int(costs[item]))
		game.omens.rules.set_amount(item,bag-from_bag)
		depot[item] = int(depot.get(item,0))-(int(costs[item])-from_bag)
	return result(true,"Malzemeler çanta ve ev deposundan ayrıldı.")

func items(identifier: String, food_only: bool = false) -> Array:
	var listing: Array = []
	for item in state.data.depots.get(identifier,{}):
		if food_only and not catalog.entries.get(item,{}).has("nutrition"): continue
		if int(state.data.depots[identifier][item])>0: listing.append(item)
	listing.sort()
	return listing

func recover(identifier: String, item: String, amount: Variant) -> Dictionary:
	if not catalog.integer(amount,1,MAX_QUANTITY) or item=="mana" or not game.omens.catalog.resource_exists(item,game.omens.catalog.entries): return result(false,"Eşya veya miktar geçersiz.")
	var property: Dictionary = state.data.properties.get(identifier,{})
	if not life.properties.at_property(identifier) or -1 not in property.get("owners",[]) or int(property.get("damage",0))<=0 or property.has("burn_until"): return result(false,"Yangın sönünce kendi hasarlı evinin kapısına yaklaş.")
	var depot: Dictionary = state.data.depots.get(identifier,{})
	var quantity := int(amount)
	var carried: int = life.economy.count(item)
	if int(depot.get(item,0))<quantity or quantity>1000000-carried: return result(false,"Depoda yeterli malzeme veya çantada yer yok.")
	depot[item] -= quantity
	game.omens.rules.set_amount(item,carried+quantity)
	return result(true,"Depodaki malzemeler enkazdan kurtarıldı.")

func gift(identifier: int, item: String) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or int(person.data.get("trust",0))<int(life.tuning.config.storage.gift_trust): return result(false,"Yakındaki kişi hediye sunmuyor.")
	var stock: Dictionary = person.data.get("personal_stock",{})
	if not catalog.entries.has(item) or catalog.entries[item].kind!="item" or int(stock.get(item,0))<=int(life.tuning.config.storage.gift_keep): return result(false,"Kendine ayırdığından fazla erzakı yok.")
	if int(person.data.get("gift_day",-1))>=game.day or life.economy.count(item)>=1000000: return result(false,"Bugünkü hediye alındı veya çanta dolu.")
	stock[item] = int(stock[item])-1
	person.data.gift_day = game.day
	game.omens.rules.set_amount(item,life.economy.count(item)+1)
	life.community.remember(person.data,"gift:"+str(game.day),"Kendi erzakımdan hediye verdim.",0)
	return result(true,person.data.name+" sana bir "+str(catalog.entries[item].name)+" verdi.")
