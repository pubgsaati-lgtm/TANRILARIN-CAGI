extends RefCounted

const FIELDS := ["regions","households","properties","shops","depots","needs","messages","meetings","receipts","quarantine"]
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
	if errors.is_empty(): data = candidate
	return errors
