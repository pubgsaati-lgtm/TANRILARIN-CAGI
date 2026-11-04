extends "res://scripts/life/LifeService.gd"

const TYPES := ["cemetery","water","fish","hunting","forest","stone","field"]
const NAMES := {"cemetery":"Mezarlık","water":"Su kaynağı","fish":"Balık tut","hunting":"Av alanı","forest":"Odun topla","stone":"Taş çıkar","field":"Tarla","worship":"İbadet alanı","meeting":"Toplantı alanı"}
var config: Dictionary = defaults()
var error := ""

static func defaults() -> Dictionary:
	var common: Dictionary = {}
	var specifications := {"cemetery":[1360,120,420,250,32,0],"water":[2140,1240,240,180,0,0],"hunting":[1800,150,240,180,8,2],"forest":[2074,308,160,160,80,12],"stone":[260,350,160,160,80,12],"field":[1420,1370,160,160,80,12]}
	for kind in specifications:
		var values: Array = specifications[kind]
		common[kind] = {"x":values[0],"y":values[1],"width":values[2],"height":values[3],"capacity":values[4],"regrowth":values[5],"access":"public"}
	var coast: Dictionary = common.duplicate(true)
	coast.fish = {"x":2180,"y":1250,"width":160,"height":160,"capacity":80,"regrowth":12,"access":"public"}
	return {"schema_version":1,"regions":{"karakuyu":common,"sile":coast}}

func setup(system) -> void:
	super.setup(system)
	load_config("res://content/living/zones.json")

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK:
		error = "Özel bölge JSON'u okunamadı; önceki/varsayılan bölgeler korunuyor."
		return false
	return install(parser.data)

func install(candidate: Variant) -> bool:
	error = "Özel bölge tanımı geçersiz; son geçerli tanımlar korunuyor."
	if not candidate is Dictionary or candidate.get("schema_version")!=1 or not candidate.get("regions") is Dictionary: return false
	candidate = candidate.duplicate(true)
	for region in ["karakuyu","sile"]:
		if candidate.regions.get(region) is Dictionary:
			candidate.regions[region].erase("meeting")
			candidate.regions[region].erase("worship")
		if not candidate.regions.get(region) is Dictionary: return false
		for required in ["cemetery","water","hunting","forest","stone","field"]:
			if not candidate.regions[region].has(required): return false
		for kind in candidate.regions[region]:
			var zone = candidate.regions[region][kind]
			if kind not in TYPES or not zone is Dictionary: return false
			for field in ["x","y","width","height","capacity","regrowth"]:
				if not preload("res://scripts/life/LivingSchema.gd").integer(zone.get(field),0,10000): return false
			if zone.width<96 or zone.height<96 or zone.x+zone.width>2400 or zone.y+zone.height>1560: return false
			if zone.get("access") not in ["public","followers","closed"]: return false
			if zone.regrowth>zone.capacity: return false
			if kind=="cemetery" and (zone.capacity<1 or zone.capacity>int((zone.width-32)/48)*int((zone.height-32)/48)): return false
	config = candidate.duplicate(true)
	error = ""
	return true

func entries(region: String) -> Dictionary:
	return config.regions.get(region,{})

func bounds(region: String, kind: String) -> Rect2:
	# Compatibility for old callers; no authored meeting zone remains.
	if kind=="meeting": return square_bounds(region)
	var zone: Dictionary = entries(region).get(kind,{})
	return Rect2(float(zone.get("x",0)),float(zone.get("y",0)),float(zone.get("width",0)),float(zone.get("height",0)))

func center(region: String, kind: String) -> Vector2:
	return bounds(region,kind).get_center()

func allowed(region: String, kind: String, person: Dictionary = {}) -> bool:
	if kind=="meeting": return true # Player-created public gatherings, not a map zone.
	if kind=="worship": return false
	var access: String = entries(region).get(kind,{}).get("access","closed")
	return access=="public" or (access=="followers" and (person.is_empty() or person.get("follower",false)))

func grave_location(region: String, slot: int) -> Vector2:
	var area := bounds(region,"cemetery")
	var columns := maxi(1,int((area.size.x-32)/48))
	var rows := maxi(1,int((area.size.y-32)/48))
	var capacity := mini(columns*rows,maxi(1,int(entries(region).get("cemetery",{}).get("capacity",32))))
	var section := int(slot/capacity)
	var local_slot := slot%capacity
	var position := area.position+Vector2(40+(local_slot%columns)*48,55+int(local_slot/columns)*48)
	if section>0:
		position = Vector2(2600+(section-1)*int(area.size.x+48),100)+Vector2(40+(local_slot%columns)*48,55+int(local_slot/columns)*48)
	for record in life.powers.data().deaths.values():
		if record.region!=region or not record.has("grave_x"): continue
		if position.distance_to(Vector2(record.grave_x,record.grave_y))<35: return grave_location(region,slot+1)
	return position

func permits_building(region: String, position: Vector2, residential := false, exclude_property: String = "") -> bool:
	var layout: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document()
	if residential:
		# Permanent public gathering garden is visual-only; no immigrant house
		# should be placed over its benches or walking path.
		if region=="karakuyu" and Rect2(808,936,284,208).grow(76.0).has_point(position): return false
		var allowed_plots: Array = layout.get("housing_zones",{}).get(region,[])
		# Newly arriving households need an explicitly drawn Living area.
		# This branch does not affect existing property construction (residential=false).
		if allowed_plots.is_empty(): return false
		if not allowed_plots.is_empty():
			var permitted := false
			for plot in allowed_plots:
				if plot.get("purpose","housing")!="housing": continue
				var area := Rect2(float(plot.x),float(plot.y),float(plot.width),float(plot.height)).grow(-90)
				# Keep the full new house footprint and south-side E doorway inside Living.
				if area.has_point(position):
					permitted = true
					break
			if not permitted: return false
	for plot in layout.get("housing_zones",{}).get(region,[]):
		if plot.get("purpose","housing")=="social" and Rect2(plot.x,plot.y,plot.width,plot.height).grow(60).has_point(position): return false
	for kind in ["cemetery","water","fish","hunting","forest","stone"]:
		if bounds(region,kind).grow(60).has_point(position): return false
	for death in life.powers.data().deaths.values():
		if death.region==region and life.burials.position_for(death).distance_to(position)<90: return false
	# The legacy village road paint also counts as a no-building corridor.
	if layout.get("road_mode",{}).get(region,"legacy")!="custom":
		for road in [Rect2(400,780,1800,65),Rect2(1200,200,85,1300)]:
			if road.grow(78).has_point(position): return false
	for site in layout.get("regions",{}).get(region,[]):
		if site.kind=="road":
			var offset: Vector2 = position-Vector2(float(site.x),float(site.y))
			var local: Vector2 = offset.rotated(deg_to_rad(-float(site.angle)))
			if absf(local.x)<float(site.width)*0.5+75 and absf(local.y)<float(site.height)*0.5+75: return false
		elif site.get("solid",false):
			if preload("res://scripts/life/WorldEditor.gd").footprint(site).grow(80).has_point(position): return false
	for identifier in state.data.properties:
		if str(identifier)==exclude_property: continue
		var record: Dictionary = state.data.properties[identifier]
		if record.get("region","")!=region: continue
		if Vector2(float(record.get("x",-999)),float(record.get("y",-999))).distance_to(position)<180: return false
	return true

func resources(region: String) -> Array:
	var found: Array = []
	for kind in ["forest","stone","field","fish"]:
		if entries(region).has(kind) and entries(region)[kind].access!="closed": found.append(kind)
	return found

func remaining(region: String, kind: String) -> int:
	var zone: Dictionary = entries(region).get(kind,{})
	if zone.is_empty(): return 0
	if kind in ["forest","stone","field","fish"]:
		life.supply.advance(state.now())
		return life.supply.available(region,kind)
	var key := "zone:"+region+":"+kind
	var ledger: Dictionary = life.powers.data()
	if not ledger.has("zones"): ledger.zones = {}
	var today := int(state.now()/1440)
	if not ledger.zones.has(key): ledger.zones[key] = {"day":today,"stock":int(zone.capacity)}
	var record: Dictionary = ledger.zones[key]
	var elapsed := maxi(0,today-int(record.day))
	record.stock = mini(int(zone.capacity),int(record.stock)+elapsed*int(zone.regrowth))
	record.day = maxi(today,int(record.day))
	return int(record.stock)

func use(kind: String) -> Dictionary:
	var region: String = state.data.region_id
	if game.inside_home or busy() or not allowed(region,kind) or not bounds(region,kind).has_point(game.player.position): return result(false,"İzinli bölgenin içine yaklaş.")
	if kind not in ["water","forest","stone","fish","hunting"]: return result(false,"Bu bölgenin kendi etkinlik ekranını kullan.")
	var ledger: Dictionary = life.powers.data()
	var key := "gather:"+region+":"+kind
	if float(ledger.cooldowns.get(key,0))>state.now(): return result(false,"Yeniden toplamak için 30 oyun dakikası bekle.")
	if kind!="water" and remaining(region,kind)<1: return result(false,"Kaynak tükenmiş; yenilenmesini bekle.")
	var item := "food.fish" if kind=="fish" else "food.raw_meat"
	if kind in ["fish","hunting"] and (not catalog.entries.has(item) or life.economy.count(item)>=1000000): return result(false,"Çanta dolu veya ürün tanımı eksik.")
	if kind=="water": state.data.needs.player.thirst = maxi(0,int(state.data.needs.player.thirst)-35)
	elif kind=="forest": game.wood += 1
	elif kind=="stone": game.stone += 1
	else: game.omens.rules.set_amount(item,life.economy.count(item)+1)
	if kind in ["forest","stone","field","fish"]: life.supply.take(region,kind,1)
	elif kind=="hunting": ledger.zones["zone:"+region+":"+kind].stock -= 1
	ledger.cooldowns[key] = state.now()+30
	life.events.dispatch("gather","player",key+":"+str(state.now()))
	return result(true,""+NAMES[kind]+": işlem tamamlandı.")

func square_bounds(region: String) -> Rect2:
	var layout: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document()
	for plot in layout.get("housing_zones",{}).get(region,[]):
		if plot.get("purpose","")=="social": return Rect2(plot.x,plot.y,plot.width,plot.height)
	# Default public square when no social area has been authored yet.
	return Rect2(1185,975,200,200)
