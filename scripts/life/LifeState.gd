extends RefCounted

const FIELDS := ["seasonal","regions","households","properties","shops","depots","needs","messages","meetings","receipts","quarantine","operations","evidence","known_people","community","businesses","population","resource_economy","living"]
const SAFE := preload("res://scripts/life/SaveStore.gd")
var game: Node
var catalog: RefCounted
var data: Dictionary = {}

func _init() -> void:
	data = defaults()

func defaults() -> Dictionary:
	var result := {"schema_version":1,"region_id":"karakuyu"}
	for field in FIELDS: result[field] = {}
	return result

func setup(owner_game: Node, content_catalog: RefCounted) -> void:
	game = owner_game
	catalog = content_catalog
	for identifier in catalog.entries:
		var entry: Dictionary = catalog.entries[identifier]
		if entry.kind == "item" and not game.omens.catalog.entries.has(identifier):
			game.omens.catalog.entries[identifier] = {"id":identifier,"category":"material","name":entry.name,"description":"Günlük yaşam eşyası"}

func now() -> float:
	return float(game._absolute_minutes()) if game != null else 0.0

func snapshot() -> Dictionary:
	return data.duplicate(true)

func restore(saved: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if saved.is_empty():
		data = defaults()
		return errors
	if saved.get("schema_version") != 1 or not SAFE.valid(saved):
		errors.append("Yaşam kaydı sürümü/verisi geçersiz")
		return errors
	var candidate := defaults()
	for field in FIELDS:
		if not saved.get(field,{}) is Dictionary:
			errors.append(field+": nesne gerekli")
		else:
			candidate[field] = saved.get(field,{}).duplicate(true)
	if not saved.get("region_id","karakuyu") is String:
		errors.append("region_id geçersiz")
	else:
		candidate.region_id = saved.get("region_id","karakuyu")
	if candidate.region_id not in ["karakuyu","sile"]: errors.append("region_id bulunamadı")
	for identifier in candidate.properties:
		var property = candidate.properties[identifier]
		if not property is Dictionary:
			errors.append("property: nesne gerekli")
			continue
		if property.has("secret_parent"):
			if not property.secret_parent is String or not candidate.properties.has(property.secret_parent) or property.secret_parent==identifier: errors.append("Gizli oda ana mekânı geçersiz.")
			for field in ["known_by","secret_access"]:
				if not property.get(field) is Array: errors.append("Gizli oda izinleri geçersiz.")
				else:
					for uid in property[field]:
						if not uid is String: errors.append("Gizli oda kişi kimliği geçersiz.")
		if property.get("layout") is Array:
			for item in property.layout:
				if item is Dictionary and item.has("studio_id") and not preload("res://scripts/life/InteriorObjects.gd").valid(item): errors.append("Studio nesnesi geçersiz.")
		if property.has("floorplan"):
			if not property.floorplan is String or not preload("res://scripts/life/FloorplanRooms.gd").catalog().has(property.floorplan): errors.append("Kat planı geçersiz.")
			if not property.get("floor_layouts") is Dictionary or not property.get("floor_doors") is Dictionary:
				errors.append("Kat kayıtları geçersiz.")
			else:
				var count: int = preload("res://scripts/life/FloorplanRooms.gd").catalog().get(property.floorplan,{}).get("floors",[]).size()
				var active = property.get("active_floor",0)
				if not (active is int or active is float) or int(active)!=active or active<0 or active>=count: errors.append("Etkin kat geçersiz.")
				for index in range(count):
					var layout = property.floor_layouts.get(str(index))
					if not layout is Array or layout.size()>100:
						errors.append("Kat eşyaları geçersiz.")
						continue
					for item in layout:
						if not preload("res://scripts/life/FloorplanRooms.gd").valid_saved_item(item): errors.append("Kat eşyası geçersiz.")
					var doors = property.floor_doors.get(str(index))
					if not doors is Dictionary: errors.append("Kat kapıları geçersiz.")
					else:
						for opened in doors.values():
							if not opened is bool: errors.append("Kat kapı durumu geçersiz.")
		if property.has("visual_items"):
			if not property.visual_items is Array or property.visual_items.size()>100: errors.append("Dekor listesi geçersiz")
			else:
				for item in property.visual_items:
					if not item is Dictionary or not item.get("item") is String:
						errors.append("Dekor kimliği geçersiz")
						continue
					for field in ["x","y"]:
						var value = item.get(field)
						if not (value is float or value is int) or not is_finite(float(value)) or value<0 or value>1280: errors.append("Dekor konumu geçersiz")
		for field in ["name","region"]:
			if not property.get(field) is String: errors.append("property."+field+" gerekli")
		for field in ["owners","residents","layout","history"]:
			if not property.get(field) is Array: errors.append("property."+field+" liste gerekli")
		for field in ["x","y","damage","price"]:
			if not property.get(field) is float and not property.get(field) is int: errors.append("property."+field+" sayı gerekli")
		for field in ["built","furnished","fire_lit"]:
			if not property.get(field) is bool: errors.append("property."+field+" bool gerekli")
		if property.has("resident_storage") and not property.resident_storage is bool: errors.append("depo sakin izni geçersiz")
		if property.has("owner_uids"):
			if not property.owner_uids is Array: errors.append("uzak tapu sahipleri liste olmalı")
			else:
				for uid in property.owner_uids:
					if not uid is String or uid.is_empty(): errors.append("uzak tapu UID geçersiz")
		if property.has("packed_furniture") and not property.packed_furniture is Array: errors.append("paketli mobilya listesi geçersiz")
		if property.has("pantry_migrated") and not property.pantry_migrated is bool: errors.append("kiler geçiş kaydı geçersiz")
		if property.has("storage_members"):
			if not property.storage_members is Array: errors.append("depo izin listesi geçersiz")
			else:
				for uid in property.storage_members:
					if not uid is String or uid.is_empty(): errors.append("depo izin kimliği geçersiz")
		for field in ["owners","residents"]:
			if not property.get(field) is Array: continue
			var normalized: Array = []
			for person in property[field]:
				if not (person is int or person is float) or float(person) != floorf(float(person)) or person < -1 or person > 31: errors.append("property kişi kimliği geçersiz")
				else: normalized.append(int(person))
			property[field] = normalized
	for identifier in candidate.regions:
		var region = candidate.regions[identifier]
		if identifier not in ["karakuyu","sile"] or not region is Dictionary or not region.get("people") is Array:
			errors.append("regions kaydı geçersiz")
			continue
		var index := 0
		for person in region.people:
			if not person is Dictionary or person.get("id") != index or not person.get("name") is String: errors.append("regions.people kimliği geçersiz")
			elif not preload("res://scripts/life/LivingSchema.gd").valid_stock(person): errors.append("NPC stoğu geçersiz")
			index += 1
	if candidate.needs.has("player"):
		var needs = candidate.needs.player
		if not needs is Dictionary: errors.append("needs.player nesne gerekli")
		else:
			for field in ["hunger","thirst","damage","last_at"]:
				var value = needs.get(field)
				if not (value is int or value is float) or float(value) < 0: errors.append("needs.player."+field+" geçersiz")
	for identifier in candidate.messages:
		var message = candidate.messages[identifier]
		if not message is Dictionary or not candidate.meetings.has(identifier) or not message.get("delivered") is bool or not (message.get("due") is float or message.get("due") is int): errors.append("message kaydı geçersiz")
	for identifier in candidate.meetings:
		var meeting = candidate.meetings[identifier]
		if not meeting is Dictionary: errors.append("meeting kaydı geçersiz")
		elif meeting.get("region") not in ["karakuyu","sile"] or meeting.get("status") not in ["scheduled","gathering","finished"] or not meeting.get("notified_ids") is Array or not meeting.get("attendee_ids") is Array or not (meeting.get("starts_at") is int or meeting.get("starts_at") is float): errors.append("meeting alanları geçersiz")
	for identifier in candidate.shops:
		var shop = candidate.shops[identifier]
		if not shop is Dictionary or not shop.get("stock") is Dictionary or not (shop.get("day") is int or shop.get("day") is float):
			errors.append("shop kaydı geçersiz")
			continue
		for item in shop.stock:
			var value = shop.stock[item]
			if not (value is int or value is float) or value < 0 or value != floorf(float(value)): errors.append("shop stok geçersiz")
	for identifier in candidate.depots:
		var depot = candidate.depots[identifier]
		if not depot is Dictionary:
			errors.append("depot kaydı geçersiz")
			continue
		for item in depot:
			var value = depot[item]
			if not (value is int or value is float) or value < 0 or value > preload("res://scripts/life/HomeStorage.gd").MAX_QUANTITY or value != floorf(float(value)): errors.append("depot miktarı geçersiz")
	for identifier in candidate.operations:
		var job = candidate.operations[identifier]
		if not job is Dictionary:
			errors.append("operation nesne gerekli")
			continue
		for field in ["definition","target"]:
			if not job.get(field) is Dictionary: errors.append("operation."+field+" geçersiz")
		if job.get("definition") is Dictionary:
			var definition: Dictionary = job.definition
			if not definition.get("id") is String or not definition.get("name") is String or definition.get("operation") not in ["heal","rain","nightmare","fire","assault"]: errors.append("operation.definition geçersiz")
			for field in ["chance","mana","duration"]:
				if not preload("res://scripts/life/LifeCatalog.gd").integer(definition.get(field),0,14400): errors.append("operation.definition."+field+" geçersiz")
			for field in ["preparation","delay"]:
				if definition.has(field) and not preload("res://scripts/life/LifeCatalog.gd").integer(definition[field],1,14400): errors.append("operation.definition."+field+" geçersiz")
		if job.get("target") is Dictionary:
			if job.target.get("region") != job.get("region"): errors.append("operation.target.region geçersiz")
			if job.target.has("npc") and not preload("res://scripts/life/LifeCatalog.gd").integer(job.target.npc,0,31): errors.append("operation.target.npc geçersiz")
			if job.target.has("property") and not job.target.property is String: errors.append("operation.target.property geçersiz")
		for field in ["id","actor","region","method","stage","reason"]:
			if not job.get(field) is String: errors.append("operation."+field+" geçersiz")
		for field in ["due","created","roll","accept_roll","report_roll"]:
			if not (job.get(field) is int or job.get(field) is float): errors.append("operation."+field+" geçersiz")
		for field in ["applied","accepted"]:
			if not job.get(field) is bool: errors.append("operation."+field+" geçersiz")
		if job.get("stage") not in ["delivery","preparation","travel","effect","return","finished","cancelled","quarantine"]: errors.append("operation.stage geçersiz")
		if job.get("region") not in ["karakuyu","sile"] or job.get("method") not in ["ritual","delayed","follower"]: errors.append("operation hedef/yöntem geçersiz")
	for identifier in candidate.known_people:
		if not candidate.known_people[identifier] is bool: errors.append("known_people geçersiz")
	if not candidate.community.is_empty():
		var community: Dictionary = candidate.community
		for field in ["equipment","uniform","production","broadcast","settings"]:
			if not community.get(field) is Dictionary: errors.append("community."+field+" nesne gerekli")
		for field in ["garments","complaints","rumors"]:
			if not community.get(field) is Array: errors.append("community."+field+" liste gerekli")
		if not community.get("enabled") is bool: errors.append("community.enabled geçersiz")
		for field in ["uniform_stock","last_day"]:
			if not preload("res://scripts/life/LifeCatalog.gd").integer(community.get(field)): errors.append("community."+field+" sayı gerekli")
		if community.get("production") is Dictionary and not community.production.is_empty():
			if not (community.production.get("due") is int or community.production.get("due") is float) or not preload("res://scripts/life/LifeCatalog.gd").integer(community.production.get("quantity"),1,20) or not community.production.get("uniform") is Dictionary: errors.append("community.production geçersiz")
	for identifier in candidate.businesses:
		var business = candidate.businesses[identifier]
		if not business is Dictionary:
			errors.append("business nesne gerekli")
			continue
		if business.get("region") not in ["karakuyu","sile"] or business.get("status") not in ["construction","open"] or not business.get("definition") is Dictionary or not business.get("type") is String: errors.append("business alanları geçersiz")
		for field in ["owner","plot","last_day","due","started"]:
			if not (business.get(field) is int or business.get(field) is float): errors.append("business."+field+" geçersiz")
	if not candidate.population.is_empty():
		if not candidate.population.get("visitors") is Dictionary or not preload("res://scripts/life/LifeCatalog.gd").integer(candidate.population.get("serial")) or not preload("res://scripts/life/LifeCatalog.gd").integer(candidate.population.get("last_day")): errors.append("population kaydı geçersiz")
	errors.append_array(preload("res://scripts/life/CommunitySaveSchema.gd").validate(candidate))
	if errors.is_empty(): errors.append_array(preload("res://scripts/life/ExpansionSaveSchema.gd").validate(candidate))
	if errors.is_empty(): errors.append_array(preload("res://scripts/life/LivingSchema.gd").validate(candidate.living))
	if errors.is_empty(): errors.append_array(preload("res://scripts/life/LearningSave.gd").validate(candidate.living))
	if errors.is_empty(): errors.append_array(preload("res://scripts/life/CivicSchema.gd").validate(candidate))
	if errors.is_empty(): errors.append_array(preload("res://scripts/life/SeasonalSurvivalSchema.gd").validate(candidate.seasonal))
	if errors.is_empty(): data = candidate
	return errors
