extends Node
signal changed
signal equipment_changed(equipment: Dictionary)
const ICONS := "res://VISUAL_KIT/ui/icons/"
const CATALOG := {
 "pilgrim_coat": {"name":"Yolcu Ceketi", "slot":"armor", "defense":3, "power":0, "icon":"coat.png", "description":"Uzun yolların izini taşıyan dayanıklı deri."},
 "iron_cuirass": {"name":"Demir Göğüslük", "slot":"armor", "defense":12, "power":0, "icon":"armor.png", "description":"Eski muhafızların dövme demir zırhı."},
 "crimson_cloak": {"name":"Kızıl Pelerin", "slot":"cape", "defense":4, "power":2, "icon":"cape.png", "description":"Küllerin arasından kalan kızıl bir yemin."},
 "silver_sword": {"name":"Gümüş Kılıç", "slot":"weapon", "defense":0, "power":18, "icon":"sword.png", "description":"Ay ışığında parlayan keskin gümüş ağız."},
 "wood_axe": {"name":"Oduncu Baltası", "slot":"weapon", "defense":0, "power":9, "icon":"axe.png", "description":"Hem oduna hem düşmana karşı güvenilir."}
}
var items: Array[String] = []
var equipment: Dictionary = {"armor":"", "cape":"", "weapon":""}
func seed_demo() -> void:
 items.assign(["iron_cuirass","crimson_cloak","silver_sword","wood_axe","","","","","","","","","","","",""])
 equipment = {"armor":"pilgrim_coat", "cape":"", "weapon":""}
 changed.emit()
 equipment_changed.emit(get_equipment())
func get_equipment() -> Dictionary:
 return equipment.duplicate()
func item_data(id: String) -> Dictionary:
 return CATALOG.get(id, {})
func get_item(source: String, index: int = -1) -> String:
 if source == "bag":
  return items[index] if index >= 0 and index < items.size() else ""
 return str(equipment.get(source,""))
func _valid_location(source: String, index: int) -> bool:
 return (index >= 0 and index < items.size()) if source == "bag" else equipment.has(source)
func _accepts(location: String, id: String) -> bool:
 return id == "" or location == "bag" or str(CATALOG.get(id,{}).get("slot","")) == location
func _put(location: String, index: int, id: String) -> void:
 if location == "bag": items[index] = id
 else: equipment[location] = id
func move_item(source: String, source_index: int, target: String, target_index: int = -1) -> bool:
 if not _valid_location(source,source_index) or not _valid_location(target,target_index): return false
 var incoming: String = get_item(source,source_index)
 var outgoing: String = get_item(target,target_index)
 if incoming == "" or not _accepts(target,incoming) or not _accepts(source,outgoing): return false
 _put(source,source_index,outgoing)
 _put(target,target_index,incoming)
 changed.emit()
 if source != "bag" or target != "bag": equipment_changed.emit(get_equipment())
 return true
func stats() -> Dictionary:
 var result: Dictionary = {"defense":0,"power":5}
 for id: String in equipment.values():
  var data: Dictionary = item_data(id)
  result.defense += int(data.get("defense",0))
  result.power += int(data.get("power",0))
 return result
