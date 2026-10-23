extends "res://scripts/life/LifeService.gd"

func count(item_id: String) -> int:
	return game.omens.rules.amount(item_id)

func restock(day: int) -> void:
	for identifier in catalog.entries:
		var entry: Dictionary = catalog.entries[identifier]
		if entry.kind != "shop": continue
		if entry.get("managed",false): continue
		var shop: Dictionary = state.data.shops.get(identifier,{"day":-1,"stock":{}})
		if int(shop.day) >= day: continue
		shop.day = day
		shop.stock = {}
		for item in entry.goods: shop.stock[item] = int(entry.goods[item].stock)
		state.data.shops[identifier] = shop

func trade(shop_id: String, item_id: String, amount: Variant, selling: bool) -> Dictionary:
	if not catalog.integer(amount,1,10000): return result(false,"Geçerli bir tam adet seç.")
	var entry: Dictionary = catalog.entries.get(shop_id,{})
	if entry.get("kind") != "shop" or not entry.get("goods",{}).has(item_id): return result(false,"Ürün bulunamadı.")
	var visits = life.get("visits")
	if visits!=null:
		var access: Dictionary = visits.shop_access(shop_id)
		if not access.ok: return access
	var interior_trade: bool = visits!=null and visits.trade_access(shop_id)
	if visits!=null and not visits.shop_door(shop_id).is_empty() and not interior_trade: return result(false,"İçeri girip dükkân sahibine yaklaşmalısın.")
	if (game.inside_home and not interior_trade) or entry.region != state.data.region_id or (not interior_trade and point(entry).distance_to(game.player.position) > 85) or busy(): return result(false,"Dükkâna yaklaş; önce mevcut işini bitir.")
	var shop: Dictionary = state.data.shops[shop_id]
	var quantity := int(amount)
	var price := int(entry.goods[item_id].sell if selling else entry.goods[item_id].buy)
	var owner: Dictionary = {}
	if life.workplace_staff.data().shops.has(shop_id):
		owner = life.workplace_staff.owner(shop_id)
	elif entry.get("managed",false):
		var business: Dictionary = state.data.businesses.get(shop_id,{})
		owner = life.regions.profile(str(entry.region),int(business.get("owner",-1)))
	if life.workplace_staff.data().shops.has(shop_id) or entry.get("managed",false):
		if owner.is_empty() or owner.get("dead",false): return result(false,"Dükkân sahibi burada değil.")
		if selling and int(owner.get("money",0)) < price*quantity: return result(false,"Dükkânın kasası yetersiz.")
	if selling:
		if count(item_id) < quantity: return result(false,"Yeterli eşya yok.")
	else:
		if int(shop.stock.get(item_id,0)) < quantity or game.coins < price*quantity: return result(false,"Altın veya stok yetersiz.")
	if count(item_id)+(0 if selling else quantity) > 1000000: return result(false,"Envanter sınırı.")
	game.coins += price*quantity*(1 if selling else -1)
	game.omens.rules.set_amount(item_id,count(item_id)+quantity*(-1 if selling else 1))
	shop.stock[item_id] = int(shop.stock.get(item_id,0))+quantity*(1 if selling else -1)
	if not owner.is_empty(): owner.money = int(owner.get("money",0))+price*quantity*(-1 if selling else 1)
	return result(true,"İşlem tamamlandı.")

func buy(shop_id: String, item_id: String, amount: Variant) -> Dictionary:
	return trade(shop_id,item_id,amount,false)

func sell(shop_id: String, item_id: String, amount: Variant) -> Dictionary:
	return trade(shop_id,item_id,amount,true)

func transfer(property_id: String, item_id: String, amount: Variant, to_storage: bool) -> Dictionary:
	return life.storage.transfer(property_id,item_id,amount,to_storage)
